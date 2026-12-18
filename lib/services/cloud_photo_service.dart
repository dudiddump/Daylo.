import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Private photo API. The only client-side key is Supabase's publishable key.
/// Every request also needs a valid Firebase ID token.
class CloudPhotoService {
  static const _origin = 'https://ztcipmkmdugmyrtyuhmh.supabase.co';
  static const _publishableKey = 'sb_publishable_l_MjwY7roNL4TSX7TW3uUQ_i4O-kb7Z';
  static const avatarId = 'avatar';

  Future<http.Response> _request(
    String method, {
    required String uid,
    required String photoId,
    Uint8List? bytes,
    bool migrate = false,
    bool refresh = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) throw StateError('Sign in again.');
    final token = await user.getIdToken(refresh);
    if (token == null || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Sign in again.');
    }
    final uri = Uri.parse('$_origin/functions/v1/daylo-photos').replace(
      queryParameters: {'id': photoId, if (migrate) 'migrate': '1'},
    );
    final headers = {
      'Authorization': 'Bearer $token',
      'apikey': _publishableKey,
      'Content-Type': 'application/octet-stream',
    };
    final client = http.Client();
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (bytes != null) request.bodyBytes = bytes;
      final response = await (() async {
        final streamed = await client.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(const Duration(seconds: 45));
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Sign in again.');
      }
      return response;
    } finally {
      client.close();
    }
  }

  Future<CloudPhotoResult> get(String uid, String photoId) async {
    final res = await _request('GET', uid: uid, photoId: photoId);
    if (res.statusCode == 404) return const CloudPhotoResult();
    if (res.statusCode == 410) return const CloudPhotoResult(removed: true);
    if (res.statusCode != 200) {
      throw StateError('Photo unavailable. Try again online.');
    }
    return CloudPhotoResult(bytes: res.bodyBytes);
  }

  /// False means a migration raced with an existing cloud photo.
  Future<bool> upload(
    String uid, String photoId, Uint8List bytes, {bool migrate = false}
  ) async {
    final res = await _request(
      'PUT', uid: uid, photoId: photoId, bytes: bytes, migrate: migrate,
    );
    if (res.statusCode == 409 && migrate) return false;
    if (res.statusCode != 201) {
      throw StateError('Could not upload photo. Check your connection and try again.');
    }
    return true;
  }

  Future<void> delete(String uid, String photoId) async {
    final res = await _request('DELETE', uid: uid, photoId: photoId);
    if (res.statusCode != 204) {
      throw StateError('Could not delete cloud photo. Try again online.');
    }
  }

  Future<void> deleteAll(String uid) async {
    final res = await _request('DELETE', uid: uid, photoId: 'all', refresh: true);
    if (res.statusCode != 204) {
      throw StateError('Could not finish cloud photo cleanup. Please retry account deletion.');
    }
  }
}

class CloudPhotoResult {
  final Uint8List? bytes;
  final bool removed;
  const CloudPhotoResult({this.bytes, this.removed = false});
}
