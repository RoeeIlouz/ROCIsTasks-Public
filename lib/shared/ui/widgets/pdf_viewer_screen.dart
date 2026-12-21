import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// Full-screen, in-app viewer for PDF attachments.
///
/// Build it with one of the named constructors, depending on where the PDF
/// lives: a file on this device, a web URL, or bytes already in memory (cloud
/// attachments). [onOpenExternally], when given, adds an app bar action that
/// hands the file to another app; the error view offers it too.
class PdfViewerScreen extends StatefulWidget {
  final String title;
  final String? filePath;
  final Uri? uri;
  final Uint8List? bytes;
  final VoidCallback? onOpenExternally;

  const PdfViewerScreen.file({
    super.key,
    required this.title,
    required String path,
    this.onOpenExternally,
  }) : filePath = path,
       uri = null,
       bytes = null;

  const PdfViewerScreen.uri({
    super.key,
    required this.title,
    required Uri this.uri,
    this.onOpenExternally,
  }) : filePath = null,
       bytes = null;

  const PdfViewerScreen.data({
    super.key,
    required this.title,
    required Uint8List data,
    this.onOpenExternally,
  }) : filePath = null,
       uri = null,
       bytes = data;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  int? _pageNumber;
  int? _pageCount;

  PdfViewerParams _params(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return PdfViewerParams(
      backgroundColor: scheme.surfaceContainerHighest,
      onViewerReady: (document, controller) {
        if (!mounted) return;
        setState(() {
          _pageCount = document.pages.length;
          _pageNumber ??= 1;
        });
      },
      onPageChanged: (page) {
        if (!mounted || page == null) return;
        setState(() => _pageNumber = page);
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        debugPrint('PdfViewerScreen: failed to load ${widget.title}: $error');
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 48,
                  color: scheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.pdfCouldNotDisplay,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 15),
                ),
                if (widget.onOpenExternally != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.onOpenExternally,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(l10n.openExternally),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildViewer(BuildContext context) {
    final params = _params(context);
    if (widget.bytes != null) {
      return PdfViewer.data(
        widget.bytes!,
        sourceName: widget.title,
        params: params,
      );
    }
    if (widget.uri != null) {
      return PdfViewer.uri(widget.uri!, params: params);
    }
    return PdfViewer.file(widget.filePath!, params: params);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final page = _pageNumber;
    final count = _pageCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          if (widget.onOpenExternally != null)
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded),
              tooltip: l10n.openExternally,
              onPressed: widget.onOpenExternally,
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildViewer(context)),
          if (page != null && count != null && count > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: GlassContainer(
                  tintColor: scheme.primary,
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Text(
                    l10n.pdfPageIndicator(page, count),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
