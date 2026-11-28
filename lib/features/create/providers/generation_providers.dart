import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/generation_job_manager.dart';

final generationJobManagerProvider = Provider<GenerationJobManager>((ref) {
  final manager = GenerationJobManager();
  ref.onDispose(() async => manager.dispose());
  return manager;
});
