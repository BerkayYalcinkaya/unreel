# fal.ai prompt kit

How to generate Unreel UI images on fal.ai that match this system. Prompts are in English on purpose: image models follow English best.

## Models and settings
- **Text only:** `google/nano-banana-2.1`. Aspect `9:16` for one phone screen, `16:9` for boards and pitch-deck visuals. Resolution `2K`.
- **With references (recommended):** `google/nano-banana-2.1/edit` with `image_urls`. Attach `unreel-screens-overview.png` plus the one or two reference screens closest to what you want (assets → Screens), and sample frames for content (assets → Sample frames).
- Generate 2 to 4 variations, keep the best, then fix details with another edit pass ("keep everything, change only…").

## 1 · The style block (paste into every prompt)

```
Mobile app UI for "Unreel", a generative AI video social app, iPhone screen 390x844, dark theme called Lucid night.
Background deep ink night #13111C. Layers use slightly lighter ink surfaces #1C1927, #252233 and #302C40, separated by tone only, no drop shadows, no glass, no blur.
Text is warm moonlight cream #F3EDE2, secondary text soft lilac grey #B4ADC0, hints #958FA6.
One accent only: warm apricot #FFB088, used for the single main pill button (dark brown #2A1608 label with a soft apricot glow), the center tab pill with a plus, active icons, the liked heart and coin icons.
A warm opal gradient (rose #FFB3C7 to peach #FFC9A3 to cream #FFF0B8) appears only on the "Unreel+" badge and on anything that is currently generating.
Headings in a characterful contemporary grotesque like Bricolage Grotesque SemiBold, tight letter spacing; all other text in a clean sans like Instrument Sans. Sentence case everywhere.
Thin rounded line icons in the Phosphor style; filled icons only when active or over video.
Rounded shapes: pill buttons and chips, 16px card corners, 24px sheet corners. Generous 20px screen margins on a 4px grid.
Bottom tab bar with five items: Home, Spells, a glowing apricot pill with a plus in the center, Activity, You.
Content images are cinematic, dreamy, warm dusk and lamplight tones.
Softly magical mood in the visuals, while all UI text stays plain and short. Crisp, high-fidelity UI render, flat, front-facing, no device frame unless asked.
```

## 2 · Screen blocks (add one after the style block)

**Home feed**
```
Screen: full-screen vertical video of [scene]. Minimal white UI over the video: small "Unreel" wordmark top left and a search icon top right; on the right a vertical column of filled white icons with counts (round avatar with a tiny apricot plus badge, apricot filled heart "1,240", comment "86", share "Share", three dots); bottom left "@lunaria", a two-line caption with grey hashtags, a small apricot pill "+ Unreel this" next to a faded prompt line; a thin progress line; the tab bar is transparent over a dark gradient with Home active.
```

**Unreel (make a video)**
```
Screen: large title "Unreel" top left; top right a small dark coin pill "1,240" and a gradient "Unreel+" pill. A tall dark rounded text card with the prompt "[prompt]" and a small "Surprise me" pill in its corner; below it one dark chip "Style: Cinematic" with a small caret; a full-width apricot pill button "Unreel it | coin 80" with a soft glow; tiny grey caption "We pick the right model for this reel"; a section "Try a reel" with two rounded image cards tagged "Use prompt". Tab bar with the center pill.
```

**Unreeling (generating)**
```
Screen: the Unreel screen while a video generates: at the top a dark card with a thin rose-peach-cream gradient border, a small gradient thumbnail holding a striped U, the text "Unreeling…" and "Rolling the film. About 1 min." and a soft gradient progress bar at 60%; the main button is muted dark grey; a small dark floating toast near the bottom "We'll ping you when it's ready" with an apricot bell and "Got it".
```

**Spells**
```
Screen: title "Spells" with a coin pill; a large rounded hero image card "Spell of the week" / "Wardrobe galaxy" with an apricot "Cast spell" tag; below, the section "Polaroid" with "See all" and a sideways row of tall rounded portrait image cards with titles over a dark gradient; then "Cartoon" with another row.
```

**You (profile)**
```
Screen: "@lunaria" top left with share and settings line icons; a round avatar with a thin apricot ring, bold name "Luna Ray", a small stats row "24 videos · 1.2K followers · 180 following", a grey bio line, a wide dark "Edit profile" pill and a small round icon button; two text tabs "Shared" (active, apricot underline) and "Unreleased · 3"; a three-column edge-to-edge grid of tall video thumbnails with tiny play counts.
```

**Activity**
```
Screen: title "Activity"; small grey group labels "Today" and "This week"; rows with round avatars, two-tone text (bold name, regular action), small grey timestamps and tall video thumbnails on the right; the first row has a gradient disc with a striped U and reads "Poof. Your reel is ready."; one row has an apricot "Follow back" pill.
```

**Unreel+ paywall**
```
Screen: full screen without tab bar; a soft rose and peach light glows at the top; a rounded app icon with a gradient background and a dark striped U; a gradient "Unreel+" pill; big headline "More reels, less waiting"; four benefit rows with apricot line icons in soft circles; two plan cards, the selected one outlined with the rose-to-cream gradient and a "Save 58%" pill; a full-width gradient pill button "Start my free week"; tiny grey links underneath.
```

## 3 · A new screen (template)

```
[STYLE BLOCK]
Screen: [name of the screen and its purpose in one sentence].
Layout top to bottom: [header: large title "..." left, utilities right] · [main content: ...] · [one primary apricot pill button "..." if the screen has a main action] · tab bar with [active tab] active.
Use only the components of this app: pill buttons, dark chips, rounded dark cards, image cards with a dark bottom gradient and a bold title, bottom sheets with rounded top corners, centered dialogs only for destructive confirmations.
Copy is short, sentence case, plain and warm, with at most an occasional light film pun and never the words dream or magic, for example "[one line in the brand voice]".
```

## 4 · Reference edit (template, for nano-banana edit)

```
Use the attached Unreel screens as the exact style reference: same colors, typography, spacing, corner radii, icons, tab bar and tone.
Design a new screen: [describe it].
Keep the dark #13111C background, the single apricot accent and the opal gradient only for [generation / Unreel+ / nowhere on this screen].
Do not add new colors, glass effects, drop shadows, emoji or sparkle icons. Do not draw the logo.
```

## 5 · Guardrails (add when results drift)

```
Avoid: purple or blue neon gradients, glassmorphism, heavy drop shadows, light mode, more than one accent color, title case, emoji, sparkle or star icons, generic stock UI, extra navigation tabs, model or quality pickers, a "Create" or "Generate" button (the action is "Unreel it"), the words "dream" or "magic" in any UI text (a made video is a "reel").
```

## After generating
- Check every word for spelling: Unreel, Unreel+, coins, Spells, Unreleased. Models misspell small text; fix it in an edit pass or in design tools.
- Replace any drawn logo with the real file from assets → Logos.
- Check one primary apricot button per screen and opal only where allowed.
- For the pitch deck: reuse the style block, ask for 16:9 compositions of 2 to 3 phone screens floating on #13111C with soft apricot light, and set headlines in Bricolage Grotesque.
