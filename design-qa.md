# Design QA — neon map palette and tooltip

## Evidence

- Source visual truth: `/Users/gordontu/Library/Application Support/CleanShot/media/media_QvfAun2Viq/CleanShot 2026-08-06 at 23.25.29.png`
- Implementation: `http://127.0.0.1:5173/`
- Desktop capture: `/Users/gordontu/.codex/visualizations/2026/08/07/019fdad4-d053-7950-8965-768df976e53e/palette-tooltip-open.png`
- Mobile capture: `/Users/gordontu/.codex/visualizations/2026/08/07/019fdad4-d053-7950-8965-768df976e53e/palette-tooltip-mobile.png`
- Desktop viewport and pixels: 771 × 975 CSS px, device scale factor 1, 771 × 975 PNG.
- Mobile viewport and pixels: 390 × 844 CSS px, device scale factor 1, 390 × 844 PNG.
- State: pointer tooltip open over a populated grid cell; map rendered at its initial camera position.

## Comparison

The source and desktop implementation were opened together at equal pixel dimensions. The requested scope was the map palette and tooltip, so the existing page header and map framing are intentional product constraints rather than fidelity findings.

### Full view

- Typography: the tooltip uses the existing system sans-serif with a comparable count/label/value hierarchy; the page typography remains unchanged.
- Spacing and layout: the tooltip is 212 × 86 px versus roughly 212 × 102 px in the source. Its padding, 12 px radius, and placement preserve the source's compact floating-card feel.
- Colors: deep navy background, cream/lime/green/teal field colors, subdued grid dots and boundary lines, and the dark translucent tooltip all match the source direction.
- Image quality: the map remains native WebGL at device resolution. No screenshot, fake map imagery, handcrafted icon, or placeholder asset was introduced.
- Copy: the implementation says “Median canopy diameter” and uses feet because the rendered dataset aggregates the source `DIAMETER` field (canopy diameter in feet).

### Focused tooltip region

- Primary count, muted metric label, and lime value are legible and correctly ordered.
- The source's decorative leaf icon and pointer tail are omitted rather than replaced with a fake glyph or handcrafted SVG. This is acceptable P3 drift for the requested “vibe,” not a one-to-one clone.
- The card stays inside the canvas at tested desktop edge positions and becomes a full-width inset overlay at 390 px without horizontal overflow.

## Functional and accessibility checks

- Pointer lookup, tooltip clearing, pan, zoom, and resize redraw remain functional.
- Browser console errors: none. Vite error overlay: none.
- Axe: 0 violations; three tooltip contrast checks were inconclusive because the translucent card overlays a canvas. Manual inspection confirms high-contrast pale, muted, and lime text on the dark card.
- The visible tooltip is associated with the focusable canvas through `aria-describedby`.

## Findings and history

- P0/P1/P2 findings: none.
- Iteration 1: the equal-size source/implementation comparison found only the accepted P3 icon, tail, and card-height differences; no blocking fixes were required.

## Follow-up polish

- P3: add a licensed leaf icon from an adopted icon library and an adaptive pointer tail only if exact tooltip ornament becomes important.

final result: passed
