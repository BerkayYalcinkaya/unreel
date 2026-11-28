# VideoTile

One video in the You grid: 3 columns, 9:16, 2px gutters, edge to edge.

## States
- **Shared**: still frame with a play-count in `caption` `on-video` bottom left (Fill play icon).
- **Generating** (Unreleased tab, first position): `surface-1` with a 16% opal wash, the opal mark (`unreel-mark`) and "Unreeling…".
- **Unreleased**: still frame with an apricot **Release** tag bottom left. Release opens the caption/hashtag sheet, then publishes.

## Rules
- Tiles are 172px tall at 390pt width. No rounded corners in the grid.
- Under the Unreleased grid: "Only you can see Unreleased reels." in `caption` `text-3`.

**Prompt phrase:** "a three-column grid of tall video thumbnails with tiny white play counts, one tile a soft opal glow with a striped U and 'Unreeling…', one with a small apricot 'Release' pill"
