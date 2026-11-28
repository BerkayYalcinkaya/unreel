/** Pure unit tests (no emulator, no network): prices, prompts, fal parsing. */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  coinsFor,
  LIVE_MODELS,
  parseReelModel,
  REEL,
  REEL_MODELS,
  reelInput,
  routeReelModel,
  SPELL,
  spellInput,
  styleModifier,
} from '../src/pricing';
import { contentWords, demoTargetSlot, matchDemoScene, slotAt, type DemoScene } from '../src/live/demo';
import { SCENE_TAGS, SCENES } from '../scripts/seed-data';
import { CONTINUE_SUFFIX, capScenePrompt, falPromptFor, shownPromptFor, slotId } from '../src/live/prompts';
import { outcomeFromOutput, parseWebhookBody } from '../src/fal';
import { parseRecommendation, rulePick, systemPrompt, takeFromWindow } from '../src/recommend';
import { parseReelSeconds, reelCoins, SPELL_COINS_WITH_EDIT, SPELL_EDIT_ENDPOINT, spellEditInput } from '../src/pricing';
import { decodeImage } from '../src/callables/generation';

describe('prices (contract table)', () => {
  it('reel costs 96 coins, spell 101', () => {
    assert.equal(REEL.coins, 96);
    assert.equal(SPELL.coins, 101);
    assert.equal(SPELL.endpoint, 'xai/grok-imagine-video/image-to-video');
  });
  it('live clips: H3 Max 60, FLUX 3 Max 203', () => {
    assert.equal(LIVE_MODELS['h3-max'].coins, 60);
    assert.equal(LIVE_MODELS['flux-3-max'].coins, 203);
    assert.equal(LIVE_MODELS['h3-max'].leadSeconds, 10);
    assert.equal(LIVE_MODELS['flux-3-max'].leadSeconds, 20);
  });
  it('formula rounds up', () => {
    assert.equal(coinsFor(0.08, 5), 96);
    assert.equal(coinsFor(0.08, 5, 0.2), 115);
  });
  it('fal inputs match the contract', () => {
    assert.deepEqual(reelInput('p'), { prompt: 'p', duration: 5, resolution: '768P', aspect_ratio: '9:16', prompt_expansion_mode: 'balanced' });
    assert.deepEqual(spellInput('p', 'u'), { prompt: 'p', image_url: 'u', duration: 6, resolution: '720p', aspect_ratio: 'auto' });
    assert.deepEqual(LIVE_MODELS['h3-max'].input('p'), {
      prompt: 'p', duration: 5, resolution: '480P', aspect_ratio: '9:16', prompt_expansion_mode: 'balanced',
    });
    assert.deepEqual(LIVE_MODELS['flux-3-max'].input('p'), {
      prompt: 'p', duration: '5', resolution: '720p', aspect_ratio: '9:16', generate_audio: true, reasoning_level: 'low',
    });
  });
  it('styles map like the app', () => {
    assert.equal(styleModifier('Anime'), 'anime style, Japanese animation, vibrant colors');
    assert.equal(styleModifier('No Style'), null);
    assert.equal(styleModifier(undefined), null);
  });
});

