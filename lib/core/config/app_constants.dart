class AppConstants {
  AppConstants._();

  static const String termsUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  // TODO(rebrand): Unreel privacy URL. Genso's is kept as a placeholder.
  static const String privacyUrl = 'https://www.orviondigital.co/genso/privacy';

  // ── Sharing ──────────────────────────────────────────────────────────────
  // TODO(rebrand): Unreel's public web link. Same placeholder as the invite
  // link in invite_friends_page.dart until Unreel has its own site; then add
  // per-reel, per-live and per-profile paths.
  static const String shareLink = 'https://orviondigital.co';
  static const String reelShareLine = 'Made on Unreel';

  /// App URL schemes tried in order (listed in Info.plist
  /// LSApplicationQueriesSchemes so canLaunchUrl can see them).
  static const List<String> instagramSchemes = ['instagram://app'];
  static const List<String> tiktokSchemes = ['tiktok://', 'snssdk1233://'];
  static const String whatsappSendUrl = 'whatsapp://send?text=';

  static const int usernameMinLength = 3;
  static const int usernameMaxLength = 20;
  static const int passwordMinLength = 8;
  static const int emailVerificationCooldownSeconds = 60;
  static const int emailVerificationCheckIntervalSeconds = 4;

  /// Optional full-bleed background for the first onboarding page, shown
  /// under a dark scrim. Asset path, or null for the plain night ground.
  // Nullable on purpose: set to null to show the intro on plain night.
  // ignore: unnecessary_nullable_for_final_variable_declarations
  static const String? onboardingIntroImage =
      'assets/onboarding/intro_frames.jpg'; // fal pilot, approved 2026-11-28

  static const int heroAutoScrollIntervalSeconds = 8;
  static const int searchDebounceMilliseconds = 400;

  static const int searchUserLimit = 20;
  static const int searchPostLimit = 100;

  // ── Economy (mock until store integration) ───────────────────────────────
  static const int proWeeklyCoins = 1000;
  static const String proWeeklyPrice = '\$4.99'; // Genso: $4.99/week
  // Placeholder prices (Genso's came from the App Store).
  static const List<CoinPackage> coinPackages = [
    CoinPackage(coins: 1000, productId: 'unreel_1000_coin', price: '\$4.99'),
    CoinPackage(coins: 2000, productId: 'unreel_2000_coin', price: '\$9.99'),
    CoinPackage(
      coins: 5000,
      productId: 'unreel_5000_coin',
      price: '\$19.99',
      badge: 'POPULAR',
    ),
    CoinPackage(
      coins: 10000,
      productId: 'unreel_10000_coin',
      price: '\$39.99',
      badge: 'BEST DEAL',
    ),
  ];

  // ── Prices (mirror of functions/src/pricing.ts; server is the source of
  // truth). See docs/backend-contract.md. Margin is 0% for now.
  static const int reelCoins = 96; // H3 Max text-to-video, 768P, 5 s

  /// Reel models the user can pick on the Unreel screen (server prices in
  /// functions/src/pricing.ts). `auto` routes to H3 Max for now.
  /// Reel models in the picker, mirrored from functions/src/pricing.ts
  /// (server is the source of truth). fal rates read 2026-11-28, margin 0.
  /// `tier` groups the picker; Auto has none and always comes first.
  /// $4.99 per 1,000 coins after the 16% store cut (server: COIN_NET_VALUE_USD).
  static const double coinNetValueUsd = 4.99 / 1000 * 0.84;

  static const List<ReelModel> reelModels = [
    ReelModel(
      id: 'auto',
      name: 'Auto',
      tagline: 'We pick the right model for this reel',
      coins: 96,
      hasAudio: false,
      usdPerSecond: 0.08,
      durations: [5, 10],
      tier: null,
    ),
    ReelModel(
      id: 'grok-lite',
      name: 'Grok Imagine Lite',
      tagline: 'Quick drafts with sound, 720p',
      coins: 36,
      hasAudio: true,
      usdPerSecond: 0.03,
      durations: [5, 10],
      tier: 'Budget',
    ),
    ReelModel(
      id: 'h3-max-turbo',
      name: 'H3 Max Turbo',
      tagline: 'Fastest, 768p',
      coins: 48,
      hasAudio: false,
      usdPerSecond: 0.04,
      durations: [5, 10],
      tier: 'Budget',
    ),
    ReelModel(
      id: 'pixverse-v6',
      name: 'PixVerse V6',
      tagline: 'Stylish motion with sound, 720p',
      coins: 72,
      hasAudio: true,
      usdPerSecond: 0.06,
      durations: [5, 10],
      tier: 'Budget',
    ),
    ReelModel(
      id: 'h3-max',
      name: 'H3 Max',
      tagline: 'Fast, cinematic, 768p',
      coins: 96,
      hasAudio: false,
      usdPerSecond: 0.08,
      durations: [5, 10],
      tier: 'Standard',
    ),
    ReelModel(
      id: 'gemini-omni-flash',
      name: 'Gemini Omni Flash',
      tagline: 'Sound built in, 720p',
      coins: 98,
      hasAudio: true,
      usdPerSecond: 0.0819,
      durations: [5, 10],
      tier: 'Standard',
    ),
    ReelModel(
      id: 'wan-3',
      name: 'Wan 3.0',
      tagline: 'Rich scenes with sound, 720p',
      coins: 120,
      hasAudio: true,
      usdPerSecond: 0.1,
      durations: [5, 10],
      tier: 'Standard',
    ),
    ReelModel(
      id: 'kling-3-standard',
      name: 'Kling 3.0',
      tagline: 'Lifelike motion with sound',
      coins: 151,
      hasAudio: true,
      usdPerSecond: 0.126,
      durations: [5, 10],
      tier: 'Standard',
    ),
    ReelModel(
      id: 'grok-1.5',
      name: 'Grok Imagine',
      tagline: 'Sharper detail with sound, 720p',
      coins: 168,
      hasAudio: true,
      usdPerSecond: 0.14,
      durations: [5, 10],
      tier: 'Premium',
    ),
    ReelModel(
      id: 'kling-3-pro',
      name: 'Kling 3.0 Pro',
      tagline: 'Kling\'s best motion, with sound',
      coins: 201,
      hasAudio: true,
      usdPerSecond: 0.168,
      durations: [5, 10],
      tier: 'Premium',
    ),
    ReelModel(
      id: 'flux-3-max',
      name: 'FLUX 3 Max',
      tagline: 'Cinematic 720p with sound',
      coins: 203,
      hasAudio: true,
      usdPerSecond: 0.17,
      durations: [5, 10],
      tier: 'Premium',
    ),
    ReelModel(
      id: 'veo-3.1-fast',
      name: 'Veo 3.1 Fast',
      tagline: '6 second reel with sound',
      coins: 215,
      hasAudio: true,
      usdPerSecond: 0.15,
      durations: [4, 6, 8],
      tier: 'Premium',
    ),
    ReelModel(
      id: 'veo-3.1',
      name: 'Veo 3.1',
      tagline: 'Top quality, 6 seconds with sound',
      coins: 573,
      hasAudio: true,
      usdPerSecond: 0.4,
      durations: [4, 6, 8],
      tier: 'Premium',
    ),
  ];

  /// Picker sections in display order.
  static const List<String> reelModelTiers = ['Budget', 'Standard', 'Premium'];

  static ReelModel reelModelById(String id) =>
      reelModels.firstWhere((m) => m.id == id, orElse: () => reelModels.first);
  // Genso's flow: nano-banana-2/edit (card image + photo) then Grok Imagine
  // image-to-video, 720p, 6 s. Server: functions/src/pricing.ts.
  static const int spellCoins = 120;

  // ── Endless Live ─────────────────────────────────────────────────────────
  static const int liveClipSeconds = 5;
  static const List<int> liveStartCoinOptions = [300, 600, 1200, 2400];

  static const List<LiveModel> liveModels = [
    LiveModel(
      id: 'h3-max',
      name: 'H3 Max',
      tagline: 'Fast, cinematic',
      coinsPerClip: 60, // $0.05/s at 480P
      hasAudio: false,
    ),
    LiveModel(
      id: 'flux-3-max',
      name: 'FLUX 3 Max',
      tagline: 'With sound',
      coinsPerClip: 203, // $0.17/s at 720p
      hasAudio: true,
    ),
  ];

  static LiveModel liveModelById(String id) =>
      liveModels.firstWhere((m) => m.id == id, orElse: () => liveModels.first);

  static const int inspirationVideoCredits = spellCoins;
  static const int inspirationEditedVideoCredits = spellCoins;

  static const String freeModelId =
      'fal-ai/wan/v2.2-5b/text-to-video/fast-wan:480p';
  static AIModel get freeModel =>
      availableModels.singleWhere((model) => model.id == freeModelId);
  static int get welcomeRewardCoins => freeModel.credits;

  static const List<AIModel> availableModels = [
    AIModel(
      id: 'fal-ai/wan/v2.2-5b/text-to-video/fast-wan:480p',
      name: 'FastWan 480p',
      description:
          'Quick 480p clips. Try your first video with your welcome coins.',
      credits: 100,
      iconType: 'wan',
      durationSec: 3.4,
    ),
    AIModel(
      id: 'fal-ai/wan/v2.2-5b/text-to-video/fast-wan:720p',
      name: 'FastWan 720p',
      description: 'Affordable HD clips without audio.',
      credits: 150,
      iconType: 'wan',
      durationSec: 3.4,
    ),
    AIModel(
      id: 'fal-ai/ltx-video-v095',
      name: 'LTX Video 0.9.5',
      description: 'Creative 720p short clips without audio.',
      credits: 200,
      iconType: 'ltx',
      durationSec: 0,
    ),
    AIModel(
      id: 'fal-ai/longcat-video/distilled/text-to-video/720p',
      name: 'LongCat 720p',
      description: 'Longer HD clips at 30 fps, without audio.',
      credits: 250,
      iconType: 'longcat',
      durationSec: 5.4,
    ),
    AIModel(
      id: 'fal-ai/bytedance/seedance/v1.5/pro/text-to-video:480p',
      name: 'Seedance 1.5 Pro 480p',
      description: 'Cinematic 480p clips without audio.',
      credits: 250,
      iconType: 'seedance',
      durationSec: 4,
    ),
    AIModel(
      id: 'fal-ai/veo3.1/lite',
      name: 'Veo 3.1 Lite',
      description: 'Detailed 720p clips without audio.',
      credits: 350,
      iconType: 'google',
      durationSec: 4,
    ),
    AIModel(
      id: 'fal-ai/bytedance/seedance/v1.5/pro/text-to-video:720p-audio',
      name: 'Seedance 1.5 Pro HD',
      description: 'Cinematic 720p clips with synchronized audio.',
      credits: 500,
      iconType: 'seedance',
      hasAudio: true,
      durationSec: 5,
    ),
    AIModel(
      id: 'fal-ai/kling-video/o3/standard/text-to-video',
      name: 'Kling O3',
      description: 'Detailed cinematic scenes without audio.',
      credits: 700,
      iconType: 'kling',
      durationSec: 5,
    ),
    AIModel(
      id: 'fal-ai/veo3.1/fast',
      name: 'Veo 3.1 Fast',
      description: 'Cinematic 720p clips with native audio.',
      credits: 1000,
      iconType: 'google',
      hasAudio: true,
      durationSec: 6,
    ),
  ];

  static const List<VideoStyle> videoStyles = [
    VideoStyle(name: 'No Style'),
    VideoStyle(
      name: 'Realistic',
      promptModifier: 'ultra realistic, photorealistic, 8K quality',
    ),
    VideoStyle(
      name: 'Anime',
      promptModifier: 'anime style, Japanese animation, vibrant colors',
    ),
    VideoStyle(
      name: '3D Rendering',
      promptModifier: '3D rendered, CGI, Pixar style animation',
    ),
    VideoStyle(
      name: 'Cyberpunk',
      promptModifier: 'cyberpunk aesthetic, neon lights, futuristic city',
    ),
    VideoStyle(
      name: 'Watercolor',
      promptModifier: 'watercolor painting style, artistic, soft edges',
    ),
    VideoStyle(
      name: 'Cinematic',
      promptModifier: 'cinematic, film grain, dramatic lighting, movie quality',
    ),
    VideoStyle(
      name: 'Vintage',
      promptModifier: 'vintage film, retro 80s aesthetic, VHS grain',
    ),
  ];

  static const List<String> samplePrompts = [
    'A lone astronaut discovers a glowing alien forest on an unknown planet, bioluminescent plants pulse with every step, cinematic wide shot',
    'Slow-motion shot of a samurai slicing a water droplet in half at golden hour, petals swirling around, hyper-realistic',
    'A tiny cottage on a floating island drifts through cotton candy clouds at sunset, warm cinematic lighting',
    'Underwater fashion shoot — a model in a flowing silk dress sinks gracefully through turquoise water, bubbles catching sunlight',
    'A massive wave freezes mid-crash, a surfer carves through the frozen wall of water, time-stop effect',
    'Retro 80s Tokyo neon streets at midnight, light rain, a woman in a red trench coat walks in slow motion, synthwave mood',
    'A glass of iced coffee shatters in extreme slow motion, droplets suspended in midair catching golden light',
    'Wolf howls at a blood moon above a snow-covered pine forest, breath visible in cold air, cinematic crane shot',
    'A cheetah sprints across the Savannah at 1000fps, dust clouds blooming behind its paws, dramatic backlight',
    'An old lighthouse keeper steps outside as the storm clears — the aurora borealis erupts across the entire sky, reflected in the sea below',
  ];
}

