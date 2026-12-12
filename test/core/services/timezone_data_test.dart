import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/services/timezone_data.dart';
import 'package:timezone/data/latest_all.dart' as tz_all;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('knows every zone name latest_all knows, with the same times', () {
    tz_all.initializeTimeZones();
    final full = Map.of(tz.timeZoneDatabase.locations);

    initializeTimeZoneData();
    final ours = tz.timeZoneDatabase.locations;

    expect(ours.keys.toSet(), full.keys.toSet());

    final instants = [
      DateTime.utc(2000, 1, 1),
      DateTime.utc(2026, 3, 29, 12),
      DateTime.utc(2026, 7, 1),
      DateTime.utc(2030, 11, 3, 8),
    ];
    for (final name in full.keys) {
      for (final instant in instants) {
        expect(
          tz.TZDateTime.from(instant, ours[name]!).timeZoneOffset,
          tz.TZDateTime.from(instant, full[name]!).timeZoneOffset,
          reason: '$name at $instant',
        );
      }
    }
  });

  test('resolves legacy names browsers and devices report', () {
    initializeTimeZoneData();
    for (final name in ['Asia/Calcutta', 'UTC', 'US/Eastern', 'Europe/Kiev']) {
      expect(tz.getLocation(name).name, name);
    }
  });
}
