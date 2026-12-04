import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Cross-platform picked image holder with in-memory bytes for immediate Web & Mobile display
class PickedImageData {
  final XFile file;
  final Uint8List bytes;
  final String name;

  const PickedImageData({
    required this.file,
    required this.bytes,
    required this.name,
  });

  static Future<PickedImageData> fromXFile(XFile file) async {
    final bytes = await file.readAsBytes();
    return PickedImageData(
      file: file,
      bytes: bytes,
      name: file.name,
    );
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads raw bytes directly to Firebase Storage with content type.
  /// Fully compatible with Flutter Web, Android, iOS, Windows, macOS.
  Future<String> uploadBytes(
    Uint8List bytes,
    String originalName,
    String folderPath, {
    String? contentType,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final sanitizedName = originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final fileName = '${timestamp}_$sanitizedName';
    final ref = _storage.ref().child(folderPath).child(fileName);

    final resolvedContentType = contentType ?? _resolveContentType(originalName);
    final metadata = SettableMetadata(
      contentType: resolvedContentType,
      customMetadata: {'uploadedAt': DateTime.now().toIso8601String()},
    );

    final uploadTask = ref.putData(bytes, metadata);
    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  /// Uploads an XFile directly
  Future<String> uploadXFile(XFile file, String folderPath) async {
    final bytes = await file.readAsBytes();
    return uploadBytes(bytes, file.name, folderPath, contentType: file.mimeType);
  }

  /// Uploads a PickedImageData item directly
  Future<String> uploadPickedImage(PickedImageData image, String folderPath) async {
    return uploadBytes(image.bytes, image.name, folderPath);
  }

  Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      // Ignore if image doesn't exist
    }
  }

  String _resolveContentType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'svg':
        return 'image/svg+xml';
      default:
        return 'image/jpeg';
    }
  }
}
