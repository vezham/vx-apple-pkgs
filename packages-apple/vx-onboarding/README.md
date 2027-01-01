# VxOnboarding

Setup progress, category selection and import summary. Add the VxOnboarding product from vx-apple-pkgs to the target that uses it.

Wrap an app's stable step identifiers in OnboardingStage. Recreate SetupProgress with the stored step ID after launch. An unknown ID falls back to the first step. The host decides when to save or clear progress.

ImportCategories manages dependent selections and ImportSummary displays counts and reasons supplied by the host. macOS also provides the setup controls and artwork. Keep providers, source access and import side effects in the host.
