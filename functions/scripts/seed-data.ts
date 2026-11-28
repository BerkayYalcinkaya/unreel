/**
 * Demo content, translated from lib/core/mock/mock_seed.dart.
 * Scene prompts come from lib/features/live/data/mock_live_library.dart,
 * which describes what each bundled video actually shows.
 */

/** Scene description of every bundled video (assets/mock/videos/<name>.mp4). */
export const SCENES: Record<string, string> = {
  superhero_woman:
    'A woman soars through a violent lightning storm, braids whipping in the wind, dark clouds rolling past, cinematic superhero shot',
  superhero_man:
    'A superhero in a dark armored suit dives head-first between glass skyscrapers, morning sun flaring behind him, camera racing alongside',
  city_flight:
    'A woman in a black leather jacket flies low over a neon-lit city at night, traffic and billboards streaking beneath her',
  cloud_flight:
    'A woman in a flowing white dress glides above an endless sea of golden clouds at sunset, slow dreamy camera drift',
  mountain_flight:
    'A man in a suit skydives over jagged snowy mountain peaks, streaks of light behind him, wide aerial shot',
  doorbell_tornado:
    'Doorbell-camera footage: a man on a porch stares as a huge tornado tears across the field behind him, debris flying',
  birthday_stage:
    'A man in a suit walks onto a stage under a glowing HAPPY BIRTHDAY sign, spotlights, smoke and confetti, crowd cheering',
  birthday_cake:
    'A woman in a silver dress poses in front of a giant pink birthday cake, sparklers fountaining on both sides',
  birthday_glam:
    'A woman in a sequin dress walks through a birthday party under a ceiling of balloons, guests cheering around her',
  birthday_gold:
    'A little girl in a pink tutu twirls in a golden ballroom under gold HAPPY BIRTHDAY balloons, family clapping',
  birthday_man:
    'A man in a black suit celebrates on a rooftop at night under a HAPPY BIRTHDAY light sign, city skyline behind',
  cartoon_redhead:
    'Anime style: a red-haired girl in a knitted scarf smiles in a snowy pine forest, soft snow falling',
  cartoon_guy:
    'Bold 2D cartoon: a guy with a big afro, neon green hoodie and purple pants points up with a huge grin',
  cartoon_3d:
    'Pixar-style 3D animation: a girl with golden curls and a yellow sweater smiles warmly at the camera',
  cartoon_glasses:
    'Paper-craft stop motion: a man with glasses stands on rolling green hills under fluffy cotton clouds',
  dance_dog:
    'A golden retriever puppy in a blue hoodie stands on its hind legs and dances in a bright living room',
  dance_cat:
    'A tabby kitten stands up on its back paws and dances in a cozy living room, plant in the background',
  dance_baby:
    'A baby girl in a pink romper and a bow bounces and dances on a colorful play mat, laughing',
  baby_steps:
    'A toddler in a white tee takes his first wobbly steps across a warm living room toward the camera',
  dance_woman: 'A woman in blue satin pajamas dances barefoot in a warm lamp-lit living room',
  dance_man: 'A man in a grey tee grooves in a sunlit living room, slow push-in shot',
  hockey:
    'A hockey player in a red jersey races toward the camera across the ice of a packed arena, stick low',
  mma_cage: 'An MMA fighter throws a punch straight at the camera inside a cage, arena lights blazing',
  skate_arena: 'A figure skater in a pink dress glides through an arabesque in a bright arena',
  skate_solo: 'A figure skater in a white dress spins gracefully on empty ice under soft arena lights',
  ski: 'A skier in a red jacket poses on a sunny slope, fresh snow and blue sky behind',
  snowboard: 'A snowboarder in an orange jacket grins at the camera at a ski resort, snowy peaks behind',
  lion_mode: 'Extreme close-up of a lion staring into the camera, golden mane glowing in warm light',
  tiger_mode: 'Extreme close-up of a tiger opening its eyes, orange and black stripes in sharp detail, then it morphs into a man\'s face',
  perfume_gold:
    'Macro product shot: amber perfume swirling inside a glass bottle, golden light catching the edges',
  perfume_box: 'A perfume bottle rises slowly out of a golden box, warm studio light, luxury commercial',
  perfume_dark:
    'A hand presents a perfume bottle against a dark background, single spotlight, moody commercial',
  polaroid_couple:
    'A polaroid of a smiling family hangs from a string of fairy lights and slowly comes to life',
  polaroid_bedside: 'A polaroid of a couple on a nightstand beside a glowing lamp gently comes to life',
  polaroid_woman:
    'A polaroid portrait of a smiling blonde woman on a wooden table blinks and smiles back',
  polaroid_man: 'A polaroid of a young man propped on a desk next to a wallet slowly comes alive',
  vintage_family: 'A sepia 1950s family portrait slowly comes to life, the children shifting and smiling',
  museum_portrait:
    'A framed oil portrait of a woman hangs in a quiet gallery, her eyes slowly turning to the viewer',
  jacket_man: 'A man in an olive field jacket walks slowly down a bright modern hallway toward the camera',
};

