import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/l10n/l10n_helper.dart';

void main() {
  test(
    'appLocalizationsDelegate returns SynchronousFuture for en and preloaded locales',
    () async {
      final enFuture = appLocalizationsDelegate.load(const Locale('en'));
      expect(enFuture, isA<SynchronousFuture<AppLocalizations>>());

      await ensureLocaleLoaded(const Locale('he'));
      final heFuture = appLocalizationsDelegate.load(const Locale('he'));
      expect(heFuture, isA<SynchronousFuture<AppLocalizations>>());
    },
  );

  testWidgets(
    'swapping loading MaterialApp to MaterialApp.router paints on the very first frame with appLocalizationsDelegate',
    (tester) async {
      Future<void> pumpTransition({
        required LocalizationsDelegate<AppLocalizations> delegate,
        required ValueNotifier<bool> ready,
        required Locale locale,
      }) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const Scaffold(body: Text('HOME_READY')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ValueListenableBuilder<bool>(
            valueListenable: ready,
            builder: (context, isReady, _) {
              if (!isReady) {
                return MaterialApp(
                  localizationsDelegates: [
                    delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: locale,
                  home: const Scaffold(body: Text('LOADING')),
                );
              }
              // Wrap in a distinct widget type (matching MultiProvider -> MyApp
              // in lib/main.dart) so Flutter unmounts the waiting MaterialApp
              // and mounts a fresh MaterialApp.router + Localizations state.
              return Builder(
                builder: (_) => MaterialApp.router(
                  localizationsDelegates: [
                    delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: locale,
                  routerConfig: router,
                  builder: (context, child) => ColoredBox(
                    key: const ValueKey('router_bg'),
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              );
            },
          ),
        );
        // Allow deferred library loading (when using raw AppLocalizations.delegate)
        // to complete so the loading screen has rendered its first frame.
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
        expect(find.text('LOADING'), findsOneWidget);
      }

      // 1. Reproduce the bug with the generated deferred AppLocalizations.delegate:
      // even after the deferred library is already loaded, mounting the second
      // MaterialApp.router gets an async Future from loadLibrary().then(...),
      // so Localizations builds SizedBox.shrink() above MaterialApp.builder on
      // the transition frame (LOADING is gone, yet nothing paints).
      final rawReady = ValueNotifier<bool>(false);
      addTearDown(rawReady.dispose);
      await pumpTransition(
        delegate: AppLocalizations.delegate,
        ready: rawReady,
        locale: const Locale('en'),
      );
      rawReady.value = true;
      await tester.pump();
      expect(find.text('LOADING'), findsNothing);
      expect(find.byKey(const ValueKey('router_bg')), findsNothing);
      expect(find.text('HOME_READY'), findsNothing);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('HOME_READY'), findsOneWidget);

      // 2. Verify the fix with appLocalizationsDelegate: for both English and
      // a preloaded non-English locale, the very first transition frame paints
      // MaterialApp.builder and the Home route immediately (zero blank frames).
      await tester.runAsync(() => ensureLocaleLoaded(const Locale('he')));
      for (final locale in const [Locale('en'), Locale('he')]) {
        final fixedReady = ValueNotifier<bool>(false);
        addTearDown(fixedReady.dispose);
        await pumpTransition(
          delegate: appLocalizationsDelegate,
          ready: fixedReady,
          locale: locale,
        );
        fixedReady.value = true;
        await tester.pump();
        expect(find.text('LOADING'), findsNothing);
        expect(
          find.byKey(const ValueKey('router_bg')),
          findsOneWidget,
          reason: 'Expected MaterialApp.builder on first frame for $locale',
        );
        expect(
          find.text('HOME_READY'),
          findsOneWidget,
          reason: 'Expected Home route on first frame for $locale',
        );
      }
    },
  );
}
