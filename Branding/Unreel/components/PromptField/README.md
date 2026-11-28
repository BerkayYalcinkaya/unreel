# PromptField

The heart of the Unreel screen: a large card where the user describes a reel.

- `surface-1` card, `line` border, `radius-card`, `space-4` padding, 196px tall (150px while a reel is Unreeling).
- Text in `body-lg`; placeholder "Describe a reel…" (or "Describe your next reel…") in `text-3`; caret in `apricot`.
- Bottom row: character counter in `caption` `text-3` (left, only once typing), **Surprise me** chip (right) that fills a random prompt.
- Directly below: the **Style** chip (opens the style picker sheet). There is no model picker: Unreel chooses the model from the prompt and style, and the button shows the cost.
- Then the primary button "Unreel it · cost" and the caption "We pick the right model for this reel".

**Prompt phrase:** "a tall dark rounded text card (#1C1927) with a soft placeholder 'Describe a reel…' and a small 'Surprise me' pill in its bottom right corner"
