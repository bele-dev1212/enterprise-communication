import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

class FileService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  // ========== FILE UPLOAD ==========

  /// Upload file to Firebase Storage and return download URL
  Future<String> uploadFile({
    required File file,
    required String chatRoomId,
    required String userId,
  }) async {
    try {
      final fileName = path.basename(file.path);
      path.extension(fileName).toLowerCase();
      final storagePath =
          'chat_files/$chatRoomId/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      // Upload file
      final ref = _storage.ref().child(storagePath);
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask;

      // Get download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('File upload failed: $e');
    }
  }

  /// Get file size in human readable format
  String getFileSizeString(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1048576) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / 1048576).toStringAsFixed(1)} MB';
    }
  }

  /// Get file type from extension
  String getFileType(String fileName) {
    final extension = path.extension(fileName).toLowerCase();

    switch (extension) {
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.gif':
      case '.bmp':
      case '.webp':
        return 'image';
      case '.mp4':
      case '.mov':
      case '.avi':
      case '.wmv':
      case '.flv':
        return 'video';
      case '.mp3':
      case '.wav':
      case '.aac':
      case '.ogg':
      case '.flac':
        return 'audio';
      case '.pdf':
        return 'pdf';
      case '.doc':
      case '.docx':
        return 'word';
      case '.xls':
      case '.xlsx':
        return 'excel';
      case '.ppt':
      case '.pptx':
        return 'powerpoint';
      case '.zip':
      case '.rar':
      case '.7z':
        return 'archive';
      case '.txt':
        return 'text';
      default:
        return 'file';
    }
  }

  /// Get file icon based on file type
  String getFileIcon(String fileType) {
    switch (fileType) {
      case 'image':
        return '🖼️';
      case 'video':
        return '🎥';
      case 'audio':
        return '🎵';
      case 'pdf':
        return '📄';
      case 'word':
        return '📝';
      case 'excel':
        return '📊';
      case 'powerpoint':
        return '📑';
      case 'archive':
        return '📦';
      case 'text':
        return '📃';
      default:
        return '📎';
    }
  }

  // ========== IMAGE PICKING ==========

  /// Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to pick image: $e');
    }
  }

  /// Pick image from camera
  Future<File?> pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to capture image: $e');
    }
  }

  // ========== FILE MANAGEMENT ==========

  /// Download file to local storage
  Future<File> downloadFile(String url, String fileName) async {
    try {
      final ref = _storage.refFromURL(url);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');

      await ref.writeToFile(file);
      return file;
    } catch (e) {
      throw Exception('File download failed: $e');
    }
  }

  /// Get file info from URL
  Future<Map<String, dynamic>> getFileInfo(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      final metadata = await ref.getMetadata();

      return {
        'name': ref.name,
        'size': metadata.size,
        'contentType': metadata.contentType,
        'updated': metadata.updated,
      };
    } catch (e) {
      throw Exception('Failed to get file info: $e');
    }
  }

  /// Delete file from storage
  Future<void> deleteFile(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      throw Exception('File deletion failed: $e');
    }
  }

  // ========== FILE VALIDATION ==========

  /// Validate file size (max 50MB)
  bool validateFileSize(File file, [int maxSizeInBytes = 50 * 1024 * 1024]) {
    final size = file.lengthSync();
    return size <= maxSizeInBytes;
  }

  /// Get allowed file extensions
  List<String> getAllowedExtensions() {
    return [
      // Images
      '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp',
      // Documents
      '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt',
      // Archives
      '.zip', '.rar', '.7z',
      // Media
      '.mp4', '.mov', '.avi', '.wmv', '.mp3', '.wav', '.aac', '.ogg',
    ];
  }

  /// Check if file extension is allowed
  bool isFileExtensionAllowed(String fileName) {
    final extension = path.extension(fileName).toLowerCase();
    return getAllowedExtensions().contains(extension);
  }
}

// Helper to get temporary directory (you might need to import path_provider)

Future<Directory> getTemporaryDirectory() async {
  return await getTemporaryDirectory();
}