export const AVATARS = ['a1', 'a2', 'a3', 'a4', 'a5', 'a6', 'a7', 'a8', 'a9', 'a10'];

/** [uid, username, displayName, avatar, bio] */
export const USERS: [string, string, string, string, string][] = [
  ['seed_u1', 'milo.frames', 'Milo Hart', 'a1', 'Turning party pics into movie scenes 🎬'],
  ['seed_u2', 'ava.motion', 'Ava Lin', 'a2', 'Dance loops & cozy edits'],
  ['seed_u3', 'kai.creates', 'Kai Mercer', 'a3', 'Superhero era. Every day.'],
  ['seed_u4', 'luna.loops', 'Luna Rae', 'a4', 'Birthdays, glitter, confetti ✨'],
  ['seed_u5', 'toon.zoe', 'Zoe Park', 'a5', 'Everyone is a cartoon if you try'],
  ['seed_u6', 'afro.ace', 'Ace Bello', 'a6', 'Cartoon me, cartoon you'],
  ['seed_u7', 'grace.polaroid', 'Grace Moore', 'a7', 'Old photos, new life 📸'],
  ['seed_u8', 'iron.fist', 'Niko Vale', 'a8', 'Fight night edits'],
  ['seed_u9', 'snow.rider', 'Sam Frost', 'a9', 'Powder days all year'],
  ['seed_u10', 'dex.daily', 'Dex Cole', 'a10', 'One AI video a day'],
];

/** [video, uid, description] — post prompt = SCENES[video]. */
export const POSTS: [string, string, string][] = [
  ['superhero_woman', 'seed_u3', 'Storm mode activated ⚡️ #superpowers #flight'],
  ['dance_dog', 'seed_u2', 'He has better moves than me 🐶 #dance #pets'],
  ['birthday_glam', 'seed_u4', 'Birthday entrance, but make it a movie 🎉 #birthday'],
  ['polaroid_couple', 'seed_u7', 'Our first photo, finally moving ❤️ #memories'],
  ['mma_cage', 'seed_u8', 'Main event energy 🥊 #sports #mma'],
  ['cartoon_3d', 'seed_u5', 'Me as a 3D animated character 😍 #cartoon'],
  ['doorbell_tornado', 'seed_u10', 'Doorbell cam caught THIS 🌪️ #viral'],
  ['snowboard', 'seed_u9', 'Fresh lines this morning 🏂 #snow #sports'],
  ['city_flight', 'seed_u3', 'Night flight over the city 🌃 #superpowers'],
  ['dance_baby', 'seed_u2', 'Tiny dancer 💃 #dance #baby'],
  ['vintage_family', 'seed_u7', "Grandpa's family photo from 1958 #memories #vintage"],
  ['tiger_mode', 'seed_u10', 'Tiger mode 🐯 #animals'],
  ['birthday_stage', 'seed_u1', 'Walking into my 30th like 🎤 #birthday'],
  ['cartoon_guy', 'seed_u6', 'Cartoon me pointing at my next idea ☝️ #cartoon'],
  ['skate_arena', 'seed_u9', 'Olympic dreams on ice ⛸️ #sports'],
  ['mountain_flight', 'seed_u3', 'Above the Alps 🏔️ #flight'],
  ['perfume_gold', 'seed_u10', 'Product shot in 10 seconds ✨ #product'],
  ['dance_woman', 'seed_u2', 'Sunday mood #dance'],
  ['polaroid_woman', 'seed_u7', "Mom's polaroid smiled back 🥹 #memories"],
  ['birthday_cake', 'seed_u4', 'Cake + sparklers = perfect 🎂 #birthday'],
  ['hockey', 'seed_u8', 'Breakaway 🏒 #sports'],
  ['cloud_flight', 'seed_u1', 'Flying above the clouds ☁️ #superpowers'],
  ['cartoon_redhead', 'seed_u5', 'Winter cartoon vibes ❄️ #cartoon'],
  ['lion_mode', 'seed_u6', 'King energy 🦁 #animals'],
];

