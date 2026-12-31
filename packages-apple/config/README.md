# @vezham/config-apple

Apple app configuration generation for Vx workspaces.

The library validates `vx.app.yaml`, `vx.deploy.yaml`, and `vx.nav.yaml`, then
generates Xcode build settings and the typed Swift navigation source. The consuming app owns
its YAML files and keeps XcodeGen separate from metadata generation.

`src/lib/yaml-config.ts` owns YAML input. The `navigation` and `project-config`
modules expose `get*Files` functions for deterministic generation and `generate*`
functions for writing the results. Their CLI files are thin Nx entry points.

Install the released CLI in the consuming workspace with
`pnpm add -Dw @vezham/config-apple`. Pin its version in the pnpm catalog.

```sh
pnpm exec vezham-apple-metadata generate apps/example --json
pnpm exec vezham-apple-project-config deployment apps/example
pnpm exec vezham-apple-navigation generate apps/example
```

The first command runs both generators. The second reads deployment settings
without writing files. The last generates only Swift navigation.
