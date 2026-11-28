# Unreel

**Generative social media.** An iOS app where every post is an AI-made reel. Type an idea, pick a model (or let Auto pick), and get a short vertical video. Spells turn your photo into a reel, and Endless Live is an AI stream viewers steer with prompts.

Flutter + Firebase. Videos are made by models on [fal](https://fal.ai).

## Run it

Needs a Mac with Flutter and Xcode.

```sh
git clone https://github.com/BerkayYalcinkaya/unreel && cd unreel
flutter pub get
open -a Simulator
flutter run
```

The app connects to the live backend. Sign in with the demo account:

| Email | Password |
|---|---|
| `demo@unreel.test` | `unreel-demo` |

## Keys

There are no secret keys in this repo. The fal API key lives only in Firebase Secret Manager and is used by Cloud Functions; the app never sees it. The Firebase config in `lib/firebase_options.dart` is the app's public client ID (it ships inside every app build), restricted to this app and protected by Firestore rules and server checks.

## How it works

```
iOS app ──► Firebase (Auth, Firestore, Storage)
   │
   └──► Cloud Functions ──► fal ──► video saved to Storage ──► reel appears in the app
```

The server charges coins (fal's price, no margin) before each video. Details: [`docs/backend-contract.md`](docs/backend-contract.md).

## More

- Run everything offline with the Firebase emulators and a fake fal: [`functions/README.md`](functions/README.md)
- Deploy your own backend: [`functions/README.md`](functions/README.md)
- Tests: `cd functions && npm test`
