/**
 * Creates or resets the PUBLIC demo account on the real project.
 *
 *   npm run demo-account           # orvion-unreel, Application Default Credentials
 *
 * - demo@unreel.test / unreel-demo (public on purpose: the README lists it so
 *   the team and judges can sign in on the normal sign-in screen).
 * - Not a tester: it cannot use the mock purchase callables, so nobody can
 *   mint coins with it.
 * - Every run resets its wallet to exactly DEMO_COINS. That balance is the
 *   most fal credit anyone can spend through it (~$0.0042 per coin).
 */
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const PROJECT_ID = 'orvion-unreel';
export const DEMO_EMAIL = 'demo@unreel.test';
export const DEMO_PASSWORD = 'unreel-demo';
const USERNAME = 'unreel.demo';
const DEMO_COINS = 1000;

if (process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  console.error('demo-account is for the real project. The emulator has its own seeded tester.');
  process.exit(1);
}

initializeApp({ credential: applicationDefault(), projectId: PROJECT_ID });
const auth = getAuth();
const db = getFirestore();

async function main(): Promise<void> {
  let uid: string;
  try {
    const existing = await auth.getUserByEmail(DEMO_EMAIL);
    uid = existing.uid;
    await auth.updateUser(uid, { password: DEMO_PASSWORD, emailVerified: true, disabled: false });
  } catch {
    const created = await auth.createUser({
      email: DEMO_EMAIL,
      password: DEMO_PASSWORD,
      emailVerified: true,
      displayName: 'Unreel Demo',
    });
    uid = created.uid;
  }

  const name = await db.collection('usernames').doc(USERNAME).get();
  if (name.exists && name.get('uid') !== uid) {
    throw new Error(`Username ${USERNAME} belongs to another account.`);
  }

  const wallet = await db.collection('wallets').doc(uid).get();
  const before = Number(wallet.get('coins') ?? 0);

  const batch = db.batch();
  batch.set(
    db.collection('users').doc(uid),
    {
      username: USERNAME,
      usernameLower: USERNAME,
      displayName: 'Unreel Demo',
      photoURL: null,
      bio: 'Public demo account',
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
  // Never a tester: no free coins through the mock purchase callables.
  batch.delete(db.collection('testers').doc(uid));
  batch.set(
    db.collection('wallets').doc(uid),
    { coins: DEMO_COINS, unreelPlusUntil: null, updatedAt: FieldValue.serverTimestamp() },
    { merge: true },
  );
  batch.set(db.collection('wallets').doc(uid).collection('ledger').doc(`demo_reset_${Date.now()}`), {
    delta: DEMO_COINS - before,
    reason: 'demo_reset',
    refId: 'demo-account',
    createdAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();
  console.log(`Demo account ready: ${DEMO_EMAIL} (uid ${uid}), coins reset ${before} -> ${DEMO_COINS}, not a tester.`);
}

main().then(
  () => process.exit(0),
  (e) => {
    console.error(e instanceof Error ? e.message : e);
    process.exit(1);
  },
);
