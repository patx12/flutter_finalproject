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
  throw UnsupportedError('Vehicle image picking is only available on the web.');
}

void revokeVehicleImagePreview(String url) {}
