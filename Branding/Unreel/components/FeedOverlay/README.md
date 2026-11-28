# FeedOverlay

Everything drawn over a full-screen video on Home: the quietest UI in the app.

## Anatomy
- **Top**: wordmark (24px tall, `unreel-wordmark`) left, search (magnifying-glass, 26px) right, over a `scrim` gradient (160px, top down).
- **Rail** (right, 12px from the edge): creator avatar (`size-avatar-rail`, white ring, apricot follow badge), like (heart), comments (chat-circle), share (share-fat), more (dots-three). Fill icons at `size-icon-rail` in `on-video` with a soft text shadow; the liked heart turns `apricot`. Counts in compact form (1,240 / 1.2K).
- **Caption** (bottom left, stops 84px from the right): @handle in `label` 16px, description in `body` with hashtags in `text-2`, then the **Unreel this** accent chip and the first line of the prompt in `caption` `text-2`.
- A 2px progress line on the bottom edge (`moon` on 18% moon).
- Bottom `scrim-strong` gradient (430px) and the TabBar in its over-video form.

## Rules
- Nothing else goes on the video: no badges, no glass, no extra buttons. The video is the hero.
- **Unreel this** opens the Unreel screen with this prompt and style filled in.
- Double-tap likes with a floating heart (`dur-float`).

**Prompt phrase:** "full-screen vertical video with minimal white overlay: a column of filled icons on the right (apricot heart with 1,240, comment 86, share), @handle and a two-line caption bottom left, and a small apricot pill 'Unreel this'"
