# Unreel backend contract

Firebase project `orvion-unreel` (display name "Unreel"). Region **us-central1** for Firestore and every Cloud Function. iOS app `com.orvion.unreel`.

The Flutter app and Cloud Functions both follow this file. Change it first, then the code.

## Rules of the road

- Clients never write coins, prices, post status, video URLs, live clips or notifications. Those are written only by Cloud Functions (Admin SDK).
- Every generation goes through a callable that debits coins **in a Firestore transaction** together with a ledger entry, then submits to fal with a webhook. On failure, coins are refunded with a second ledger entry.
- fal is called via the queue REST API (`POST https://queue.fal.run/{endpoint}?fal_webhook={url}` with `Authorization: Key ${FAL_API_KEY}`), same as Genso.
- Secrets (set by the project owner, values never in code or chat): `FAL_API_KEY`, `FAL_WEBHOOK_SECRET`.
- Param `ALLOW_MOCK_PURCHASES` (boolean, default `true`): enables the mock purchase callables until the store (RevenueCat) is integrated. Outside the emulator they also require a `testers/{uid}` doc (Admin SDK / console only; rules deny all client access), otherwise `permission-denied`. `npm run dev-account` creates a tester.

## Prices (server is the source of truth; the app mirrors them for display)

Coin net value = $4.99 / 1,000 coins × 0.84 (store cut) = **$0.0041916**.
Margin = **0%** for now (margin decided later). `coins = ceil(usdPerSecond × seconds × (1 + margin) / coinNetValue)`.

| Use | fal endpoint | Settings | Official price | Coins |
|---|---|---|---|---|
| Reel (`generateReel`) | one of the reel models below; `auto` = H3 Max | see "Reel models" | | **36–573** (auto 96) |
| Spell, step 1 (image) | `fal-ai/nano-banana-2/edit` | prompt = card `nanobananaPrompt`, image_urls `[card thumbnailUrl, user photo]`, aspect_ratio `auto`, resolution `1K`, num_images 1, limit_generations true, enable_web_search false | $0.08 | |
| Spell, step 2 (video) | `xai/grok-imagine-video/image-to-video` | prompt = card `grokPrompt`, image_url = step-1 still (or the photo if no `nanobananaPrompt`), duration 6, resolution `720p`, aspect_ratio `auto` | $0.07/s → $0.42 + $0.002 image | **120** with step 1, **101** without |
| Live clip, H3 Max | `minimax/h3-max/text-to-video` | duration 5, resolution `480P`, aspect_ratio `9:16`, prompt_expansion_mode `balanced` | $0.05/s → $0.25 | **60** per clip |
| Live clip, FLUX 3 Max | `blackforestlabs/flux-3-max/text-to-video` | duration `"5"`, resolution `720p`, aspect_ratio `9:16`, generate_audio `true`, reasoning_level `low` | $0.17/s (regular) → $0.85 | **203** per clip |

Prices from fal.ai on 2026-11-28 (H3 Max: fal.ai/minimax-h3-max; FLUX 3 Max: model page, regular rate after the promo ends 2026-12-08).

Output: `video.url` on every endpoint. H3 Max also returns `expanded_prompt` (shown as the scene prompt).

Mock purchases: coin packs 1,000 / 2,000 / 5,000 / 10,000. Unreel+ weekly: +1,000 coins and `unreelPlusUntil = now + 7 days`.


## Reel models (2026-11-28)

The Unreel screen's model picker. Price = fal's official per-second rate × clip length, margin 0, rounded up to whole coins (`coinsFor`). Rates read from each model's fal page on 2026-11-28. Every request is vertical (`aspect_ratio` `9:16`), 5 s unless noted. Seedance is never offered. `expandedPrompt` is filled from `expanded_prompt` (H3) or `actual_prompt` (Wan); other models leave it null.

