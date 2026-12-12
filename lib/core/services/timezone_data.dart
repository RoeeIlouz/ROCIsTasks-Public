import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:rocis_tasks/core/services/timezone_aliases.dart';

/// Loads the time zone database.
///
/// Uses `latest.dart` (also bundled by device_calendar) instead of
/// `latest_all.dart`, which would add about 1.4 MB to the web build, then
/// registers the legacy names only `latest_all` has (`Asia/Calcutta`, `UTC`,
/// `US/Eastern`, ...) as aliases of the identical zones. Browsers and devices
/// still report some of those names, and saved settings may hold them, so
/// every name that worked before still resolves to the same times.
///
/// Call this instead of `initializeTimeZones()`. It resets the database (and
/// `tz.local` to UTC), so callers set the local location afterwards.
void initializeTimeZoneData() {
  tz_data.initializeTimeZones();
  final db = tz.timeZoneDatabase;
  kTimezoneAliases.forEach((alias, target) {
    if (db.locations.containsKey(alias)) return;
    final loc = db.locations[target];
    if (loc == null) return;
    db.add(tz.Location(alias, loc.transitionAt, loc.transitionZone, loc.zones));
  });
}

/// Loads the database only if nothing has yet, leaving `tz.local` alone when
/// it is already set. For services that may run before AppInitializer.
void ensureTimeZoneData() {
  if (!tz.timeZoneDatabase.isInitialized) initializeTimeZoneData();
}
