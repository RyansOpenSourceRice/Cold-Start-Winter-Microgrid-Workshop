# itch.io store and promo image renderer

`render_itch_assets.mjs` renders every image used on the itch.io page from the
game's real gameplay screenshots and palette. Nothing is hand-edited in an image
editor, so the assets can be regenerated at any time.

## Run

```sh
cd tools/ci && npm ci && npx playwright install chromium && cd ../..
node tools/store/render_itch_assets.mjs
```

Default output directory: `artifacts/itch/` (gitignored). Pass another directory
as the first argument to change it.

## Inputs

Three screenshots captured from the exported Web build live in `sources/`:

| File | Source | Used by |
| --- | --- | --- |
| `first-light-intro.png` | Browser E2E step `03-first_light-intro.png` (First Light intro card) | banner, wide cover |
| `first-light-complete.png` | Browser E2E step `10-first_light-complete-lit.png` (First Light solved, lamp lit, 400 W) | banner, social, wide cover |
| `deep-microgrid.png` | Browser E2E step `97-deep_microgrid-complete-lit.png` (Deep Microgrid islanded, lit houses, data monitor, 3.6 kW) | banner, social, wide cover |

Refresh them from a new build with `node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e`
and copy `artifacts/browser-e2e/03-first_light-intro.png`,
`artifacts/browser-e2e/10-first_light-complete-lit.png` and
`artifacts/browser-e2e/97-deep_microgrid-complete-lit.png` into `tools/store/sources/` (step numbers
shift when new action screenshots are added; check the summary/screenshot list).

## Outputs and where they go on itch.io

| Output | Size | itch.io use |
| --- | --- | --- |
| `itch-banner.png` | 1920 x 600 | Theme -> Images -> Banner (displays at most 960 x 300, includes the title) |
| `itch-background-frost.png` | 1920 x 1080 | Theme -> Images -> Background for the light frost theme (Repeat: No repeat, Align: Center, Fixed: on) |
| `itch-embed-bg.png` | 1920 x 1080 | Embedded background image; base colour `#0b1220` is also the Embed BG colour |
| `itch-social-1200x630.png` | 1200 x 630 | Metadata -> Promo images -> Social media image |
| `itch-favicon-512.png` | 512 x 512 | Metadata -> Promo images -> Favicon (square) |
| `itch-wide-cover-2520x1080.png` | 2520 x 1080 | Metadata -> Promo images -> Wide cover (exactly 21:9) |
| `itch-logo-1600x420.png` | 1600 x 420, transparent | Metadata -> Promo images -> Logo (horizontal lockup, dark stroke for light and dark pages) |

## Store theme colours

- BG `#dce8f3`, BG 2 `#f7fbff`, Text `#1b2a3d` (or `#222222`), Link `#2b6cb0`
- Embed BG `#0b1220`
