import '../../../core/backend/backend.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/models/inspiration_model.dart';

/// Thin wrapper around the generation callables. The server debits coins,
/// creates the `generating` post, calls fal and finishes the post from the
/// fal webhook. See docs/backend-contract.md.
class VideoGenerationService {
  /// Text to video ("Unreel it"). [modelId] is one of
  /// `AppConstants.reelModels` (`auto`, `h3-max`, `flux-3-max`); anything
  /// else is sent as `auto`.
  Future<String> generateVideo({
    required String modelId,
    required String prompt,
    String visibility = 'public',
    String? style,
    int? seconds,
  }) async {
    final model = AppConstants.reelModels.any((m) => m.id == modelId)
        ? modelId
        : 'auto';
    final data = await Backend.call('generateReel', {
      'prompt': prompt,
      'model': model,
      if (seconds != null) 'seconds': seconds,
      if (style != null && style.isNotEmpty) 'style': style,
    });
    return _postId(data);
  }

  /// "Auto": asks the server which model fits [prompt] (a fal LLM with
  /// keyword fallback). Returns the suggested model and a one-line reason.
  Future<AutoSuggestion> recommendModel(String prompt) async {
    final data = await Backend.call('recommendReelModel', {'prompt': prompt});
    final id = data['model'] as String? ?? 'h3-max';
    final model = AppConstants.reelModels.any((m) => m.id == id && id != 'auto')
        ? AppConstants.reelModelById(id)
        : AppConstants.reelModelById('h3-max');
    final reason = (data['reason'] as String?)?.trim();
    return AutoSuggestion(
      model: model,
      reason: (reason == null || reason.isEmpty) ? 'The best fit for this idea.' : reason,
    );
  }

  /// Image to video ("Cast this spell").
  Future<String> generateInspirationVideo({
    required InspirationCard card,
    required String categoryId,
    required String imageBase64,
    String visibility = 'public',
  }) async {
    // The server runs the image step first (up to ~90 s), then queues the video.
    final data = await Backend.call(
      'castSpell',
      {'categoryId': categoryId, 'cardId': card.id, 'imageBase64': imageBase64},
      const Duration(seconds: 180),
    );
    return _postId(data);
  }

  String _postId(Map<String, dynamic> data) {
    final id = data['postId'] as String?;
    if (id == null || id.isEmpty) {
      throw const BackendException('internal', 'That reel got tangled. Try again?');
    }
    return id;
  }
}

/// The "Auto" pick shown in the suggestion pop-up.
class AutoSuggestion {
  final ReelModel model;
  final String reason;
  const AutoSuggestion({required this.model, required this.reason});
}
