import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/inspirations_repository.dart';
import '../../../core/models/inspiration_model.dart';

final inspirationsRepositoryProvider = Provider<InspirationsRepository>(
  (ref) => InspirationsRepository(),
);

final inspirationCategoriesProvider = StreamProvider<List<InspirationCategory>>(
  (ref) => ref.watch(inspirationsRepositoryProvider).streamCategories(),
);