export const COMMENT_TEXTS = [
  'This is insane 🔥',
  'How did you make this??',
  'Okay this is my new favorite',
  'The lighting is perfect',
  'Need a tutorial pls',
  'Hahaha love it',
  'Wow 😍',
  'Saving this one',
  'Looks so real',
  'Do mine next!',
];

/** [categoryId, title] in display order. */
export const CATEGORIES: [string, string][] = [
  ['trending', 'Trending'],
  ['superpowers', 'Superpowers'],
  ['birthday', 'Birthday'],
  ['dance', 'Dance'],
  ['memories', 'Memories'],
  ['cartoon', 'Cartoon Me'],
  ['sports', 'Sports'],
  ['product', 'Product Shots'],
];

/** Cards per category: [video, title]. Card id = `${categoryId}_${index}`, prompt = SCENES[video]. */
export const CARDS: Record<string, [string, string][]> = {
  trending: [
    ['doorbell_tornado', 'Doorbell Cam'],
    ['baby_steps', 'First Steps'],
    ['tiger_mode', 'Tiger Mode'],
    ['jacket_man', 'Hallway Walk'],
  ],
  superpowers: [
    ['superhero_woman', 'Storm Flight'],
    ['superhero_man', 'City Hero'],
    ['cloud_flight', 'Above the Clouds'],
    ['city_flight', 'Neon Flight'],
    ['mountain_flight', 'Wingsuit'],
  ],
  birthday: [
    ['birthday_glam', 'Glam Entrance'],
    ['birthday_gold', 'Golden Party'],
    ['birthday_man', 'Rooftop Birthday'],
    ['birthday_stage', 'Stage Walk'],
    ['birthday_cake', 'Sparkler Cake'],
  ],
  dance: [
    ['dance_man', 'Living Room Dance'],
    ['dance_baby', 'Tiny Dancer'],
    ['dance_woman', 'Sunday Groove'],
    ['dance_dog', 'Dancing Dog'],
    ['dance_cat', 'Dancing Cat'],
  ],
  memories: [
    ['polaroid_couple', 'Polaroid Couple'],
    ['polaroid_bedside', 'Bedside Memory'],
    ['polaroid_man', 'Desk Polaroid'],
    ['polaroid_woman', 'Portrait Polaroid'],
    ['vintage_family', 'Vintage Family'],
    ['museum_portrait', 'Museum Portrait'],
  ],
  cartoon: [
    ['cartoon_redhead', 'Winter Toon'],
    ['cartoon_guy', 'Comic Me'],
    ['cartoon_glasses', 'Storybook'],
    ['cartoon_3d', '3D Animated'],
  ],
  sports: [
    ['skate_solo', 'Figure Skater'],
    ['skate_arena', 'Arena Spin'],
    ['mma_cage', 'Fight Night'],
    ['hockey', 'Breakaway'],
    ['ski', 'Ski Day'],
    ['snowboard', 'Snowboarder'],
  ],
  product: [
    ['perfume_gold', 'Golden Bottle'],
    ['perfume_box', 'Unboxing'],
    ['perfume_dark', 'Studio Shot'],
  ],
};

