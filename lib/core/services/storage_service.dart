import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// StorageService (Mobile) handles image uploads for receipts and KYC documents.
/// It uses a "Smart Upload" strategy: Try Firebase Storage first (3s timeout),
/// and automatically fallback to Base64 data URLs if there's a CORS or network issue.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadImage({
    required String filePath,
    required String storagePath,
    String contentType = 'image/jpeg',
  }) async {
    final File file = File(filePath);
    final bytes = await file.readAsBytes();
    final String base64Fallback =
        'data:$contentType;base64,${base64Encode(bytes)}';

    // Try real Firebase Storage first
    try {
      final ref = _storage.ref().child(storagePath);
      final metadata = SettableMetadata(contentType: contentType);

      final uploadTask = ref.putFile(file, metadata);

      // Wait for completion but timeout after 3 seconds
      final snapshot = await uploadTask
          .whenComplete(() => null)
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              debugPrint(
                'Storage upload timed out ($storagePath). Falling back to Base64.',
              );
              throw TimeoutException('STORAGE_TIMEOUT');
            },
          );

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Firebase Storage upload failed: $e. Using Base64 fallback.');
      return base64Fallback;
    }
  }

  Future<String> uploadReceipt(String filePath, String bookingId) async {
    return uploadImage(
      filePath: filePath,
      storagePath:
          'receipts/${bookingId}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  Future<String> uploadKycLicense(String filePath, String userId) async {
    return uploadImage(
      filePath: filePath,
      storagePath:
          'kyc/${userId}_license_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }
}
