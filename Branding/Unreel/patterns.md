# Screen patterns

Every screen is 390pt wide in the references (assets → Screens, rendered at 2x). One primary apricot button per screen at most; the center Unreel tab does not count. Each section names the reference file to copy from.

## Home (feed) · `home-feed.png`
- Full-bleed 9:16 video, autoplaying, vertical swipe to the next. Chronological; no tabs above the feed.
- Chrome over video only: wordmark (24px) top left and search top right over a top `scrim` gradient; the action rail on the right; @handle, caption, hashtags (`text-2`), the **Unreel this** chip and the first line of the prompt at the bottom left; a 2px progress line; the TabBar in its over-video form. Components: FeedOverlay, TabBar.
- Unreel this opens the Unreel screen with that prompt and style filled in.
- Empty feed: "No reels yet. Your first one is a prompt away." with a primary "Unreel it" button.

## Unreel (making a video) · `unreel.png`, `sheet-style-picker.png`, `unreel-generating.png`
- ScreenHeader "Unreel" with CoinBalance and UnreelPlusBadge.
- PromptField (196px) with Surprise me; below it a single **Style** chip that opens the style picker BottomSheet. There is **no model picker**: Unreel chooses the model from the prompt and style.
- Primary button "Unreel it · cost"; under it the caption "We pick the right model for this reel".
- "Try a reel" section: two 9:16-ish image cards with a "Use prompt" tag.
- While generating: an UnreelingCard at the top, the field shrinks to 150px with the placeholder "Describe your next reel…", the button switches to **wait**, and a Toast confirms "We'll ping you when it's ready". One dream at a time.
- Not enough coins: Unreel+ members get the coin shop sheet; others get the Unreel+ paywall. The message is plain: "Short on coins: 40 to go."
- First tap for a free user can show the welcome gift BottomSheet (500 coins, once per account). It never starts a video by itself.

## Spells · `spells.png`
- ScreenHeader "Spells" with CoinBalance.
- Hero SpellCard (Spell of the week, 230px) then category rows (Polaroid, Cartoon, Cinematic…) of 132×176 SpellCards that scroll sideways and bleed off the right edge, each under a `headline` title with "See all". Sections `space-8` apart.
- Tapping a spell: full-screen preview, primary "Cast this spell · cost", then the photo picker (BottomSheet) and the Unreeling flow.

## You · `you-shared.png`, `you-unreleased.png`
- Top bar: @handle (`headline`) with share-network and gear-six icons.
- ProfileHeader, then ProfileTabs (Shared · Unreleased), then the 3-column VideoTile grid.
- Unreleased: the generating tile first, then finished videos with a **Release** tag; under the grid "Only you can see Unreleased reels." Release opens a BottomSheet for caption, hashtags and visibility, then publishes.

## Activity · `activity.png`
- ScreenHeader "Activity", then NotificationRows grouped under "Today" and "This week".
- Video-ready notifications come from the system avatar (opal disc, ink mark): "Poof. Your reel is ready. Release it when you like." Social rows: likes, comments, follows (Follow back chip), "rumi unreeled your prompt".
- Empty: "Quiet for now. Release a reel and the reactions land here."

## Unreel+ paywall · `paywall-unreel-plus.png`
- Full screen, no TabBar, close (x) top right on a `surface-2` disc.
- Soft opal radial light at the top, the primary app icon with `glow-opal`, the UnreelPlusBadge, a `display-xl` headline, one `body` `text-2` line, four benefit rows (icon in an `apricot-tint` disc), PlanOptions, the **opal** button and "Cancel anytime · Restore purchase · Terms".
- Shown once when entering the app, when a free user runs out of coins, and from the Unreel+ badge. Copy and prices on the reference are placeholders.

## Sheets and dialogs · `sheet-style-picker.png`, `dialog-confirm-delete.png`
- **BottomSheet** for everything that is a choice or a side task: style picker, photo picker, share, report, comments, Release details, coin shop, welcome gift.
- **ConfirmDialog** (centered) only for critical, irreversible actions: delete a video, delete the account, sign out, block someone, discard a typed prompt.
- Toasts for short confirmations that need no decision.

## States everywhere
- Loading: soft `surface-1` placeholders in the final shapes (no spinners in content areas); opal only when a reel is being generated.
- Errors: plain fact plus one light line and a way out: "That reel got tangled. Try again?" with a secondary "Try again".
- Offline: Toast with a `warning` icon: "You're offline. Your reels will wait."
