import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/backend/backend.dart';

class StorageService {
  Future<String> uploadProfilePhoto({
    required String uid,
    required File file,
  }) async {
    final ref = Backend.storage.ref(
      'avatars/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  /// Returns (url, storagePath) of an uploaded spell input photo.
  Future<({String url, String storagePath})> uploadI2VInputImage({
    required File file,
  }) async {
    final uid = Backend.uid;
    if (uid == null) throw Exception('User not authenticated');
    final path = 'uploads/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = Backend.storage.ref(path);
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return (url: await ref.getDownloadURL(), storagePath: path);
  }

  Future<String> getDownloadUrl(String storagePath) =>
      Backend.storage.ref(storagePath).getDownloadURL();
}