class AIModel {
  final String id;
  final String name;
  final String description;
  final int credits;
  final String iconType;
  final bool hasAudio;
  final num durationSec;

  bool get requiresPro => id != AppConstants.freeModelId;

  const AIModel({
    required this.id,
    required this.name,
    required this.description,
    required this.credits,
    required this.iconType,
    this.hasAudio = false,
    this.durationSec = 4,
  });
}

class VideoStyle {
  final String name;
  final String? promptModifier;

  const VideoStyle({required this.name, this.promptModifier});
}

class CoinPackage {
  final int coins;
  final String productId;
  final String price;
  final String? badge;

  const CoinPackage({
    required this.coins,
    required this.productId,
    required this.price,
    this.badge,
  });
}

class LiveModel {
  final String id;
  final String name;
  final String tagline;

  /// Price of one 5 s clip, i.e. of one viewer prompt.
  final int coinsPerClip;
  final bool hasAudio;

  const LiveModel({
    required this.id,
    required this.name,
    required this.tagline,
    required this.coinsPerClip,
    required this.hasAudio,
  });

  int clipsFor(int coins) => coins ~/ coinsPerClip;

  int secondsFor(int coins) => clipsFor(coins) * AppConstants.liveClipSeconds;

  /// What the host actually pays for [coins] (whole clips only).
  int chargeFor(int coins) => clipsFor(coins) * coinsPerClip;
}

class ReelModel {
  final String id;
  final String name;
  final String tagline;
  final int coins;
  final bool hasAudio;

  /// Picker section ('Budget', 'Standard', 'Premium'); null for Auto.
  final String? tier;

  /// fal's official rate (USD per second), mirrored from functions/src/pricing.ts.
  final double usdPerSecond;

  /// Lengths the user can pick in the approval sheet; the first is the
  /// default for most models (Veo defaults to 6 s).
  final List<int> durations;

  /// Default length (`coins` is the price for it).
  int get defaultSeconds => durations.contains(6) ? 6 : durations.first;

  /// Coins for [seconds]; same formula as the server's coinsFor().
  int coinsFor(int seconds) {
    final raw = usdPerSecond * seconds / AppConstants.coinNetValueUsd;
    return double.parse(raw.toStringAsFixed(6)).ceil();
  }

  const ReelModel({
    required this.id,
    required this.name,
    required this.tagline,
    required this.coins,
    required this.hasAudio,
    this.tier,
    required this.usdPerSecond,
    required this.durations,
  });
}
