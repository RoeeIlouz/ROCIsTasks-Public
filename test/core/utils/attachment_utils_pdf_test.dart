import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rocis_tasks/core/utils/attachment_utils.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/l10n/app_localizations_en.dart';
import 'package:rocis_tasks/shared/ui/widgets/pdf_viewer_screen.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('AttachmentUtils.isPdfFile', () {
    test('matches .pdf case-insensitively on Unix and Windows paths', () {
      expect(AttachmentUtils.isPdfFile('/docs/brief.pdf'), isTrue);
      expect(AttachmentUtils.isPdfFile(r'C:\docs\BRIEF.PDF'), isTrue);
      expect(
        AttachmentUtils.isPdfFile('https://example.com/a/syllabus.Pdf'),
        isTrue,
      );
    });

    test('rejects other files', () {
      expect(AttachmentUtils.isPdfFile('/docs/brief.docx'), isFalse);
      expect(AttachmentUtils.isPdfFile('/images/photo.png'), isFalse);
      expect(AttachmentUtils.isPdfFile('/docs/pdf'), isFalse);
      expect(AttachmentUtils.isPdfFile(''), isFalse);
    });
  });

  testWidgets('localized page indicator and error strings exist', (
    tester,
  ) async {
    final l10n = AppLocalizationsEn();
    expect(l10n.pdfPageIndicator(2, 7), 'Page 2 of 7');
    expect(l10n.pdfCouldNotDisplay, isNotEmpty);
  });

  testWidgets('openBytes routes a PDF to the in-app viewer', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_EnDelegate()],
        home: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox();
          },
        ),
      ),
    );

    // Not a real PDF: the viewer shows its error view, which is fine here;
    // the test only checks routing.
    AttachmentUtils.openBytes(
      captured,
      name: 'syllabus.pdf',
      mime: 'application/pdf',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PdfViewerScreen), findsOneWidget);
    expect(find.text('syllabus.pdf'), findsOneWidget);
  });
}

class _EnDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _EnDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizationsEn());

  @override
  bool shouldReload(_EnDelegate old) => false;
}
