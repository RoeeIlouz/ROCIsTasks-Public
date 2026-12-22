import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'app_localizations.dart';
import 'app_localizations_en.dart'; // Eager import for fallback

final Map<String, AppLocalizations> _loadedLocalizations =
    <String, AppLocalizations>{'en': AppLocalizationsEn()};

AppLocalizations _currentLocalizations = _loadedLocalizations['en']!;

/// The active localized strings instance. Defaults to English until loaded.
AppLocalizations get currentLocalizations => _currentLocalizations;

/// A [LocalizationsDelegate] that returns a [SynchronousFuture] for locales
/// already loaded via [ensureLocaleLoaded] or a previous [load] call.
///
/// With `use-deferred-loading: true` in `l10n.yaml`, the generated
/// [AppLocalizations.delegate] always returns an async [Future] (even after the
/// deferred library is already loaded). Mounting a new [MaterialApp] after the
/// first frame has been sent (e.g. swapping the startup loading screen for
/// `MaterialApp.router`) causes Flutter's `Localizations` widget to build
/// `SizedBox.shrink()` above `MaterialApp.builder` until that future resolves,
/// flashing black frames because `deferFirstFrame` is a no-op once a frame has
/// been sent. Returning a [SynchronousFuture] for cached locales avoids that
/// empty frame completely.
const LocalizationsDelegate<AppLocalizations> appLocalizationsDelegate =
    _CachingAppLocalizationsDelegate();

class _CachingAppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _CachingAppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final cached = _loadedLocalizations[locale.languageCode];
    if (cached != null) {
      return SynchronousFuture<AppLocalizations>(cached);
    }
    return AppLocalizations.delegate.load(locale).then((loaded) {
      _loadedLocalizations[locale.languageCode] = loaded;
      return loaded;
    });
  }

  @override
  bool shouldReload(_CachingAppLocalizationsDelegate old) => false;
}

/// Safely returns the corresponding [AppLocalizations] instance for the given [Locale].
/// Returns the active loaded locale if it matches, otherwise falls back to English.
AppLocalizations getSafeAppLocalizations(Locale locale) {
  final cached = _loadedLocalizations[locale.languageCode];
  if (cached != null) {
    return cached;
  }
  if (_currentLocalizations.localeName == locale.languageCode) {
    return _currentLocalizations;
  }
  return _loadedLocalizations['en']!;
}

/// Asynchronously load the localizations for the given locale.
Future<void> ensureLocaleLoaded(Locale locale) async {
  final cached = _loadedLocalizations[locale.languageCode];
  if (cached != null) {
    _currentLocalizations = cached;
    return;
  }
  try {
    final loaded = await lookupAppLocalizations(locale);
    _loadedLocalizations[locale.languageCode] = loaded;
    _currentLocalizations = loaded;
  } catch (e) {
    // Fail-safe default
    _currentLocalizations = _loadedLocalizations['en']!;
  }
}

/// Helper to get the best supported locale from a system/device locale.
Locale getBestSupportedLocale(Locale deviceLocale) {
  const supportedLanguageCodes = {'ar', 'en', 'es', 'he', 'sv', 'de', 'fr', 'hi'};
  if (supportedLanguageCodes.contains(deviceLocale.languageCode)) {
    return Locale(deviceLocale.languageCode);
  }
  return const Locale('en');
}
