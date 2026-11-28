import { onTaskDispatched } from 'firebase-functions/tasks';
import { logger } from 'firebase-functions';
import { FAL_API_KEY, FAL_WEBHOOK_SECRET, REGION } from '../config';
import { finalizeLive, generateSlot, type LiveTask } from './pipeline';

/**
 * Cloud Tasks queue for Endless Live. Payloads:
 *   { liveId, slot }          generate that slot just in time
 *   { liveId, action: 'end' } end the live once endsAt has passed
 * Short retries: a slot is only useful for a few seconds.
 */
export const liveSlotTask = onTaskDispatched<LiveTask>(
  {
    region: REGION,
    secrets: [FAL_API_KEY, FAL_WEBHOOK_SECRET],
    memory: '256MiB',
    timeoutSeconds: 60,
    retryConfig: { maxAttempts: 3, minBackoffSeconds: 1, maxBackoffSeconds: 5 },
    rateLimits: { maxConcurrentDispatches: 100, maxDispatchesPerSecond: 50 },
  },
  async (req) => {
    const task = req.data;
    if (!task || typeof task.liveId !== 'string' || !task.liveId) {
      logger.warn('liveSlotTask: bad payload', { task });
      return;
    }
    if ('action' in task) {
      if (task.action === 'end') {
        const r = await finalizeLive(task.liveId, 'natural');
        logger.info('liveSlotTask end', { liveId: task.liveId, ...r });
      }
      return;
    }
    if (!Number.isInteger(task.slot) || task.slot < 0) return;
    const r = await generateSlot(task.liveId, task.slot);
    logger.info('liveSlotTask slot', { liveId: task.liveId, slot: task.slot, result: r });
  },
);
