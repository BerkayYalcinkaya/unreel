import { HttpsError, onCall } from 'firebase-functions/https';
import { logger } from 'firebase-functions';
import { db, saveWithToken } from '../admin';
import { FAL_API_KEY, FAL_WEBHOOK_SECRET, LIMITS, REGION } from '../config';
import { createGeneratingPost, failPost, postsCol, submitPostJob } from '../posts';
import { parseReelModel, parseReelSeconds, REEL_MODELS, reelCoins, routeReelModel, SPELL, spellInput, styleModifier } from '../pricing';
import { recommendReelModel as suggestReelModel, rulePick, takeRecommendSlot } from '../recommend';
import { dataOf, docId, errorMessage, hashtagsOf, requireUid, text } from '../util';

const callableOpts = {
  region: REGION,
  secrets: [FAL_API_KEY, FAL_WEBHOOK_SECRET],
  memory: '256MiB' as const,
  timeoutSeconds: 60,
};

/**
 * recommendReelModel { prompt, style? } → { model, coins, reason, source }.
 * The "Auto" suggestion: a fal LLM picks a reel model for the prompt (keyword
 * rules if it fails). Free for the user; costs about $0.001 per call.
 */
export const recommendReelModel = onCall(
  { region: REGION, secrets: [FAL_API_KEY], memory: '256MiB' as const, timeoutSeconds: 20 },
  async (request) => {
    const uid = requireUid(request);
    const data = dataOf(request);
    const userPrompt = text(data.prompt, 'prompt', 1, LIMITS.reelPromptMax);
    const modifier = styleModifier(data.style);
    const prompt = modifier ? `${userPrompt}, ${modifier}` : userPrompt;
    // Capped per user (30/hour); over the cap the free keyword rules answer.
    const rec = (await takeRecommendSlot(uid)) ? await suggestReelModel(prompt) : rulePick(prompt);
    return { model: rec.model, coins: REEL_MODELS[rec.model].coins, reason: rec.reason, source: rec.source };
  },
);

/**
 * generateReel { prompt, style?, model?, seconds? } → { postId }. Text to video.
 * model: auto (→ H3 Max) or any id in REEL_MODELS (see pricing.ts).
 * seconds: one of the model's `durations` (default: its default length);
 * the charge is the fal rate × seconds in coins.
 * Post modelId = the fal endpoint used.
 */
export const generateReel = onCall(callableOpts, async (request) => {
  const uid = requireUid(request);
  const data = dataOf(request);
  const choice = parseReelModel(data.model);
  if (!choice) throw new HttpsError('invalid-argument', 'Unknown model.');
  const userPrompt = text(data.prompt, 'prompt', 1, LIMITS.reelPromptMax);
  const modifier = styleModifier(data.style);
  const prompt = modifier ? `${userPrompt}, ${modifier}` : userPrompt;
  const model = REEL_MODELS[routeReelModel(choice, prompt)];
  const seconds = parseReelSeconds(model, data.seconds);
  if (seconds === null) {
    throw new HttpsError('invalid-argument', `seconds must be one of ${model.durations.join(', ')} for this model.`);
  }
  const coins = reelCoins(model, seconds);

  const postRef = postsCol().doc();
  await createGeneratingPost(
    uid,
    postRef,
    {
      kind: 'reel',
      prompt,
      modelId: model.endpoint,
      hashtags: hashtagsOf(userPrompt),
      style: modifier ? String(data.style).trim() : null,
    },
    coins,
    'reel',
  );
  await submitPostJob(postRef, model.endpoint, model.input(prompt, seconds));
  return { postId: postRef.id };
});

type Image = { bytes: Buffer; contentType: string; ext: string };

/** JPEG data URI or raw base64 (JPEG/PNG/WebP by magic bytes), ≤ 8 MB. */
export function decodeImage(value: unknown): Image {
  if (typeof value !== 'string' || !value) throw new HttpsError('invalid-argument', 'imageBase64 is required.');
  const maxChars = Math.ceil((LIMITS.spellImageMaxBytes * 4) / 3) + 256;
  if (value.length > maxChars) throw new HttpsError('invalid-argument', 'Photo is too large (max 8 MB).');
  const m = /^data:([\w/+.-]+);base64,/i.exec(value);
  const b64 = (m ? value.slice(m[0].length) : value).replace(/\s/g, '');
  if (!/^[A-Za-z0-9+/_-]+={0,2}$/.test(b64)) throw new HttpsError('invalid-argument', 'imageBase64 is not base64.');
  const bytes = Buffer.from(b64, 'base64');
  if (!bytes.length) throw new HttpsError('invalid-argument', 'Photo is empty.');
  if (bytes.length > LIMITS.spellImageMaxBytes) throw new HttpsError('invalid-argument', 'Photo is too large (max 8 MB).');

  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return { bytes, contentType: 'image/jpeg', ext: 'jpg' };
  if (bytes.subarray(0, 4).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47]))) return { bytes, contentType: 'image/png', ext: 'png' };
  if (bytes.subarray(0, 4).toString('latin1') === 'RIFF' && bytes.subarray(8, 12).toString('latin1') === 'WEBP') {
    return { bytes, contentType: 'image/webp', ext: 'webp' };
  }
  throw new HttpsError('invalid-argument', 'Photo must be a JPEG, PNG or WebP.');
}

/** castSpell { categoryId, cardId, imageBase64 } → { postId }. Image to video, 96 coins. */
export const castSpell = onCall({ ...callableOpts, memory: '512MiB' as const, timeoutSeconds: 120 }, async (request) => {
  const uid = requireUid(request);
  const data = dataOf(request);
  const categoryId = docId(data.categoryId, 'categoryId');
  const cardId = docId(data.cardId, 'cardId');
  const image = decodeImage(data.imageBase64);

  const categoryRef = db().collection('spellCategories').doc(categoryId);
  const [category, card] = await db().getAll(categoryRef, categoryRef.collection('cards').doc(cardId));
  if (!category.exists || category.get('isActive') === false || !card.exists || card.get('isActive') === false) {
    throw new HttpsError('failed-precondition', 'This spell is no longer available.');
  }
  const prompt = String(card.get('prompt') ?? '').trim();
  if (!prompt) throw new HttpsError('failed-precondition', 'This spell is no longer available.');

  const postRef = postsCol().doc();
  await createGeneratingPost(
    uid,
    postRef,
    { kind: 'spell', prompt, modelId: SPELL.endpoint, hashtags: [], spellId: cardId, categoryId },
    SPELL.coins,
    'spell',
  );

  let imageUrl: string;
  try {
    imageUrl = await saveWithToken(`uploads/${uid}/${postRef.id}.${image.ext}`, image.bytes, image.contentType, {
      uid,
      postId: postRef.id,
    });
    await postRef.update({ sourceImageUrl: imageUrl, thumbnailUrl: imageUrl });
  } catch (err) {
    logger.error('spell photo upload failed', { postId: postRef.id, error: errorMessage(err) });
    await failPost(postRef.id, 'Photo upload failed.');
    throw new HttpsError('internal', 'Could not upload the photo. Your coins were refunded.');
  }

  const cardVideo = card.get('videoUrl');
  await submitPostJob(postRef, SPELL.endpoint, spellInput(prompt, imageUrl), typeof cardVideo === 'string' ? cardVideo : null);
  return { postId: postRef.id };
});
