# Chip

A 36px pill for options, filters and quick actions next to content.

## Variants
- **default**: `surface-2` fill, `moon` text, optional Phosphor Regular icon (`size-icon-chip`) and a `text-3` caret when it opens a sheet (Style: Cinematic).
- **selected**: `apricot-tint` fill with `apricot` text. One selected chip per filter row (All).
- **accent**: `apricot` fill, `on-apricot` text, 38px. Only "Unreel this" on the feed.
- **tag** (26px): sits on top of an image. Dark translucent by default (Use prompt); apricot for Release on Unreleased tiles.

## The consumer provides
- A short label in sentence case; an optional leading icon; for a picker chip, the current value after a colon (Style: Cinematic).

## Rules
- Gap between chips `space-2`. Rows of filter chips scroll sideways and bleed off the right edge.
- Inside sheets use `surface-3` so the chip stays visible.
- The model is never a chip: Unreel picks the model from the prompt and style.

**Prompt phrase:** "small dark pill chips (#252233) with cream text and thin line icons, one selected chip tinted apricot with apricot text"
