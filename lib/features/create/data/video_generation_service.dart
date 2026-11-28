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
  }) async {
    final model = AppConstants.reelModels.any((m) => m.id == modelId)
        ? modelId
        : 'auto';
    final data = await Backend.call('generateReel', {
      'prompt': prompt,
      'model': model,
      if (style != null && style.isNotEmpty) 'style': style,
    });
    return _postId(data);
  }

  /// Image to video ("Cast this spell").
  Future<String> generateInspirationVideo({
    required InspirationCard card,
    required String categoryId,
    required String imageBase64,
    String visibility = 'public',
  }) async {
    final data = await Backend.call('castSpell', {
      'categoryId': categoryId,
      'cardId': card.id,
      'imageBase64': imageBase64,
    });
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
