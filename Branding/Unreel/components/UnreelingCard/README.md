# UnreelingCard

The status of a reel being generated: the main home of opal in the app.

- A 1.5px warm-opal ring around a `surface-1` card (`radius-card`).
- Left: a 56×76 opal thumbnail with the ink mark (`unreel-mark-ink`) drifting 4px up and down (`dur-drift`, `ease-drift`); static when Reduce Motion is on.
- Right: "Unreeling…" in `label`, a short status line in `caption` `text-2` with the time estimate, and a 6px opal progress bar on `surface-3`.
- Sits at the top of the Unreel screen while generating; the Unreel it button switches to **wait**. Only one reel generates at a time.
- When done: the card floats out, an Activity notification "Poof. Your reel is ready." arrives and the video lands in **Unreleased**.
- Status line pool: "Rolling the film.", "Setting the scene.", "Almost there." Keep it to film words, never magic or dreams.

**Prompt phrase:** "a dark card with a thin rose-peach-cream gradient border, a small gradient thumbnail with a striped U logo, text 'Unreeling…' and a soft gradient progress bar"
