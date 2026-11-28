/**
 * Unreel Cloud Functions (project orvion-unreel, region us-central1).
 * Binding spec: docs/backend-contract.md
 */
import { setGlobalOptions } from 'firebase-functions';
import { REGION } from './config';
import './admin';

setGlobalOptions({ region: REGION, maxInstances: 20 });

// Callables
export { generateReel, castSpell, recommendReelModel } from './callables/generation';
export { startLive, sendLivePrompt, endLive } from './callables/live';
export { deleteMyAccount } from './callables/account';
export { mockPurchaseCoins, mockPurchaseUnreelPlus, mockCancelUnreelPlus } from './callables/purchases';

// fal webhook, live clip queue, safety net
export { falWebhook } from './webhook';
export { liveSlotTask } from './live/tasks';
export { checkStuckGenerations } from './scheduler';

// Firestore triggers
export {
  onFollowCreated,
  onFollowDeleted,
  onLikeCreated,
  onLikeDeleted,
  onCommentCreated,
  onCommentDeleted,
} from './triggers/social';
export { onLiveViewerJoined, onLiveViewerLeft, onPostDeleted } from './triggers/content';
