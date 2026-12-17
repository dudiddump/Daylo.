import 'dart:convert';
import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class LocalPhotoService {
  static const String _boxName = 'daylo_canon_photos';

  static const int maxPhotoSize = 2 * 1024 * 1024;

  static Future<Box<String>>? _boxFuture;

  // INITIALIZE LOCAL DATABASE

  static Future<Box<String>> _openBox() async {
    await Hive.initFlutter();

    return Hive.openBox<String>(_boxName);
  }

  Future<Box<String>> getBox() async {
    try {
      return await (_boxFuture ??= _openBox());
    } catch (_) {
      _boxFuture = null;
      rethrow;
    }
  }

  // PHOTO KEY PER USER

  String photoKey(String uid, String photoId) {
    return '${uid}_$photoId';
  }

  // SAVE PHOTO

  Future<void> savePhoto({
    required String uid,
    required String photoId,
    required Uint8List bytes,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('Photo is required.');
    }

    if (bytes.length > maxPhotoSize) {
      throw ArgumentError('Photo exceeds 2 MB.');
    }

    final box = await getBox();

    await box.put(photoKey(uid, photoId), base64Encode(bytes));
  }

  // GET PHOTO

  Future<Uint8List?> getPhoto({
    required String uid,
    required String photoId,
  }) async {
    final box = await getBox();

    final encoded = box.get(photoKey(uid, photoId));

    if (encoded == null) return null;

    try {
      return base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  // CHECK PHOTO

  Future<bool> hasPhoto({required String uid, required String photoId}) async {
    final box = await getBox();

    return box.containsKey(photoKey(uid, photoId));
  }

  // DELETE PHOTO

  Future<void> deletePhoto({
    required String uid,
    required String photoId,
  }) async {
    final box = await getBox();

    await box.delete(photoKey(uid, photoId));
  }
}
