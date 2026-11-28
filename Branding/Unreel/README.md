Unreel is a generative social video app. People describe a reel (or cast a Spell on their own photo), Unreel turns it into a short 9:16 video, and they release the ones they love into a vertical feed. The brand **looks dreamy and magical** but **talks plainly and warmly**, with a light wink, for a **broad audience**: the magic lives in the light, color and motion, never in confusing UI or flowery words. There is one theme, **Lucid night**: a warm ink night lit by apricot, with a warm opal shimmer reserved for the moments a reel is being made.

Read this page first, then **Screen patterns** (how each screen is built) and **fal.ai prompt kit** (how to generate on-brand UI images). Reference renders of every core screen are in assets → Screens; logos in assets → Logos; mood frames in assets → Sample frames.

## Naming

Use these words exactly. They are part of the brand.

| Thing | Say | Never say |
| --- | --- | --- |
| The app | Unreel | Genso |
| Making a video | **Unreel** (verb): Unreel it · Unreeling… | Create, Generate |
| A video made in Unreel | **reel**: Describe a reel… · Delete this reel? | dream, creation |
| The making tab and screen | Unreel | Create |
| Ready-made templates | **Spells**: cast a spell | Templates, Inspirations |
| Private, not-yet-shared videos | **Unreleased** | Drafts |
| Sharing a video | **Release** | Publish, Post |
| Making your own from someone's video | **Unreel this** | Remix |
| Currency | **coins** (1,240 coins) | GCN, credits, stardust |
| Subscription | **Unreel+** | Pro, Premium |
| Tabs | Home · Spells · Unreel · Activity · You | Profile, Notifications |

## Content fundamentals

- **Language:** English. Sentence case everywhere (titles, buttons, tabs, chips); only the names Unreel and Unreel+ are capitalised. Never Title Case or ALL CAPS.
- **Voice:** clear and warm with a light wink. Each message states the plain fact first. Only about one message in three adds a small joke, and the joke comes from film and reels (Poof, tangled, rolling the film), not from magic or dreams. Costs, confirmations and anything about money stay plain.
- **No dream or magic words** in UI copy: dream, magic, stardust, enchanted, wish. The feature name Spells (cast a spell) is the one exception.
- **Pronouns:** talk to the user as *you / your*. The app never says *I*. *We* means the team: "We pick the right model for this reel".
- **Buttons:** verb first, 1 to 3 words, no punctuation. A button that spends coins shows the cost after a divider: Unreel it · 80.
- **Ellipsis** only for things in progress: Unreeling…, Describe a reel… (placeholder).
- **Numbers:** thousands separators (1,240); compact counts on video (1.2K, 5.1K).
- **No emoji** in system UI. User content can contain anything.
- Avoid "AI-powered", "magic button", "seamless", "unlock", exclamation marks and "please".

Approved copy:

| Moment | Copy |
| --- | --- |
| Primary action | Unreel it |
| Generating | Unreeling… Rolling the film. About 1 min. |
| Reel ready | Poof. Your reel is ready. |
| Empty | No reels yet. Your first one is a prompt away. |
| Not enough coins | Short on coins: 40 to go. |
| Failed | That reel got tangled. Try again? |
| One at a time | One reel at a time. This one is almost here. |
| Auto model | We pick the right model for this reel |
| Delete confirmation | Delete this reel? · It disappears from your profile and the feed. There's no undo. |
| Unreleased note | Only you can see Unreleased reels. |
| Activity empty | Quiet for now. Release a reel and the reactions land here. |
| Offline | You're offline. Your reels will wait. |
| Paywall headline | More reels, less waiting |

## Visual foundations

### Color
- Every screen sits on `night`. Layer by tone, never by shadow: `surface-1` (prompt field, cards, rows) → `surface-2` (chips, secondary buttons, sheets, dialogs) → `surface-3` (controls inside sheets and dialogs, pressed rows, toasts).
- Text is `moon` (primary), `text-2` (secondary), `text-3` (hints, timestamps, inactive tabs). `text-3` never sits on `surface-3`.
- `apricot` is the only brand accent. Use it for: the primary button (at most one per screen), the center Unreel tab, the active tab icon, the liked heart, the coin icon, the Unreel this chip, the follow badge and selected states (`apricot-tint` background with `apricot` text). Text on apricot is always `on-apricot`, never white.
- **Opal** (the 120deg gradient `opal-rose` → `opal-peach` → `opal-cream`) appears in exactly two places: **a reel being generated** (UnreelingCard, the generating tile, progress bars) and **Unreel+** (badge, paywall button, selected plan, app icon). Text on opal is `on-opal`. Never use opal for ordinary buttons, backgrounds or decoration.
- Status colors `success`, `warning`, `danger` always come with an icon and words; success and danger are not told apart by color alone. Destructive buttons are `danger` with `on-danger`.
- Over video, draw with `on-video` above a transparent-to-`scrim` gradient (`scrim-strong` behind titles on image cards). No glass, no blur.
- Every text pair named in a token's note meets WCAG 4.5:1.

