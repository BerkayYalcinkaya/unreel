import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend.dart';
import '../../../core/models/inspiration_model.dart';

/// Spells catalog: `spellCategories/{id}` and `.../cards/{cardId}`
/// (read-only for the app; seeded/managed by admins).
class InspirationsRepository {
  CollectionReference<Map<String, dynamic>> get _categories =>
      Backend.db.collection('spellCategories');

  Stream<List<InspirationCategory>> streamCategories() => _categories
      .orderBy('order')
      .snapshots()
      .map(
        (s) =>
            s.docs
                .map(
                  (d) => InspirationCategory.fromMap(
                    d.id,
                    Backend.plain(d.data()),
                  ),
                )
                // `isActive` may be missing on older docs: treat as active.
                .where((c) => c.isActive)
                .toList(),
      );

  Stream<List<InspirationCard>> streamCards(String categoryId) => _categories
      .doc(categoryId)
      .collection('cards')
      .orderBy('order')
      .snapshots()
      .map(
        (s) =>
            s.docs
                .map(
                  (d) => InspirationCard.fromMap(d.id, Backend.plain(d.data())),
                )
                .where((c) => c.isActive)
                .toList(),
      );

  Stream<InspirationCard?> streamLatestCard(String categoryId) => _categories
      .doc(categoryId)
      .collection('cards')
      .orderBy('order', descending: true)
      .snapshots()
      .map((s) {
        for (final d in s.docs) {
          final card = InspirationCard.fromMap(d.id, Backend.plain(d.data()));
          if (card.isActive) return card;
        }
        return null;
      });

  Future<InspirationCard?> getCard(String categoryId, String cardId) async {
    final d =
        await _categories.doc(categoryId).collection('cards').doc(cardId).get();
    final data = d.data();
    if (data == null) return null;
    final card = InspirationCard.fromMap(d.id, Backend.plain(data));
    return card.isActive ? card : null;
  }

  Future<InspirationCategory?> getCategory(String categoryId) async {
    final d = await _categories.doc(categoryId).get();
    final data = d.data();
    if (data == null) return null;
    final category = InspirationCategory.fromMap(d.id, Backend.plain(data));
    return category.isActive ? category : null;
  }
}