| Tier | id | Name | fal endpoint | Input | Rate → clip | Coins |
|---|---|---|---|---|---|---|
| Budget | `grok-lite` | Grok Imagine Lite | `xai/grok-imagine-video/v1.5/lite/text-to-video` | duration 5, resolution `720p`, generate_audio true | $0.03/s → $0.15 | **36** |
| Budget | `h3-max-turbo` | H3 Max Turbo | `minimax/h3-max-turbo/text-to-video` | duration 5, resolution `768P`, prompt_expansion_mode `balanced` | $0.04/s → $0.20 | **48** |
| Budget | `pixverse-v6` | PixVerse V6 | `fal-ai/pixverse/v6/text-to-video` | duration 5, resolution `720p`, generate_audio_switch true | $0.06/s → $0.30 | **72** |
| Standard | `h3-max` | H3 Max (auto) | `minimax/h3-max/text-to-video` | duration 5, resolution `768P`, prompt_expansion_mode `balanced` | $0.08/s → $0.40 | **96** |
| Standard | `gemini-omni-flash` | Gemini Omni Flash | `google/gemini-omni-flash/v1.2/text-to-video` | duration 5, resolution `720p` (audio always on) | $0.0819/s → $0.41 (+ tiny token charge, ignored) | **98** |
| Standard | `wan-3` | Wan 3.0 | `alibaba/wan-3.0/text-to-video` | duration 5, resolution `720p`, audio true, enable_prompt_expansion true | $0.10/s → $0.50 | **120** |
| Standard | `kling-3-standard` | Kling 3.0 | `fal-ai/kling-video/v3/standard/text-to-video` | duration `"5"`, generate_audio true | $0.126/s → $0.63 | **151** |
| Premium | `grok-1.5` | Grok Imagine | `xai/grok-imagine-video/v1.5/text-to-video` | duration 5, resolution `720p`, generate_audio true | $0.14/s → $0.70 | **168** |
| Premium | `kling-3-pro` | Kling 3.0 Pro | `fal-ai/kling-video/v3/pro/text-to-video` | duration `"5"`, generate_audio true | $0.168/s → $0.84 | **201** |
| Premium | `flux-3-max` | FLUX 3 Max | `blackforestlabs/flux-3-max/text-to-video` | duration `"5"`, resolution `720p`, generate_audio true, reasoning_level `high` | $0.17/s → $0.85 | **203** |
| Premium | `veo-3.1-fast` | Veo 3.1 Fast | `fal-ai/veo3.1/fast` | duration `"6s"` (no 5 s option), resolution `720p`, generate_audio true | $0.15/s → $0.90 | **215** |
| Ultra | `veo-3.1` | Veo 3.1 | `fal-ai/veo3.1` | duration `"6s"`, resolution `720p`, generate_audio true | $0.40/s → $2.40 | **573** |

