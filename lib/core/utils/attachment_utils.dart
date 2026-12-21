import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/widgets/pdf_viewer_screen.dart';

/// Utility for parsing, previewing, and opening task file attachments.
class AttachmentUtils {
  /// Extract filename from both Unix and Windows file paths.
  static String getFilename(String path) {
    if (path.isEmpty) return '';
    return path.replaceAll('\\', '/').split('/').last;
  }

  /// Get relevant Material icon for attachment file extension.
  static IconData getFileIcon(String path) {
    final filename = getFilename(path);
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'bmp':
        return Icons.image_rounded;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_rounded;
      case 'mp3':
      case 'wav':
      case 'm4a':
        return Icons.audiotrack_rounded;
      case 'mp4':
      case 'mov':
      case 'avi':
        return Icons.videocam_rounded;
      case 'txt':
      case 'log':
      case 'md':
        return Icons.article_rounded;
      default:
        return Icons.attach_file_rounded;
    }
  }

  /// Check if file extension is a supported image format.
  static bool isImageFile(String path) {
    final filename = getFilename(path);
    final ext = filename.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'].contains(ext);
  }

  /// Check if the attachment is a PDF, by extension.
  static bool isPdfFile(String path) {
    return getFilename(path).toLowerCase().endsWith('.pdf');
  }

  /// Open or preview attachment file.
  static Future<void> openAttachment(BuildContext context, String path) async {
    if (path.trim().isEmpty) return;
    final filename = getFilename(path);
    final isWebUrl = path.startsWith('http://') || path.startsWith('https://');

    if (isImageFile(path)) {
      if (isWebUrl) {
        _showImagePreviewDialog(context, filename, Image.network(path));
        return;
      } else if (!kIsWeb) {
        final file = File(path);
        if (file.existsSync()) {
          _showImagePreviewDialog(
            context,
            filename,
            Image.file(file),
            localPath: path,
          );
          return;
        }
      } else {
        _showImagePreviewDialog(context, filename, Image.network(path));
        return;
      }
    }

    if (isPdfFile(path)) {
      if (isWebUrl) {
        final uri = Uri.parse(path);
        _showPdfViewer(
          context,
          PdfViewerScreen.uri(
            title: filename,
            uri: uri,
            onOpenExternally: () => _launchExternally(context, uri, filename),
          ),
        );
        return;
      } else if (!kIsWeb && File(path).existsSync()) {
        _showPdfViewer(
          context,
          PdfViewerScreen.file(
            title: filename,
            path: path,
            onOpenExternally: () =>
                _launchExternally(context, Uri.file(path), filename),
          ),
        );
        return;
      }
      // Missing local file or local path on web: fall through to the
      // existing error handling below.
    }

    // For non-images or remote files
    if (isWebUrl) {
      final uri = Uri.parse(path);
      try {
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          await launchUrl(uri, mode: LaunchMode.platformDefault);
        }
      } catch (e) {
        if (context.mounted) {
          _showErrorSnackBar(
            context,
            AppLocalizations.of(context)!.couldNotOpenUrl(filename),
          );
        }
      }
      return;
    }

    if (!kIsWeb) {
      final file = File(path);
      if (!file.existsSync()) {
        _showErrorSnackBar(
          context,
          AppLocalizations.of(context)!.fileNotFound(filename),
        );
        return;
      }

      await _launchExternally(context, Uri.file(path), filename);
    } else {
      _showErrorSnackBar(
        context,
        AppLocalizations.of(context)!.cannotOpenLocalFileOnWeb,
      );
    }
  }

  /// Open an attachment that only exists in memory (downloaded from the cloud
  /// rather than stored on this device). Images preview in a zoomable dialog
  /// and PDFs open in the in-app viewer; anything else goes to the system
  /// share sheet so another app can open it.
  static Future<void> openBytes(
    BuildContext context, {
    required String name,
    required String mime,
    required Uint8List bytes,
  }) async {
    if (mime.startsWith('image/')) {
      _showImagePreviewDialog(context, name, Image.memory(bytes));
      return;
    }
    if (mime == 'application/pdf' || isPdfFile(name)) {
      _showPdfViewer(
        context,
        PdfViewerScreen.data(
          title: name,
          data: bytes,
          onOpenExternally: () => _shareBytes(name, mime, bytes),
        ),
      );
      return;
    }
    await _shareBytes(name, mime, bytes);
  }

  static Future<void> _shareBytes(
    String name,
    String mime,
    Uint8List bytes,
  ) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mime)],
        fileNameOverrides: [name],
        title: name,
      ),
    );
  }

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static void _showPdfViewer(BuildContext context, PdfViewerScreen screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  /// Hand a file or link to another app. On Android and iOS a local file goes
  /// through the share sheet: Android 7+ refuses to pass `file://` URIs to
  /// other apps, so launching one always fails there.
  static Future<void> _launchExternally(
    BuildContext context,
    Uri uri,
    String filename,
  ) async {
    if (uri.isScheme('file') && _isMobile) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(uri.toFilePath())], title: filename),
      );
      return;
    }
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!launched) {
      try {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {}
    }
    if (!launched && context.mounted) {
      _showErrorSnackBar(
        context,
        AppLocalizations.of(context)!.noAppToOpen(filename),
      );
    }
  }

  static void _showImagePreviewDialog(
    BuildContext context,
    String filename,
    Widget imageWidget, {
    String? localPath,
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          constraints: const BoxConstraints(maxHeight: 550, maxWidth: 500),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      filename,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (localPath != null)
                    IconButton(
                      icon: const Icon(Icons.open_in_new_rounded, size: 20),
                      tooltip: AppLocalizations.of(context)!.openExternally,
                      onPressed: () => _launchExternally(
                        context,
                        Uri.file(localPath),
                        filename,
                      ),
                    ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(dialogContext),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: imageWidget,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showErrorSnackBar(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit()),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
