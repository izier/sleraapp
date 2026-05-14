import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  StorageService(this._storage);
  final FirebaseStorage _storage;

  Future<String> uploadRecipeImage({
    required String userId,
    required String filePath,
  }) async {
    final xFile = XFile(filePath);
    final bytes = await xFile.readAsBytes();
    
    // Determine extension safely
    String extension = 'jpg';
    if (filePath.contains('.')) {
      extension = filePath.split('.').last.split('?').first.toLowerCase();
    }
    
    // Normalize common extensions
    if (extension == 'jpeg') extension = 'jpg';
    if (extension.length > 4 || extension.isEmpty) extension = 'jpg';

    final fileName = '${const Uuid().v4()}.$extension';
    final ref = _storage.ref().child('recipes/$userId/$fileName');

    final metadata = SettableMetadata(contentType: 'image/$extension');
    await ref.putData(bytes, metadata);
    
    return await ref.getDownloadURL();
  }

  Future<String> uploadAvatar({
    required String userId,
    required String filePath,
  }) async {
    final extension = filePath.split('.').last.split('?').first;
    final fileName = 'avatar.$extension';
    final ref = _storage.ref().child('avatars/$userId/$fileName');

    final xFile = XFile(filePath);
    final bytes = await xFile.readAsBytes();

    final metadata = SettableMetadata(contentType: 'image/$extension');
    await ref.putData(bytes, metadata);

    return await ref.getDownloadURL();
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(FirebaseStorage.instance);
});