Not verified against real fal (owner tests): request schemas of the new models and that each returns `video.url`. H3 models are treated as silent (fal doesn't say).


## Auto suggestion

When the user taps **Unreel it** with model **Auto**, the app calls `recommendReelModel` and shows a pop-up: the suggested model, its coins and a one-line reason, with **Unreel with <model>** (accept) or **Choose another** (opens the model list).

- Server: `functions/src/recommend.ts`. A synchronous call to `https://fal.run/fal-ai/any-llm` (model `google/gemini-2.5-flash`, temperature 0.2, max 120 tokens, 8 s timeout; $0.001 per request). The system prompt lists every reel model with its price and strengths and asks for `{"model","reason"}` JSON: cheapest model that does the prompt well, sound only when speech/music matters, premium only for realistic people/dialogue, never `veo-3.1` unless asked.
- Capped at 30 LLM suggestions per user per hour (`rateLimits/{uid}`: `recommendWindowStart`, `recommendCount`; functions only, rules deny clients). Over the cap, or if the counter fails, the keyword rules answer for free.
- The answer is accepted only if `model` is a known reel id. Otherwise, on error or timeout, keyword rules pick (`source: "rules"`): speech/music words → `gemini-omni-flash`, anime/cartoon words → `pixverse-v6`, else `h3-max`. The emulator always uses the rules (fal is never called there).
- `generateReel` still accepts `model: auto` (→ H3 Max) for older clients; the app now sends the chosen id and length.
- The Unreel it button shows no price. Every reel goes through an approval sheet (model, length 5/10 s or Veo 4/6/8 s, price for that length) before coins move; "Choose another" opens the model list.

## Firestore

Timestamps are Firestore `Timestamp`s. Ids in `{}`.

### `users/{uid}` (profile, public to signed-in users)
`username` (string, unique, 3–20 chars `[a-z0-9._]`), `usernameLower`, `displayName`, `photoURL`, `bio`, `createdAt`, `lastLoginAt`, `profileSetupComplete` (bool), `followersCount` (int, functions only), `followingCount` (int, functions only), `blockedUsers` (string[]), `notificationsFrom` (`always` default \| `following` \| `never`; owner-writable, rules allow only these values; like/comment/follow/liveStarted notifications respect it), `signUpProvider`, `isSeed` (bool, demo content only).

- Owner creates/updates own doc. Owner may not write `followersCount`, `followingCount`, `isSeed`.
- Username uniqueness: `usernames/{usernameLower}` → `{ uid }`. Owner creates/deletes the doc for their own uid in the same batch as the profile write; rules check `usernames/{name}` does not exist on create.

### `users/{uid}/following/{targetUid}` → `{ createdAt }`
Owner creates/deletes. Trigger mirrors `users/{targetUid}/followers/{uid}`, updates both counters, writes a `follow` notification to the target.

### `users/{uid}/followers/{followerUid}` → `{ createdAt }`
Functions only. Readable by signed-in users.

### `users/{uid}/notifications/{id}`
`type` (`like` | `comment` | `follow` | `generationComplete` | `liveStarted`), `actorUid`, `actorUsername`, `actorPhotoURL`, `postId`, `postThumbnailUrl`, `commentText`, `liveId`, `createdAt`, `readAt` (null until read). Functions write; owner reads and may only set `readAt`.

### `wallets/{uid}` (owner read, functions write)
`coins` (int ≥ 0), `unreelPlusUntil` (Timestamp | null), `updatedAt`.
`wallets/{uid}/ledger/{id}` → `{ delta, reason, refId, createdAt }` (functions only, owner read).
Missing wallet doc means 0 coins, no Unreel+.

### `posts/{postId}`
`uid`, `kind` (`reel` | `spell`), `prompt`, `expandedPrompt`, `description`, `hashtags` (string[]), `modelId`, `spellId`, `categoryId`, `status` (`generating` | `ready` | `error`), `isPublished` (bool), `visibility` (`public`), `videoUrl`, `thumbnailUrl`, `storagePath`, `createdAt`, `publishedAt`, `generationStartedAt`, `likesCount`, `commentsCount`, `viewCount`, `errorMessage`, `falRequestId`, `coinsCharged`, `isSeed`.

- Create: functions only (generation callables).
- Read: signed in and (`isPublished == true` or owner).
- Owner update: only `description`, `hashtags`, `isPublished`, `visibility`, `publishedAt`.
- Owner delete.
- `posts/{postId}/likes/{uid}` → `{ createdAt }`: user creates/deletes own like. Trigger updates `likesCount`, `like` notification to the owner (not for self-likes).
- `posts/{postId}/comments/{commentId}` → `{ uid, text (1–500), createdAt }`: user creates with own uid, deletes own. Trigger updates `commentsCount`, `comment` notification.

Feed query: `isPublished == true && status == 'ready'` ordered by `createdAt desc` (needs composite index). Profile: `uid == X` (+ `isPublished == true` for other users) ordered by `createdAt desc`.

### `reports/{id}`
`reporterId` (== auth uid), `targetPostId`, `targetUserId`, `reason`, `createdAt`, `status: 'pending'`. Create only.

### `spellCategories/{categoryId}` and `spellCategories/{categoryId}/cards/{cardId}`
Category: `title`, `order`, `isActive`. Card: `title`, `prompt`, `thumbnailUrl`, `videoUrl`, `order`, `isActive`. Read signed-in; written by the seed script / admin only.

### `lives/{liveId}` (read signed-in, functions write)
`hostUid`, `modelId` (`h3-max` | `flux-3-max`), `status` (`starting` | `live` | `ended`), `createdAt`, `startedAt` (playback clock origin, set a few seconds in the future so clip 0 is ready), `endsAt`, `totalSlots` (int), `coinsPerClip`, `totalCoins`, `viewerCount`, `currentScenePrompt`, `pendingPrompts` (array of `{ commentId, uid, text }`, FIFO).

Slot `n` plays from `startedAt + n × 5s` to `startedAt + (n+1) × 5s`. `endsAt = startedAt + totalSlots × 5s`.

- `lives/{liveId}/clips/{slot}` (doc id = slot zero-padded to 5 digits, e.g. `00007`): `slot`, `prompt` (scene prompt shown; H3 `expanded_prompt` when available), `request` (what the user typed, null for continuation clips), `byUid`, `commentId`, `status` (`generating` | `ready` | `error`), `videoUrl`, `falRequestId`, `createdAt`, `readyAt`. Functions only.
- `lives/{liveId}/comments/{id}`: `uid`, `text` (1–200), `kind` (`chat` | `prompt`), `coins`, `createdAt`. Clients create only `kind == 'chat'` with `coins == 0` and their own uid. Prompts go through `sendLivePrompt`.
- `lives/{liveId}/viewers/{uid}` → `{ joinedAt }`: user creates/deletes own. Trigger updates `viewerCount`.

The app plays the clip for the current slot; if it is not ready yet, it keeps looping the latest ready clip.

## Storage

- `uploads/{uid}/{file}`: owner write (image/*, ≤ 10 MB), owner read. Spell input photos.
- `avatars/{uid}/{file}`: owner write (image/*, ≤ 5 MB), signed-in read.
- `videos/{uid}/{postId}.mp4`, `thumbs/{uid}/{postId}.jpg`, `seed/**`: signed-in read, no client write.
Functions store files with a `firebaseStorageDownloadTokens` metadata token and save the token download URL in Firestore.

## Callables (`us-central1`, all require auth)

| Name | Input | Output | Notes |
|---|---|---|---|
| `generateReel` | `{ prompt, style?, model?, seconds? }` (`model`: `auto` or a reel model id from "Reel models", default `auto`; unknown → `invalid-argument`) | `{ postId }` | One generating post per user at a time (`failed-precondition` "One reel at a time."). Debits the model's fal rate × `seconds` in coins. `seconds` must be one of the model's lengths (5 or 10; Veo 4, 6 or 8; default 5, Veo 6), else `invalid-argument`. `auto` routes to H3 Max (96) for now. Post `modelId` = the fal endpoint used. |
| `recommendReelModel` | `{ prompt, style? }` | `{ model, coins, reason, source }` | The "Auto" suggestion. Free for the user. See "Auto suggestion". |
| `castSpell` | `{ categoryId, cardId, imageBase64 }` (JPEG data URI or raw base64, ≤ 8 MB) | `{ postId }` | Genso's two-step flow. Debits 120 (101 if the card has no `nanobananaPrompt`) before any fal work. Stores the photo at `uploads/{uid}/…`; runs step 1 and waits for it (≤ 90 s, polled every 5 s), saves the still to `swapped/{uid}/{postId}.png` (post `swappedImageUrl`, `thumbnailUrl`); then queues step 2 with the webhook like any post. A failed step 1 refunds and returns `internal`. Cards carry `prompt`, `nanobananaPrompt` (optional) and `grokPrompt`. |
| `startLive` | `{ modelId, coins, prompt }` | `{ liveId }` | `totalSlots = floor(coins / coinsPerClip)` (≥ 1), charges `totalSlots × coinsPerClip`. One running live per host. Notifies followers (`liveStarted`). |
| `sendLivePrompt` | `{ liveId, text }` | `{}` | Debits one clip, adds a `prompt` comment, pushes to `pendingPrompts`, `totalSlots += 1`, `endsAt += 5s`. |
| `endLive` | `{ liveId }` | `{}` | Host only: sets `status: ended`, `endsAt = now`, refunds unplayed slots not yet generated. |
| `deleteMyAccount` | `{}` | `{}` | Deletes the user's posts, follows, wallet, username, profile, then the auth user. |
| `mockPurchaseCoins` | `{ coins }` (1000/2000/5000/10000) | `{ coins }` | Only when `ALLOW_MOCK_PURCHASES` and the caller is a tester. |
| `mockPurchaseUnreelPlus` | `{}` | `{ unreelPlusUntil }` | Only when `ALLOW_MOCK_PURCHASES` and the caller is a tester. |
| `mockCancelUnreelPlus` | `{}` | `{}` | Only when `ALLOW_MOCK_PURCHASES` and the caller is a tester. |

Errors use `HttpsError` codes: `unauthenticated`, `invalid-argument`, `failed-precondition` (not enough coins → message "Short on coins: N to go."), `resource-exhausted`, `internal`.

## Live clip pipeline

- Each slot is generated just in time by a Cloud Tasks function (`onTaskDispatched`) scheduled `leadSeconds` before the slot starts (H3 Max 10 s, FLUX 3 Max 20 s). `startLive` sets `startedAt = now + leadSeconds + 2s` and generates slot 0 immediately; it schedules a task for every slot; `sendLivePrompt` schedules the new last slot.
- The task takes the first `pendingPrompts` entry if any (that clip gets `request`, `byUid`, `commentId`), otherwise makes a continuation clip. Prompt sent to fal: `"{currentScenePrompt} Next: {request}"` or `"{currentScenePrompt} The scene continues, same characters and setting, camera keeps moving."`. On ready, `currentScenePrompt` = the clip's shown prompt.
- Live clips keep fal's `video.url` (no copy to Storage).

## Webhook

`falWebhook` (HTTPS, us-central1). URL: `https://us-central1-orvion-unreel.cloudfunctions.net/falWebhook?secret={FAL_WEBHOOK_SECRET}&kind={post|liveClip}&id={postId | liveId}&slot={slot}`.
- `post`: download `video.url`, upload to `videos/{uid}/{postId}.mp4`, extract the first frame to `thumbs/{uid}/{postId}.jpg` (ffmpeg; skip on failure, spells fall back to the input photo), set `status: ready`, `videoUrl`, `thumbnailUrl`, `expandedPrompt`, write `generationComplete` notification. On error: `status: error`, refund, `errorMessage`.
- `liveClip`: set clip `ready`, `videoUrl`, `prompt` (expanded_prompt when present), update `currentScenePrompt`. On error: clip `error` (the app keeps looping the previous clip).
- Idempotent: ignore if the target is no longer `generating`.

Safety net: `checkStuckGenerations` every 10 minutes polls fal for posts `generating` > 10 min; after 30 min marks error and refunds.

## Demo live (presentation only)

A live doc with `isDemo: true` never calls fal.
- Fields: everything a normal live has, plus `isDemo: true`, `demoClipCount` (N), `demoScenes` (array of `{ videoUrl, prompt }`, the seed scene library used to answer prompts).
- Clips `00000…` to N−1 are seeded `ready` clips (seed videos + their scene prompts). Playback: the clip for slot s is the clip doc at exactly slot s if one exists (a prompt answer), otherwise clip `s mod N`.
- `sendLivePrompt` on a demo live: same validation, debit, prompt comment, `endsAt += 5s` and `totalSlots += 1` as a normal live, but no fal and no Cloud Task: the request is matched by keywords against `demoScenes` (fallback: a random scene, never the one playing) and written immediately as a `ready` clip at slot `max(currentSlot + 1, last answered slot + 1)` with `request`, `byUid`, `commentId`. Coins are test coins (mock purchases) in this phase.
- `endLive` / natural end behave normally (no refunds for demo clips). Seed recreates it with `startedAt = now`, `endsAt = now + 1 year` so a presentation never reaches the end; the app shows a rolling 3 h countdown for demo lives (`LiveStreamModel.remainingAt`).

## Seed (demo content)

`functions/scripts/seed.ts` (run by the project owner): uploads `assets/mock/videos|thumbs|avatars` to `seed/…`, writes spell categories/cards (8 categories, same as the app mock), 10 demo users (`isSeed: true`, no auth accounts) and their 24 posts. `--wipe` deletes everything with `isSeed == true`. One demo live (see above) by a seed creator, with ~24 looping clips and some seeded chat/prompt comments; it is replaced on every seed run.