### Typography
- **Bricolage Grotesque SemiBold** (`display`, `title`, `headline`, `display-xl`; −0.02em) for screen titles, sheet and dialog titles, section headings, spell names and the paywall hero.
- **Instrument Sans** (`body-lg`, `body`, `label`, `caption`, `micro`) for everything else: prompts, captions, buttons, meta, tabs.
- Never set body copy in Bricolage or a title in Instrument Sans. Never go below `micro` (12px).

### Spacing and layout
- 4px grid. Screen edge `space-5` (20). Card and field padding `space-4` (16). Between sections `space-8` (32). Between chips and pills `space-2`; between cards `space-3`.
- ScreenHeader: `display` title on the left, utilities on the right, 6px above, 18px below.
- TabBar (`size-tabbar`, 84) on every screen except the paywall and full-screen flows.
- The You grid is 3 columns of 9:16 tiles with 2px gutters, edge to edge.
- Home is full-bleed video; its chrome is only the wordmark and search at the top, the action rail on the right and the caption at the bottom left.

### Shape
- Buttons, chips, tags, the coin balance, the Unreel+ badge and the tab pill are pills (`radius-pill`).
- Cards and the prompt field `radius-card` (16); list rows `radius-field` (14); image tiles `radius-thumb` (12); notification thumbnails `radius-sm` (8); sheets (top corners) and dialogs `radius-sheet` (24). Grid tiles on You are square-cornered.
- Round caps everywhere a line ends, echoing the logo's bands.

### Depth
- Flat: surfaces separate by tone. The one effect is warmth: `glow-apricot` under the primary button and the center tab pill, `glow-opal` under the paywall button and icon. `lift` is only for toasts. No drop shadows on cards, no glassmorphism.

### Motion: floating
- Things drift in, nothing snaps or bounces. Enter: fade plus an 8px rise over `dur-float` with `ease-float`. Screen and sheet transitions `dur-base`. Taps and likes: scale to 0.96 over `dur-micro`. Exits use `ease-exit`.
- Ambient only while generating: the mark in the UnreelingCard drifts 4px over `dur-drift` with `ease-drift`.
- With Reduce Motion on, replace movement with fades and stop ambient loops.

### Imagery
- The user's video is the hero; never decorate behind it.
- Sample and marketing frames are cinematic and dreamy: warm lamplight and dusk, apricot and rose light on deep blue-black, gentle surreal touches (a whale in the clouds, a galaxy in a wardrobe). See assets → Sample frames.
- Avatars are circles; the profile avatar has a 2px `apricot` ring.

### Accessibility
- Focus: `focus-ring` (2px `night` gap, then 2px solid `apricot`).
- Touch targets at least 44×44. Icon-only buttons carry a label. Text scales with Dynamic Type; buttons grow rather than truncate.

## Iconography

- **Phosphor Icons** v2.1.1 (MIT). Flutter: `phosphor_flutter`. Web: `@phosphor-icons/web@2.1.1`.
- **Regular** weight by default; **Fill** for the active tab, the liked heart, the coin, and every icon drawn over video (legibility); **Bold** only for the plus in the center tab and the follow badge.
- Sizes: `size-icon` 24 default, `size-icon-tab` 25, `size-icon-rail` 32, `size-icon-chip` 17.
- Color: `moon` by default, `text-3` when inactive, `apricot` when active or selected, `on-video` over video.
- Icon map: Home `house` · Spells `magic-wand` · Unreel `plus` (Bold) · Activity `bell` · You `user` · coins `coins` · like `heart` · comment `chat-circle` · share `share-fat` · more `dots-three` · search `magnifying-glass` · style `palette` · surprise `shuffle` · settings `gear-six` · share profile `share-network` · find friends `user-plus` · delete `trash` · close `x` · views `play` · ready `bell-ringing` · no style `prohibit`.
- No emoji and no generic AI sparkle icons in the UI.

## Logo

- **Mark:** the striped U, three concentric bands with round caps; outside to inside `apricot`, `opal-rose`, `opal-cream`.
- **Wordmark:** the striped U followed by "nreel" in Bricolage Grotesque SemiBold, tight tracking, `moon` on dark (`unreel-wordmark.svg`), `night` on light (`unreel-wordmark-ink.svg`).
- **App icon:** primary `unreel-app-icon` (opal gradient ground, ink bands); alternate `unreel-app-icon-night` (night ground, opal bands).
- Clear space: the height of the wordmark's "n" on every side. Minimum: wordmark 16px tall, mark 20px, icon 29px.
- Don't recolor, add or remove bands, outline, rotate, stretch or add effects; don't set "Unreel" in another font as a logo; don't put the opal mark on an opal ground.
- Never let an image model draw the logo. Generate the image, then place the real SVG.

## Using this system

- Tokens: `tokens.json` (and the generated `tokens.css`, custom properties such as `--night`, `--apricot`, `--space-5`). Typography classes match the style names (`.display`, `.body`).
- Components: `components/bundle.css` holds a reference implementation (`ur-` classes); each component card has guidelines and a **Prompt phrase** that describes it to an image model.
- Paywall prices, trial lengths and benefits shown anywhere in this system are placeholders: real values come from RevenueCat offerings.
