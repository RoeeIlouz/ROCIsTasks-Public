import 'package:flutter/foundation.dart' hide Category;
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:url_launcher/url_launcher.dart';

class ScheduleBridgeService {
  static const String scheduleUriScheme = 'rocisschedule://';
  static const String scheduleWebUrl = 'https://schedule.rocisapps.com';

  /// Check whether ROCIs Schedule app is installed on the device.
  static Future<bool> isScheduleInstalled() async {
    try {
      final uri = Uri.parse(scheduleUriScheme);
      return await canLaunchUrl(uri);
    } catch (e) {
      debugPrint('ScheduleBridgeService: Error checking installed state: $e');
      return false;
    }
  }

  /// Launch ROCIs Schedule app, or fall back to web URL.
  static Future<bool> openScheduleApp() async {
    try {
      final nativeUri = Uri.parse(scheduleUriScheme);
      if (await canLaunchUrl(nativeUri)) {
        return await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
      }

      final webUri = Uri.parse(scheduleWebUrl);
      if (await canLaunchUrl(webUri)) {
        return await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
      return false;
    } catch (e) {
      debugPrint('ScheduleBridgeService: Error launching ROCIs Schedule: $e');
      return false;
    }
  }

  /// Deep link to a specific timetable event in ROCIs Schedule, opened on
  /// [day] (the session's date, for a class that meets every week).
  static Future<bool> openScheduleEvent({
    required String eventId,
    DateTime? day,
  }) async {
    try {
      final uri = eventUri(eventId: eventId, day: day);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return await openScheduleApp();
    } catch (e) {
      debugPrint('ScheduleBridgeService: Error launching event deep link: $e');
      return await openScheduleApp();
    }
  }

  /// `rocisschedule://event?id=<id>&date=<yyyy-mm-dd>`
  @visibleForTesting
  static Uri eventUri({required String eventId, DateTime? day}) => Uri(
    scheme: 'rocisschedule',
    host: 'event',
    queryParameters: {
      'id': eventId,
      if (day != null)
        'date':
            '${day.year.toString().padLeft(4, '0')}-'
            '${day.month.toString().padLeft(2, '0')}-'
            '${day.day.toString().padLeft(2, '0')}',
    },
  );

  /// The category named like [courseName] (case and spacing ignored), so a
  /// task sent from a course lands in that course's category.
  static String? categoryIdForCourse(
    List<Category> categories,
    String? courseName,
  ) {
    final wanted = _normalizeName(courseName);
    if (wanted.isEmpty) return null;
    for (final c in categories) {
      if (_normalizeName(c.name) == wanted) return c.id;
    }
    return null;
  }

  static String _normalizeName(String? name) =>
      (name ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}
