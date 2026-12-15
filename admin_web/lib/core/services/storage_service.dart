import 'dart:async';
import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// StorageService handles image uploads for receipts and vehicles.
/// It uses a "Smart Upload" strategy: Try Firebase Storage first (3s timeout),
/// and automatically fallback to Base64 data URLs if there's a CORS or network issue.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadImage({
    required Uint8List bytes,
    required String path,
    String contentType = 'image/jpeg',
  }) async {
    final String base64Fallback =
        'data:$contentType;base64,${base64Encode(bytes)}';

    // Try real Firebase Storage first
    try {
      final ref = _storage.ref().child(path);
      final metadata = SettableMetadata(contentType: contentType);

      final uploadTask = ref.putData(bytes, metadata);

      // Wait for completion but timeout after 3 seconds (to detect CORS/Hangs quickly)
      final snapshot = await uploadTask
          .whenComplete(() => null)
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              debugPrint(
                'Storage upload timed out ($path). Falling back to Base64.',
              );
              throw TimeoutException('STORAGE_TIMEOUT');
            },
          );

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Firebase Storage upload failed: $e. Using Base64 fallback.');
      // Return the base64 string directly so the user is NOT blocked.
      return base64Fallback;
    }
  }

  Future<String> uploadReceipt(Uint8List bytes, String bookingId) async {
    return uploadImage(
      bytes: bytes,
      path:
          'receipts/${bookingId}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  Future<String> uploadVehiclePhoto(Uint8List bytes, String plateNumber) async {
    return uploadImage(
      bytes: bytes,
      path:
          'vehicles/${plateNumber}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }
}
