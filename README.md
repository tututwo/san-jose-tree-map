# San Jose Street Tree Metaballs

Svelte 5, TypeScript, Vite, and vanilla Three.js visualization of San Jose street-tree grid data.

The map uses an additive half-float shader field, a threshold composite pass, and an orthographic camera. It renders on load, resize, zoom, and pan without an animation loop. Vite emits the repository's `grid.csv` and `limits_xy.csv` as build assets.

## Development

```sh
pnpm install
pnpm dev
```

## Verification

```sh
pnpm check
pnpm build
```
