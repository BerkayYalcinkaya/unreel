/**
 * Creates (or refreshes) a dev account in the REAL project for "Dev sign in".
 *
 *   npm run dev-account            # orvion-unreel, Application Default Credentials
 *
 * - Auth user dev@unreel.test with a fresh random password (rotated each run).
 * - users/{uid} profile (setup complete), usernames/unreel.dev.
 * - testers/{uid}: allowed to use the mock purchase callables.
 * - wallets/{uid}: topped up to at least 2,000 coins.
 * - Merges DEV_LOGIN ("email:password") into ../env.json (chmod 600,
 *   git-ignored), next to FIREBASE_IOS_API_KEY. The password is never printed.
 *
 * Run the app with: flutter run --dart-define-from-file=env.json
 */
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { randomBytes } from 'crypto';
import { promises as fs } from 'fs';
import * as path from 'path';

const PROJECT_ID = 'orvion-unreel';
const EMAIL = 'dev@unreel.test';
const USERNAME = 'unreel.dev';
const MIN_COINS = 2000;

if (process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  console.error('dev-account is for the real project. The emulator has its own seeded tester.');
  process.exit(1);
}

initializeApp({ credential: applicationDefault(), projectId: PROJECT_ID });
const auth = getAuth();
const db = getFirestore();

async function main(): Promise<void> {
  const password = randomBytes(18).toString('base64url');
  let uid: string;
  try {
    const existing = await auth.getUserByEmail(EMAIL);
    uid = existing.uid;
    await auth.updateUser(uid, { password, emailVerified: true });
  } catch {
    const created = await auth.createUser({
      email: EMAIL,
      password,
      emailVerified: true,
      displayName: 'Unreel Dev',
    });
    uid = created.uid;
  }

  const name = await db.collection('usernames').doc(USERNAME).get();
  if (name.exists && name.get('uid') !== uid) {
    throw new Error(`Username ${USERNAME} belongs to another account.`);
  }

  const wallet = await db.collection('wallets').doc(uid).get();
  const coins = Number(wallet.get('coins') ?? 0);

  const batch = db.batch();
  batch.set(
    db.collection('users').doc(uid),
    {
      username: USERNAME,
      usernameLower: USERNAME,
      displayName: 'Unreel Dev',
      photoURL: null,
      bio: 'Dev account',
      createdAt: FieldValue.serverTimestamp(),
      lastLoginAt: FieldValue.serverTimestamp(),
      profileSetupComplete: true,
      followersCount: 0,
      followingCount: 0,
      blockedUsers: [],
      signUpProvider: 'password',
    },
    { merge: true },
  );
  batch.set(db.collection('usernames').doc(USERNAME), { uid, createdAt: FieldValue.serverTimestamp() });
  batch.set(db.collection('testers').doc(uid), { email: EMAIL, addedAt: FieldValue.serverTimestamp() });
  if (coins < MIN_COINS) {
    const top = MIN_COINS - coins;
    batch.set(
      db.collection('wallets').doc(uid),
      { coins: FieldValue.increment(top), updatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
    batch.set(db.collection('wallets').doc(uid).collection('ledger').doc(`dev_topup_${Date.now()}`), {
      delta: top,
      reason: 'dev_topup',
      refId: 'dev-account',
      createdAt: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();

  const out = path.resolve(__dirname, '../../env.json');
  let env: Record<string, string> = {};
  try {
    env = JSON.parse(await fs.readFile(out, 'utf8'));
  } catch {
    // first run: env.json does not exist yet
  }
  env.DEV_LOGIN = `${EMAIL}:${password}`;
  await fs.writeFile(out, JSON.stringify(env) + '\n', { mode: 0o600 });
  await fs.chmod(out, 0o600);
  console.log(`Dev account ready: ${EMAIL} (uid ${uid}), tester, coins >= ${MIN_COINS}.`);
  console.log(`Login saved to ${out} (git-ignored). Password not printed.`);
}

main().then(
  () => process.exit(0),
  (e) => {
    console.error(e instanceof Error ? e.message : e);
    process.exit(1);
  },
);
