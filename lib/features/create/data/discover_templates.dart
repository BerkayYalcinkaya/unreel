import 'package:flutter/material.dart';

class DiscoverTemplate {
  final String title;
  final String prompt;
  final String videoPath;
  final String thumbPath;
  final List<Color> colors;

  const DiscoverTemplate({
    required this.title,
    required this.prompt,
    required this.videoPath,
    required this.thumbPath,
    required this.colors,
  });
}

const List<DiscoverTemplate> kDiscoverTemplates = [
  DiscoverTemplate(
    title: 'Neon City',
    prompt:
        'POV driving video from inside a car at night, cruising through a futuristic neon-lit city in light rain. Wet asphalt reflects pink, blue, and purple lights. Cinematic dashboard glow, realistic windshield raindrops, occasional wiper movement, smooth turns, passing signs, moody cyberpunk atmosphere, ultra-realistic, immersive camera motion, no text, no watermark.',
    videoPath: 'assets/create-prompts/1.mp4',
    thumbPath: 'assets/create-prompts/1_thumb.jpg',
    colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
  ),
  DiscoverTemplate(
    title: 'Coastal Cliff',
    prompt:
        'First-person POV motorcycle ride on a winding coastal cliff road during golden hour sunset. Ocean on the left, mountains on the right, warm sunlight flares, helmet-cam feel, natural road vibration, fast but smooth movement, cinematic motion blur, realistic shadows, immersive travel vibe, ultra-detailed, no text, no watermark.',
    videoPath: 'assets/create-prompts/2.mp4',
    thumbPath: 'assets/create-prompts/2_thumb.jpg',
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
  ),
  DiscoverTemplate(
    title: 'Miniature Builders',
    prompt:
        'Ultra-realistic miniature construction workers assembling a giant cheeseburger like a building site. Tiny cranes lifting cheese slices, workers drilling sesame seeds into the bun, ketchup pipes spraying sauce, steam rising from the patty, macro lens look, playful but realistic, detailed food textures, cinematic lighting, no text, no watermark.',
    videoPath: 'assets/create-prompts/3.mp4',
    thumbPath: 'assets/create-prompts/3_thumb.jpg',
    colors: [Color(0xFFe74c3c), Color(0xFFc0392b)],
  ),
  DiscoverTemplate(
    title: 'Giant Breakfast',
    prompt:
        'First-person POV of a tiny human walking through a giant breakfast table world. Massive pancakes like mountains, honey dripping like a waterfall, blueberries the size of boulders, steam rising from coffee like fog, cinematic macro perspective, whimsical fantasy realism, warm morning light, highly detailed textures, smooth exploratory camera motion, no text, no watermark.',
    videoPath: 'assets/create-prompts/4.mp4',
    thumbPath: 'assets/create-prompts/4_thumb.jpg',
    colors: [Color(0xFF3498db), Color(0xFF2980b9)],
  ),
  DiscoverTemplate(
    title: 'Dessert World',
    prompt:
        'First-person POV of a tiny person exploring a giant dessert world. Towering strawberry cake slices, rivers of melted chocolate, whipped cream clouds, cookie bridges, macarons like houses, candy sprinkles falling from the sky, warm dreamy lighting, whimsical fantasy realism, cinematic macro perspective, highly detailed textures, smooth walking camera motion, no text, no watermark.',
    videoPath: 'assets/create-prompts/5.mp4',
    thumbPath: 'assets/create-prompts/5_thumb.jpg',
    colors: [Color(0xFFf7971e), Color(0xFFffd200)],
  ),
  DiscoverTemplate(
    title: 'Saturn Rings',
    prompt:
        'First-person POV from the pilot seat of a futuristic spaceship flying through the rings of Saturn. Hands on glowing controls, holographic dashboard UI, warning lights flickering softly, massive ring particles passing close to the cockpit window, distant moons and stars, cinematic camera shake, immersive speed, ultra-realistic sci-fi atmosphere, volumetric lighting, no text, no watermark.',
    videoPath: 'assets/create-prompts/6.mp4',
    thumbPath: 'assets/create-prompts/6_thumb.jpg',
    colors: [Color(0xFF11998e), Color(0xFF38ef7d)],
  ),
];
