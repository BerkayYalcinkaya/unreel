import { parseWebhookBody, type FalTarget, type FalWebhookBody } from './fal';
import { completeLiveClip } from './live/pipeline';
import { completePost } from './posts';

/**
 * The one completion path for a fal result. Used by the falWebhook HTTPS
 * function and by the emulator-only fake fal mode.
 */
export async function processFalCallback(
  target: FalTarget,
  body: FalWebhookBody,
): Promise<{ status: number; message: string }> {
  const outcome = parseWebhookBody(body);
  const requestId = typeof body.request_id === 'string' ? body.request_id : undefined;
  if (target.kind === 'post') return completePost(target.id, outcome, requestId);
  return completeLiveClip(target.id, target.slot, outcome, requestId);
}