/** Keywords per scene (from the app's former mock_live_library.dart), used to answer demo-live prompts. */
export const SCENE_TAGS: Record<string, string[]> = {
  superhero_woman: ['storm', 'lightning', 'thunder', 'rain', 'fly', 'flying', 'hero', 'superhero', 'clouds', 'power', 'electric'],
  superhero_man: ['hero', 'superhero', 'skyscraper', 'skyscrapers', 'city', 'dive', 'armor', 'building', 'fly'],
  city_flight: ['neon', 'night', 'city', 'cyberpunk', 'lights', 'fly', 'flying', 'traffic', 'billboards'],
  cloud_flight: ['clouds', 'cloud', 'sky', 'sunset', 'sunrise', 'heaven', 'dream', 'golden', 'fly', 'float'],
  mountain_flight: ['mountain', 'mountains', 'skydive', 'skydiving', 'peaks', 'alps', 'fall', 'aerial', 'fly'],
  doorbell_tornado: ['tornado', 'storm', 'wind', 'disaster', 'doorbell', 'camera', 'chaos', 'twister', 'hurricane'],
  birthday_stage: ['birthday', 'stage', 'concert', 'confetti', 'crowd', 'spotlight', 'party', 'celebration', 'smoke'],
  birthday_cake: ['cake', 'sparklers', 'fireworks', 'birthday', 'candles', 'sparkle', 'pink'],
  birthday_glam: ['balloons', 'party', 'glam', 'birthday', 'dress', 'sequin', 'guests'],
  birthday_gold: ['ballroom', 'gold', 'golden', 'princess', 'girl', 'tutu', 'birthday', 'chandelier'],
  birthday_man: ['rooftop', 'skyline', 'birthday', 'night', 'suit', 'celebration'],
  cartoon_redhead: ['anime', 'snow', 'winter', 'forest', 'cartoon', 'pine', 'scarf', 'cold', 'snowing'],
  cartoon_guy: ['cartoon', 'comic', '2d', 'afro', 'funny', 'animated', 'toon'],
  cartoon_3d: ['3d', 'pixar', 'animated', 'animation', 'cartoon', 'disney', 'cute'],
  cartoon_glasses: ['paper', 'claymation', 'stop', 'craft', 'hills', 'handmade', 'toy'],
  dance_dog: ['dog', 'puppy', 'dance', 'dancing', 'pet', 'hoodie', 'cute'],
  dance_cat: ['cat', 'kitten', 'dance', 'dancing', 'pet', 'cute', 'meow'],
  dance_baby: ['baby', 'dance', 'dancing', 'cute', 'girl', 'laugh'],
  baby_steps: ['toddler', 'baby', 'steps', 'walk', 'walking', 'first', 'kid'],
  dance_woman: ['dance', 'dancing', 'pajamas', 'cozy', 'home', 'woman', 'groove'],
  dance_man: ['dance', 'dancing', 'man', 'groove', 'sunlight', 'home'],
  hockey: ['hockey', 'ice', 'arena', 'sport', 'sports', 'skate', 'puck'],
  mma_cage: ['fight', 'mma', 'ufc', 'boxing', 'punch', 'cage', 'fighter', 'sport'],
  skate_arena: ['skate', 'skating', 'figure', 'ice', 'arena', 'olympics', 'ballet'],
  skate_solo: ['skate', 'skating', 'figure', 'ice', 'spin', 'graceful', 'ballet'],
  ski: ['ski', 'skiing', 'snow', 'slope', 'mountain', 'winter', 'sunny'],
  snowboard: ['snowboard', 'snowboarding', 'snow', 'resort', 'winter', 'mountain'],
  lion_mode: ['lion', 'king', 'animal', 'wild', 'safari', 'mane', 'jungle'],
  tiger_mode: ['tiger', 'animal', 'wild', 'stripes', 'jungle', 'eyes', 'cat', 'morph', 'transform'],
  perfume_gold: ['perfume', 'product', 'gold', 'golden', 'luxury', 'bottle', 'ad', 'commercial'],
  perfume_box: ['perfume', 'box', 'unboxing', 'product', 'luxury', 'commercial'],
  perfume_dark: ['perfume', 'dark', 'moody', 'hand', 'product', 'spotlight', 'noir'],
  polaroid_couple: ['polaroid', 'photo', 'family', 'memories', 'memory', 'fairy', 'lights', 'love'],
  polaroid_bedside: ['polaroid', 'couple', 'bedside', 'lamp', 'night', 'memories', 'romantic'],
  polaroid_woman: ['polaroid', 'mom', 'portrait', 'smile', 'memories', 'photo'],
  polaroid_man: ['polaroid', 'desk', 'photo', 'dad', 'memories', 'wallet'],
  vintage_family: ['vintage', 'sepia', 'old', 'retro', '1950s', 'family', 'history'],
  museum_portrait: ['museum', 'painting', 'art', 'gallery', 'portrait', 'oil', 'classic'],
  jacket_man: ['hallway', 'walk', 'walking', 'man', 'jacket', 'modern', 'interior'],
};

// ── Demo live (contract: "Demo live (presentation only)") ─────────────────

export const DEMO_LIVE_ID = 'seed_demo_live';
export const DEMO_LIVE_HOST = 'seed_u3'; // kai.creates
export const DEMO_LIVE_HOURS = 24 * 365; // presentation demo never runs out (app shows a rolling 3 h timer)
export const DEMO_VIEWER_COUNT = 240;

