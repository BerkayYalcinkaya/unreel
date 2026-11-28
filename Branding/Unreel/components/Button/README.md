# Button

Pill-shaped action button; the apricot primary marks the one thing a screen is for.

## Variants
- **primary**: `apricot` fill, `on-apricot` label, `glow-apricot`. At most one per screen (the tab bar pill does not count). Unreel it, Cast this spell, Use Cinematic.
- **secondary**: `surface-2` fill, `moon` label; inside a sheet or dialog use `surface-3`. Edit profile, Keep it.
- **danger**: `danger` fill, `on-danger` label. Only in a ConfirmDialog for an irreversible action.
- **opal**: warm opal gradient, `on-opal` label, `glow-opal`. Only for buying Unreel+.
- **wait**: `surface-2` fill, `text-3` label, no glow. Shown while a reel is Unreeling (one at a time). Keep it tappable: a tap explains why it waits.

## Sizes
- Block: `size-button` (54) tall, full width inside the `space-5` screen edge.
- Compact: `size-button-compact` (42), in rows. Dialog buttons: `size-dialog-button` (48). Icon-only: 42 square.

## The consumer provides
- A label: verb first, 1 to 3 words, sentence case, no punctuation (Unreel it, Release, Delete video).
- Optionally a leading Phosphor Regular icon (20px) and a cost: coin icon (Fill) + number after a 1px divider. Every action that spends coins shows its cost on the button.

## Do and don't
- Do keep one primary per screen. Do show the cost before the user taps.
- Don't use opal or danger for anything else. Don't use white text on apricot. Don't disable: use **wait** and explain.

Motion: press scales to 0.96 over `dur-micro` with `ease-float`.

**Prompt phrase:** "a full-width pill button in warm apricot #FFB088 with dark brown #2A1608 label 'Unreel it', a thin divider, a small coin icon and '80', soft apricot glow under it"
