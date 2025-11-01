import 'package:flutter/material.dart';
import 'package:enterprise_communication_pro/models/message_model.dart';

class FileAttachment extends StatelessWidget {
  final Message message;
  final Function()? onDownload;
  final Function()? onPreview;

  const FileAttachment({
    super.key,
    required this.message,
    this.onDownload,
    this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    final fileType = _getFileType(message.fileName ?? '');
    final fileIcon = _getFileIcon(fileType);
    final fileSize = message.fileSize ?? 'Unknown size';

    return GestureDetector(
      onTap: onPreview ?? () => _handleFileTap(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            // File Icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getFileColor(fileType).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(fileIcon, style: const TextStyle(fontSize: 20)),
            ),

            const SizedBox(width: 12),

            // File Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.fileName ?? 'Unknown file',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_getFileTypeName(fileType)} • $fileSize',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),

            // Download Button
            if (onDownload != null)
              IconButton(
                onPressed: onDownload,
                icon: Icon(
                  Icons.download,
                  color: Colors.blue.shade600,
                  size: 20,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }

  void _handleFileTap(BuildContext context) {
    if (message.fileUrl == null) return;

    final fileType = _getFileType(message.fileName ?? '');

    switch (fileType) {
      case 'image':
        _showImagePreview(context);
        break;
      case 'pdf':
      case 'document':
        _showDocumentPreview(context);
        break;
      default:
        _showDownloadDialog(context);
    }
  }

  void _showImagePreview(BuildContext context) {
    if (message.fileUrl == null) return;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            // Image
            Center(
              child: Image.network(
                message.fileUrl!,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error, size: 48, color: Colors.red),
                        const SizedBox(height: 8),
                        Text(
                          'Failed to load image',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Close button
            Positioned(
              top: 40,
              right: 40,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDocumentPreview(BuildContext context) {
    // For PDF/document preview, you would integrate with a PDF viewer
    // For now, show a dialog with download option
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Document'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${message.fileName}'),
            Text('Size: ${message.fileSize}'),
            const SizedBox(height: 16),
            const Text('Would you like to download this file?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onDownload?.call();
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }

  void _showDownloadDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download File'),
        content: Text('Download "${message.fileName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onDownload?.call();
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }

  // Helper methods
  String _getFileType(String fileName) {
    final extension = fileName.toLowerCase();

    if (extension.endsWith('.pdf')) return 'pdf';
    if (extension.endsWith('.doc') || extension.endsWith('.docx'))
      return 'word';
    if (extension.endsWith('.xls') || extension.endsWith('.xlsx'))
      return 'excel';
    if (extension.endsWith('.ppt') || extension.endsWith('.pptx'))
      return 'powerpoint';
    if (extension.endsWith('.zip') || extension.endsWith('.rar'))
      return 'archive';
    if (extension.endsWith('.jpg') ||
        extension.endsWith('.jpeg') ||
        extension.endsWith('.png') ||
        extension.endsWith('.gif'))
      return 'image';
    if (extension.endsWith('.mp4') ||
        extension.endsWith('.mov') ||
        extension.endsWith('.avi'))
      return 'video';
    if (extension.endsWith('.mp3') ||
        extension.endsWith('.wav') ||
        extension.endsWith('.aac'))
      return 'audio';
    if (extension.endsWith('.txt')) return 'text';

    return 'file';
  }

  String _getFileIcon(String fileType) {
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

  Color _getFileColor(String fileType) {
    switch (fileType) {
      case 'image':
        return Colors.green;
      case 'video':
        return Colors.purple;
      case 'audio':
        return Colors.orange;
      case 'pdf':
        return Colors.red;
      case 'word':
        return Colors.blue;
      case 'excel':
        return Colors.green;
      case 'powerpoint':
        return Colors.orange;
      case 'archive':
        return Colors.brown;
      case 'text':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  String _getFileTypeName(String fileType) {
    switch (fileType) {
      case 'image':
        return 'Image';
      case 'video':
        return 'Video';
      case 'audio':
        return 'Audio';
      case 'pdf':
        return 'PDF';
      case 'word':
        return 'Word Document';
      case 'excel':
        return 'Excel Spreadsheet';
      case 'powerpoint':
        return 'PowerPoint';
      case 'archive':
        return 'Archive';
      case 'text':
        return 'Text File';
      default:
        return 'File';
    }
  }
}

// Image Preview Screen (optional enhancement)
class ImagePreviewScreen extends StatelessWidget {
  final String imageUrl;
  final String fileName;

  const ImagePreviewScreen({
    super.key,
    required this.imageUrl,
    required this.fileName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(fileName, style: const TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            onPressed: () {
              // TODO: Implement download/save functionality
            },
            icon: const Icon(Icons.download, color: Colors.white),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 3.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                      : null,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, size: 64, color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Failed to load image',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