describe('reel models', () => {
  it('auto and h3-max cost 96, flux-3-max 203', () => {
    assert.equal(REEL_MODELS['h3-max'].coins, 96);
    assert.equal(REEL_MODELS['flux-3-max'].coins, 203);
    assert.equal(REEL_MODELS[routeReelModel('auto', 'anything')].coins, 96);
  });
  it('full price list (margin 0, fal rates 2026-11-28)', () => {
    const coins = Object.fromEntries(Object.entries(REEL_MODELS).map(([k, m]) => [k, m.coins]));
    assert.deepEqual(coins, {
      'grok-lite': 36,
      'h3-max-turbo': 48,
      'pixverse-v6': 72,
      'h3-max': 96,
      'gemini-omni-flash': 98,
      'wan-3': 120,
      'kling-3-standard': 151,
      'grok-1.5': 168,
      'kling-3-pro': 201,
      'flux-3-max': 203,
      'veo-3.1-fast': 215,
      'veo-3.1': 573,
    });
  });
  it('every model asks for a vertical clip; Veo uses its 6s option', () => {
    for (const m of Object.values(REEL_MODELS)) {
      assert.equal(m.input('x').aspect_ratio, '9:16', m.id);
      assert.ok(!m.endpoint.includes('seedance'), m.id);
    }
    assert.equal(REEL_MODELS['veo-3.1'].input('x').duration, '6s');
    assert.equal(REEL_MODELS['veo-3.1'].seconds, 6);
  });
  it('model parsing: default auto, unknown rejected', () => {
    assert.equal(parseReelModel(undefined), 'auto');
    assert.equal(parseReelModel(null), 'auto');
    assert.equal(parseReelModel('auto'), 'auto');
    assert.equal(parseReelModel('flux-3-max'), 'flux-3-max');
    assert.equal(parseReelModel('h3-max'), 'h3-max');
    assert.equal(parseReelModel('veo-3.1'), 'veo-3.1');
    assert.equal(parseReelModel('sora'), null);
    assert.equal(parseReelModel('toString'), null);
    assert.equal(parseReelModel(5), null);
  });
  it('auto routes to H3 Max for now; explicit choices pass through', () => {
    assert.equal(routeReelModel('auto', 'A dog sings a song'), 'h3-max');
    assert.equal(routeReelModel('flux-3-max', 'x'), 'flux-3-max');
    assert.equal(routeReelModel('h3-max', 'x'), 'h3-max');
  });
  it('endpoints and FLUX reel input match the contract', () => {
    assert.equal(REEL_MODELS['h3-max'].endpoint, 'minimax/h3-max/text-to-video');
    assert.equal(REEL_MODELS['flux-3-max'].endpoint, 'blackforestlabs/flux-3-max/text-to-video');
    assert.equal(REEL_MODELS['flux-3-max'].expandsPrompt, false);
    assert.deepEqual(REEL_MODELS['flux-3-max'].input('p'), {
      prompt: 'p', duration: '5', resolution: '720p', aspect_ratio: '9:16', generate_audio: true, reasoning_level: 'high',
    });
    assert.deepEqual(REEL_MODELS['h3-max'].input('p'), reelInput('p'));
  });
});

describe('demo live matching', () => {
  const scenes: DemoScene[] = Object.keys(SCENES).map((name) => ({
    videoUrl: `https://v/${name}.mp4`,
    prompt: SCENES[name],
    tags: SCENE_TAGS[name],
  }));
  const url = (name: string) => `https://v/${name}.mp4`;
  const pick = (req: string, exclude: string[] = []) =>
    matchDemoScene(req, scenes, new Set(exclude.map(url)), () => 0)?.videoUrl;

  it('every seed scene has tags', () => {
    assert.equal(Object.keys(SCENE_TAGS).length, Object.keys(SCENES).length);
  });
  it('keywords pick the matching scene', () => {
    assert.equal(pick('add a dancing dog 🐶'), url('dance_dog'));
    assert.equal(pick('add a tornado!'), url('doorbell_tornado'));
    assert.equal(pick('make it a perfume ad'), url('perfume_gold'));
    assert.equal(pick('hockey game!'), url('hockey'));
    assert.ok([url('cartoon_redhead'), url('ski'), url('snowboard')].includes(pick('make it snow ❄️')!));
  });
  it('never picks an excluded (playing) scene', () => {
    assert.notEqual(pick('add a dancing dog', ['dance_dog']), url('dance_dog'));
    assert.notEqual(pick('add a tornado', ['doorbell_tornado']), url('doorbell_tornado'));
  });
  it('no match → random scene, never the playing one', () => {
    for (let i = 0; i < 50; i++) {
      const r = matchDemoScene('qwzx blorp', scenes, new Set([url('superhero_woman')]), () => i / 50);
      assert.ok(r && r.videoUrl !== url('superhero_woman'));
    }
  });
  it('stop words are ignored', () => {
    assert.deepEqual(contentWords('Make it a SUPERHERO mode, please!'), ['superhero']);
  });
  it('slot math', () => {
    assert.equal(slotAt(1_000_000, 1_000_000 + 12_400), 2);
    assert.equal(slotAt(1_000_000, 999_000), 0);
    assert.equal(demoTargetSlot(500, -1, 24), 501);
    assert.equal(demoTargetSlot(500, 505, 24), 506);
    assert.equal(demoTargetSlot(3, -1, 24), 24); // never overwrite the loop clips
  });
});

