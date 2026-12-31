# Apple release tools

The Mac commands build from a Git ref and read `vx.deploy.yaml` from that export.
Use the app's wrapper where available, or pass the app directory as the first argument.

- `install-mac.sh apps/example [git-ref]` builds and installs a local Mac app.
- `release-mac.sh apps/example [--local] <version> [git-ref]` packages a Developer ID release. With `--local`, it exports to disk without submitting to Apple's notary service.
- `publish-mac.sh <app-directory> <version>` is the R2 publisher for apps with a configured bucket.

These scripts expect workspace dependencies, XcodeGen, Xcode, and jq. The release command also uses the signed-in Xcode account, the Sparkle signing key and `dmgbuild==2.0.0`. Cloudflare credentials are supplied through Wrangler. App-specific export, optional WebKit bundling, and release validation hooks stay in the app's `tools/` folder.

For in-app updates, follow the [VxUpdates integration guide](https://github.com/vezham/vx-apple-pkgs/blob/timeline/packages-apple/vx-updates/README.md). Each app has its own Sparkle feed, public key and checks for work that must finish before relaunch.

## Tool selection

Nx packages the shell and Python tools and Finder artwork together as `vx-apple-distribution-tools-<version>.zip`. Pin the published version and SHA-256 in `tools/distribution.lock.json` within each consuming app. The vx-deployer `setup-distribution-tools` action verifies the ZIP and exports `VX_DISTRIBUTION_TOOLS`. For local development point this variable at the current directory.

From the workspace root invoke `zsh "$VX_DISTRIBUTION_TOOLS/release-mac.sh" apps/example --local <version>` for local packaging. The app’s optional `tools/export-source.sh` hook includes local Swift packages and resources from the selected ref.

The default `check-mac.sh` verifies Developer ID, the bundle signature, runtime hardening, matching executable signatures and restricted entitlements. Custom `tools/mac-check-release.sh` hooks should call that script and then verify their own team, bundle ID, services and feed. Use `--allow-webkit-jit` only for an app that ships WebKit and verifies its WebContent service separately.

## Shared Mac installer

The release script takes [the template](dmg/dmg.py) and its universal background from this toolkit unless the app ref provides its own template. Each app supplies its full name in `vx.app.yaml` (`core.name`, generated as `VX_APP_NAME`) and its product name in `vx.deploy.yaml`. For example, the **Vezham Notes** volume shows **Notes.app** and an Applications shortcut. The volume icon comes from the app bundle's `.icns` resource.

For a local preview, activate the Python environment containing `dmgbuild`, generate the app metadata, then pass an existing built app and a fresh output path from the workspace root.

```sh
pnpm nx run example:metadata:generate
bash "$VX_DISTRIBUTION_TOOLS"/build-dmg.sh apps/example /path/to/Example.app /tmp/Example-preview.dmg
```

The preview only creates a disk image. During a release, the app's `tools/mac-sign-dmg.sh` hook handles signing and notarizing the outer image.

To change just the artwork, supply `Mac/Distribution/dmg-background.tiff` in the app directory at 640 × 422 points with 1× and 2× representations. A custom `Mac/Distribution/dmg.py` takes precedence over the entire template, including the volume title. Historical refs retain their own layout. For refs predating both templates, set APPLE_LEGACY_DMG=1 to use `create-dmg`.
