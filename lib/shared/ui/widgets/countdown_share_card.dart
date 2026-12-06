import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// Whole days from [now] to [target], by calendar date (0 = today).
int daysUntil(DateTime target, DateTime now) {
  final a = DateTime.utc(now.year, now.month, now.day);
  final b = DateTime.utc(target.year, target.month, target.day);
  return b.difference(a).inDays;
}

/// Labels for [CountdownShareCard], already localized by the caller so the
/// card stays free of any one app's l10n.
class CountdownLabels {
  const CountdownLabels({
    required this.daysUntil,
    required this.dayUntil,
    required this.today,
    required this.madeWith,
    required this.share,
    this.link = '',
  });

  final String daysUntil;
  final String dayUntil;
  final String today;
  final String madeWith;
  final String share;

  /// Where the app can be found, without the scheme (rocisapps.com/tasks).
  /// Printed under [madeWith] and sent with the image. Empty to leave out.
  final String link;
}

/// A story-sized (9:16) countdown image ("3 days until the move") that
/// people can post, with the app name at the bottom.
class CountdownShareCard extends StatelessWidget {
  const CountdownShareCard({
    super.key,
    required this.title,
    required this.dateLabel,
    required this.days,
    required this.color,
    required this.labels,
  });

  final String title;
  final String dateLabel;
  final int days;
  final Color color;
  final CountdownLabels labels;

  /// Shows the card in a dialog with a Share button that sends it as a PNG.
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String dateLabel,
    required DateTime date,
    required Color color,
    required CountdownLabels labels,
  }) {
    final boundary = GlobalKey();
    final days = daysUntil(date, DateTime.now());
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: GlassContainer(
          tintColor: color,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 240,
                child: RepaintBoundary(
                  key: boundary,
                  child: CountdownShareCard(
                    title: title,
                    dateLabel: dateLabel,
                    days: days,
                    color: color,
                    labels: labels,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(labels.share),
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  final png = await _capture(boundary);
                  if (png == null) return;
                  await SharePlus.instance.share(
                    ShareParams(
                      text: labels.link.isEmpty
                          ? null
                          : 'https://${labels.link}',
                      files: [
                        XFile.fromData(
                          png,
                          mimeType: 'image/png',
                          name: 'countdown.png',
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 240 logical px wide at 4.5x is 1080 x 1920, a story's size.
  static Future<Uint8List?> _capture(GlobalKey key) async {
    final object = key.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary) return null;
    final image = await object.toImage(pixelRatio: 4.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Color.alphaBlend(Colors.black.withValues(alpha: 0.45), color);
    const white = Colors.white;
    final caption = days == 0
        ? labels.today
        : (days == 1 ? labels.dayUntil : labels.daysUntil);
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, dark],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 18),
          child: Column(
            children: [
              const Spacer(flex: 2),
              if (days > 0)
                FittedBox(
                  child: Text(
                    '$days',
                    style: const TextStyle(
                      color: white,
                      fontSize: 96,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              Text(
                caption,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: white.withValues(alpha: 0.9),
                  fontSize: days > 0 ? 18 : 40,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                dateLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: white.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
              const Spacer(flex: 3),
              Text(
                labels.madeWith,
                style: TextStyle(
                  color: white.withValues(alpha: 0.75),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (labels.link.isNotEmpty)
                Text(
                  labels.link,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: white.withValues(alpha: 0.6),
                    fontSize: 10,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