/** The 24 looping clips (slots 0..23), mixed so neighbours never feel alike. */
export const DEMO_LOOP: string[] = [
  'superhero_woman', 'dance_dog', 'city_flight', 'birthday_stage', 'tiger_mode', 'cartoon_redhead',
  'hockey', 'cloud_flight', 'perfume_gold', 'polaroid_couple', 'doorbell_tornado', 'dance_cat',
  'mountain_flight', 'cartoon_3d', 'skate_solo', 'lion_mode', 'birthday_cake', 'superhero_man',
  'snowboard', 'museum_portrait', 'dance_baby', 'mma_cage', 'cartoon_guy', 'jacket_man',
];

/** Seeded live comments: [uid, text, promptSlot]. promptSlot = the loop clip this prompt "asked for". */
export const DEMO_COMMENTS: [string, string, number | null][] = [
  ['seed_u1', 'just joined, this is wild 🔥', null],
  ['seed_u2', 'how is this live AI??', null],
  ['seed_u7', 'neon city at night', 2],
  ['seed_u4', 'the transitions are so smooth', null],
  ['seed_u9', 'hi from Denver 👋', null],
  ['seed_u5', 'bring the old photo to life', 9],
  ['seed_u6', 'lol the dog 😂', null],
  ['seed_u10', 'do a fight scene next', null],
  ['seed_u8', 'superhero mode', 17],
  ['seed_u1', 'that lightning shot was crazy', null],
  ['seed_u2', 'can it do anime?', null],
  ['seed_u4', 'staying till the end ✨', null],
];

// ── Spell prompts (Genso's two-step flow) ─────────────────────────────────
// nanobananaPrompt: step 1, nano-banana-2/edit with [card image, user photo].
// grokPrompt: step 2, Grok Imagine image-to-video on the edited still.
// An empty nanobananaPrompt skips step 1 (the photo is animated directly).

const EDIT_PERSON =
  "Recreate the first image with the person from the second image as its main subject. Keep the second image's face, identity, skin tone, age and hairstyle exactly. Keep the first image's scene, pose, outfit, framing, lighting and camera angle. Photorealistic, natural skin, no extra people.";
const EDIT_CARTOON =
  "Redraw the person from the second image as the character in the first image, in exactly the same art style, colors, outfit, pose and background. Keep them clearly recognizable: face shape, hair and expression.";
const EDIT_PET =
  "Replace the animal in the first image with the pet from the second image. Keep the pet's breed, fur colors and markings exactly, and keep the first image's outfit, pose, room and lighting.";
const EDIT_PRODUCT =
  "Replace the bottle in the first image with the product from the second image. Keep the product's exact shape, label and colors, and match the first image's lighting, reflections, surface and camera angle. Premium product photography.";
const EDIT_FRAME =
  "Place the photo from the second image inside the photo frame of the first image, replacing the picture that is there. Keep the frame, the scene around it and the lighting unchanged; the inserted photo should look printed and naturally lit.";

const EDIT_KIND: Record<string, string> = {
  dance_dog: EDIT_PET,
  dance_cat: EDIT_PET,
  perfume_gold: EDIT_PRODUCT,
  perfume_box: EDIT_PRODUCT,
  perfume_dark: EDIT_PRODUCT,
  cartoon_redhead: EDIT_CARTOON,
  cartoon_guy: EDIT_CARTOON,
  cartoon_glasses: EDIT_CARTOON,
  cartoon_3d: EDIT_CARTOON,
  polaroid_couple: EDIT_FRAME,
  polaroid_bedside: EDIT_FRAME,
  polaroid_man: EDIT_FRAME,
  polaroid_woman: EDIT_FRAME,
  vintage_family: EDIT_FRAME,
  museum_portrait: EDIT_FRAME,
  tiger_mode: '', // animate the user's photo directly (no edit step)
};

/** Step-2 prompts that differ from the card's scene text. */
const GROK_OVERRIDE: Record<string, string> = {
  tiger_mode:
    "Extreme close-up of the person's face: their skin slowly turns into orange and black tiger stripes, eyes glow golden and the face morphs into a tiger, cinematic lighting, smooth transformation",
};

export function spellPrompts(video: string, scene: string): { nanobananaPrompt: string; grokPrompt: string } {
  return {
    nanobananaPrompt: video in EDIT_KIND ? EDIT_KIND[video] : EDIT_PERSON,
    grokPrompt: GROK_OVERRIDE[video] ?? scene,
  };
}