describe('live prompts', () => {
  it('slot ids are zero-padded to 5 digits', () => {
    assert.equal(slotId(7), '00007');
    assert.equal(slotId(12345), '12345');
  });
  it('fal prompt per the contract', () => {
    assert.equal(falPromptFor('A beach.', 'make it snow'), 'A beach. Next: make it snow');
    assert.equal(falPromptFor('A beach.', null), `A beach. ${CONTINUE_SUFFIX}`);
    assert.equal(falPromptFor('A beach.', null, true), 'A beach.');
  });
  it('continuations do not stack the continuation sentence', () => {
    assert.equal(shownPromptFor('A beach.', null), 'A beach.');
  });
  it('scene prompt stays bounded and keeps the opening scene', () => {
    let scene = 'Opening scene on a beach at sunset.';
    for (let i = 0; i < 200; i++) scene = shownPromptFor(scene, `request number ${i} ${'x'.repeat(40)}`);
    assert.ok(scene.length <= 1500);
    assert.ok(scene.startsWith('Opening scene on a beach at sunset.'));
    assert.ok(scene.includes('request number 199'));
    assert.equal(capScenePrompt('y'.repeat(3000)).length, 1500);
  });
});

describe('fal webhook parsing', () => {
  it('OK with video and expanded prompt', () => {
    assert.deepEqual(
      parseWebhookBody({ request_id: 'r', status: 'OK', payload: { video: { url: 'https://v' }, expanded_prompt: ' long ' } }),
      { ok: true, videoUrl: 'https://v', expandedPrompt: 'long' },
    );
  });
  it('OK without expanded prompt (FLUX)', () => {
    assert.deepEqual(outcomeFromOutput({ video: { url: 'https://v' }, seed: 1 }), { ok: true, videoUrl: 'https://v', expandedPrompt: null });
    assert.deepEqual(outcomeFromOutput({ video: { url: 'https://v' }, actual_prompt: ' wan ' }), { ok: true, videoUrl: 'https://v', expandedPrompt: 'wan' });
  });
  it('ERROR, payload_error and validation detail', () => {
    assert.deepEqual(parseWebhookBody({ status: 'ERROR', error: 'boom' }), { ok: false, error: 'boom' });
    assert.deepEqual(parseWebhookBody({ status: 'OK', payload: null, payload_error: 'too big' }), { ok: false, error: 'too big' });
    const r = parseWebhookBody({ status: 'ERROR', payload: { detail: [{ msg: 'prompt flagged' }] } });
    assert.deepEqual(r, { ok: false, error: 'prompt flagged' });
    assert.equal(parseWebhookBody({ status: 'OK', payload: {} }).ok, false);
  });
});

describe('castSpell image decoding', () => {
  const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
  it('accepts a JPEG data URI and raw base64', () => {
    assert.equal(decodeImage(`data:image/jpeg;base64,${jpeg.toString('base64')}`).contentType, 'image/jpeg');
    assert.equal(decodeImage(jpeg.toString('base64')).ext, 'jpg');
  });
  it('rejects junk and oversized input', () => {
    assert.throws(() => decodeImage('not base64 !!'));
    assert.throws(() => decodeImage(Buffer.from('GIF89a....').toString('base64')));
    assert.throws(() => decodeImage('A'.repeat(12 * 1024 * 1024)));
  });
});

