// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

class VehicleImagePickerResult {
  final Uint8List bytes;
  final String previewUrl;
  final String fileName;

  const VehicleImagePickerResult({
    required this.bytes,
    required this.previewUrl,
    required this.fileName,
  });
}

Future<VehicleImagePickerResult?> pickAndCompressVehicleImage() {
  final input = html.FileUploadInputElement()..accept = 'image/*';
  input.click();

  final completer = Completer<VehicleImagePickerResult?>();

  input.onChange.listen((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      completer.complete(null);
      return;
    }

    final file = files[0];
    final blobUrl = html.Url.createObjectUrlFromBlob(file);
    final imgEl = html.ImageElement()..src = blobUrl;

    imgEl.onLoad.listen((_) {
      // Resize to max 800x600.
      int w = imgEl.naturalWidth;
      int h = imgEl.naturalHeight;
      if (w > 800) {
        h = (h * 800 / w).round();
        w = 800;
      }
      if (h > 600) {
        w = (w * 600 / h).round();
        h = 600;
      }

      final canvas = html.CanvasElement(width: w, height: h);
      canvas.context2D.drawImageScaled(imgEl, 0, 0, w, h);
      final dataUrl = canvas.toDataUrl('image/jpeg', 0.82);
      html.Url.revokeObjectUrl(blobUrl);

      final base64Part = dataUrl.substring(dataUrl.indexOf(',') + 1);
      final bytes = base64Decode(base64Part);
      final compressedBlob = html.Blob([bytes], 'image/jpeg');
      final previewUrl = html.Url.createObjectUrlFromBlob(compressedBlob);

      completer.complete(
        VehicleImagePickerResult(
          bytes: bytes,
          previewUrl: previewUrl,
          fileName: file.name,
        ),
      );
    });

    imgEl.onError.listen((_) {
      html.Url.revokeObjectUrl(blobUrl);
      completer.completeError(Exception('Cannot read this image format.'));
    });
  });

  return completer.future;
}

void revokeVehicleImagePreview(String url) {
  html.Url.revokeObjectUrl(url);
}
