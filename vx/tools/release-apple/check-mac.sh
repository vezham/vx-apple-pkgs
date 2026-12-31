#!/bin/zsh
# Verify the entire bundle and each executable. A caller can allow JIT in a bundled WebContent service.
set -euo pipefail
app="${1:?usage: check-mac.sh <app> [--any-identity] [--allow-webkit-jit]}"
shift
allow_webkit=0
any_identity=0
for option in "$@"; do
  case "$option" in
    --any-identity) any_identity=1 ;;
    --allow-webkit-jit) allow_webkit=1 ;;
    *) echo "Unknown check option: $option" >&2; exit 2 ;;
  esac
done
fail=0
bad() { echo "FAIL $*" >&2; fail=1; }
ok() { echo "ok   $*"; }

codesign --verify --deep --strict "$app" 2>/dev/null && ok "signature verifies (deep, strict)" || bad "codesign --verify --deep --strict"
authority=$(codesign -dvv "$app" 2>&1 | sed -n 's/^Authority=//p' | head -1)
if [[ "$authority" == "Developer ID Application:"* ]]; then ok "signed: $authority"
elif (( any_identity )); then ok "signed: $authority (not Developer ID, allowed here)"
else bad "signed with $authority, not Developer ID"; fi

# Every Mach-O executable in the bundle.
executables=()
while IFS= read -r -d '' f; do
  kind=$(file -b "$f")
  [[ "$kind" == *Mach-O* && "$kind" == *executable* ]] && executables+=("$f")
done < <(find "$app" -type f -perm -u+x -print0)
for exe in $executables; do
  rel="${exe#$app/}"
  info=$(codesign -dv --verbose=2 "$exe" 2>&1 || true)
  ents=$(codesign -d --entitlements - --xml "$exe" 2>/dev/null || true)
  [[ "$info" == *"(runtime)"* ]] || bad "$rel: no Hardened Runtime"
  exe_authority=$(sed -n 's/^Authority=//p' <<< "$info" | head -1)
  [[ "$exe_authority" == "$authority" ]] || bad "$rel: signed by ${exe_authority:-nobody}, not $authority"
  for key in allow-dyld-environment-variables disable-library-validation get-task-allow allow-unsigned-executable-memory; do
    [[ "$ents" == *"$key"* ]] && bad "$rel: has $key"
  done
  if [[ "$ents" == *"allow-jit"* ]]; then
    if (( ! allow_webkit )) || [[ "$rel" != */com.apple.WebKit.WebContent.xpc/Contents/MacOS/* ]]; then
      bad "$rel: has allow-jit"
    fi
  fi
done
ok "${#executables} executables checked for Hardened Runtime and entitlements"
(( ${#executables} )) || bad "No executable found"
exit "$fail"
