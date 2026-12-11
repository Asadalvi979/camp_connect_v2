import 'dart:typed_data';

abstract interface class MediaVault {
  Future<void> put(String generation, String digest, Uint8List bytes);
  Future<Uint8List?> read(String generation, String digest);
  Future<void> sweep(String generation, Set<String> keep);
}

void checkSegment(String value) {
  if (!RegExp(r'^[a-f0-9-]{32,64}$').hasMatch(value)) {
    throw FormatException('Invalid managed media reference');
  }
}