describe('auto suggestion', () => {
  it('parses the LLM JSON, even wrapped in text or code fences', () => {
    assert.deepEqual(parseRecommendation('{"model":"kling-3-pro","reason":"Real faces and dialogue."}'), {
      model: 'kling-3-pro',
      reason: 'Real faces and dialogue.',
      source: 'llm',
    });
    assert.equal(parseRecommendation('Sure!\n```json\n{"model": "wan-3", "reason": "Busy scene."}\n```')?.model, 'wan-3');
  });
  it('rejects unknown models, broken JSON and non-strings', () => {
    assert.equal(parseRecommendation('{"model":"seedance-2","reason":"x"}'), null);
    assert.equal(parseRecommendation('{"model":"toString"}'), null);
    assert.equal(parseRecommendation('no json here'), null);
    assert.equal(parseRecommendation(undefined), null);
  });
  it('fills or trims the reason', () => {
    assert.equal(parseRecommendation('{"model":"h3-max"}')?.reason, 'The best fit for this idea.');
    const long = parseRecommendation(`{"model":"h3-max","reason":"${'a'.repeat(300)}"}`);
    assert.ok(long && long.reason.length <= 120);
  });
  it('rules: sound -> audio model, stylized -> PixVerse, else H3 Max', () => {
    assert.equal(rulePick('A grandma sings happy birthday to her cat').model, 'gemini-omni-flash');
    assert.equal(rulePick('Anime girl running through a neon city').model, 'pixverse-v6');
    assert.equal(rulePick('A paper boat drifts down a rainy street').model, 'h3-max');
  });
  it('the system prompt lists every model with its price and never Seedance', () => {
    const sp = systemPrompt();
    for (const [id, m] of Object.entries(REEL_MODELS)) assert.ok(sp.includes(`${id} (${m.coins} coins)`), id);
    assert.ok(!/seedance/i.test(sp));
  });
});

describe('reel durations', () => {
  it('default length and price are unchanged', () => {
    for (const m of Object.values(REEL_MODELS)) {
      assert.equal(parseReelSeconds(m, undefined), m.seconds, m.id);
      assert.equal(reelCoins(m, m.seconds), m.coins, m.id);
    }
  });
  it('10 s costs the rate x 10; Veo offers 4/6/8 s', () => {
    assert.equal(reelCoins(REEL_MODELS['h3-max'], 10), 191);
    assert.equal(reelCoins(REEL_MODELS['kling-3-pro'], 10), 401);
    assert.deepEqual([...REEL_MODELS['veo-3.1'].durations], [4, 6, 8]);
    assert.equal(REEL_MODELS['veo-3.1'].input('x', 8).duration, '8s');
    assert.equal(REEL_MODELS['h3-max'].input('x', 10).duration, 10);
    assert.equal(REEL_MODELS['kling-3-standard'].input('x', 10).duration, '10');
  });
  it('rejects lengths a model does not offer', () => {
    assert.equal(parseReelSeconds(REEL_MODELS['h3-max'], 7), null);
    assert.equal(parseReelSeconds(REEL_MODELS['veo-3.1'], 5), null);
    assert.equal(parseReelSeconds(REEL_MODELS['h3-max'], '10'), 10);
  });
});

describe('auto suggestion rate limit', () => {
  const H = 60 * 60 * 1000;
  it('allows up to the limit in one hour, then blocks', () => {
    let state = undefined as { windowStart: number; count: number } | undefined;
    const t0 = 1_000_000;
    for (let i = 0; i < 30; i++) {
      const r = takeFromWindow(state, t0 + i, 30);
      assert.equal(r.allowed, true, `call ${i + 1}`);
      state = r.next;
    }
    assert.equal(takeFromWindow(state, t0 + 100, 30).allowed, false);
  });
  it('resets after the hour', () => {
    const r = takeFromWindow({ windowStart: 0, count: 30 }, H, 30);
    assert.deepEqual(r, { allowed: true, next: { windowStart: H, count: 1 } });
  });
  it('treats missing or broken state as a fresh window', () => {
    assert.equal(takeFromWindow(undefined, 5).allowed, true);
    assert.equal(takeFromWindow({ windowStart: undefined, count: undefined }, 5).allowed, true);
  });
});

describe('spells (Genso two-step flow)', () => {
  it('prices: 120 with the image step, 101 without', () => {
    assert.equal(SPELL_COINS_WITH_EDIT, 120);
    assert.equal(SPELL.coins, 101);
  });
  it('step 1 is nano-banana-2/edit with [card image, user photo]', () => {
    assert.equal(SPELL_EDIT_ENDPOINT, 'fal-ai/nano-banana-2/edit');
    assert.deepEqual(spellEditInput('swap', 'ref', 'me'), {
      prompt: 'swap',
      image_urls: ['ref', 'me'],
      aspect_ratio: 'auto',
      resolution: '1K',
      num_images: 1,
      limit_generations: true,
      enable_web_search: false,
    });
  });
});
