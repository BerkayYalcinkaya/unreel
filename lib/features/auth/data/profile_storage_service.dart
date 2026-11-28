import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/backend/backend.dart';

class ProfileStorageService {
  Future<String> uploadProfilePhoto(String uid, File imageFile) async {
    final ref = Backend.storage.ref(
      'avatars/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await ref.putFile(imageFile, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}
