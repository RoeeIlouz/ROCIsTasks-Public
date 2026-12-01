import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:home_widget/home_widget.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart' show showModalBottomSheet;
import 'package:rocis_tasks/core/config/app_config.dart';
import 'package:rocis_tasks/core/config/app_secrets.dart';
import 'package:rocis_tasks/core/config/router.dart';
import 'package:rocis_tasks/core/services/analytics_service.dart';
import 'package:rocis_tasks/core/services/error_handling_service.dart';
import 'package:rocis_tasks/core/services/logger_service.dart' hide LogLevel;
import 'package:rocis_tasks/features/premium/presentation/screens/paywall_screen.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

/// Where a paywall was opened from. Logged with every paywall event, and passed
/// to RevenueCat paywalls as `{{ custom.feature }}` (the localized feature name).
enum PaywallSource {
  settings,
  premiumScreen,
  widget,
  categoryLimit,
  privateCategory,
  glassmorphism,
  accentColor,
  attachments,
  recurrence,
  subtasks,
  subtaskReminders;

  String featureLabel(AppLocalizations l10n) => switch (this) {
    categoryLimit => l10n.unlimitedCategories,
    privateCategory => l10n.privateCategory,
    glassmorphism => l10n.glassmorphismEffects,
    accentColor => l10n.accentColor,
    attachments => l10n.attachments,
    recurrence => l10n.recurringTasks,
    subtasks || subtaskReminders => l10n.subtasksAndChecklists,
    widget => l10n.premiumWidgets,
    settings || premiumScreen => l10n.rocisTasksPro,
  };
}

class SubscriptionService extends ChangeNotifier {
  final ErrorHandlingService _errorHandlingService;

  bool _isPremium = false;
  bool _isInitialized = false;
  bool _isConfigured = false;
  String? _configurationError;
  String? _syncedAuthUserId;
  StreamSubscription<DocumentSnapshot>? _webSubscriptionListener;

  // Track sources separately for cross-platform synchronization
  bool _firestorePremium = false;
  bool _revenueCatPremium = false;

  /// End of Pro earned through invites (users/{uid}.referral_pro_until,
  /// written only by the invite function).
  DateTime? _referralProUntil;
  Timer? _referralExpiry;

  DateTime? get referralProUntil => _referralProUntil;
  bool get _referralPremium =>
      _referralProUntil != null && DateTime.now().isBefore(_referralProUntil!);

  /// Store-screenshot builds only (`--dart-define=SCREENSHOT_PREMIUM=true`);
  /// a compile-time constant, so release builds can't enable it.
  static const _screenshotPremium = bool.fromEnvironment('SCREENSHOT_PREMIUM');

  bool get isPremium => _isPremium || _screenshotPremium;
  bool get isInitialized => _isInitialized;
  String? get configurationError => _configurationError;

  SubscriptionService(this._errorHandlingService);

  Future<void> init() async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        _firestorePremium = prefs.getBool('web_is_premium') ?? false;
        _isPremium = _firestorePremium;
        _isInitialized = true;
        notifyListeners();
        return;
      }

      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);

      String? apiKey;
      if (Platform.isAndroid) {
        final fromDefine = const String.fromEnvironment(
          'REVENUECAT_API_KEY_ANDROID',
        );
        if (fromDefine.isNotEmpty) {
          apiKey = fromDefine;
        } else if (AppSecrets.revenueCatApiKeyAndroid.isNotEmpty) {
          apiKey = AppSecrets.revenueCatApiKeyAndroid;
        }
      } else if (Platform.isIOS) {
        final fromDefine = const String.fromEnvironment(
          'REVENUECAT_API_KEY_IOS',
        );
        if (fromDefine.isNotEmpty) {
          apiKey = fromDefine;
        } else if (AppSecrets.revenueCatApiKeyIos.isNotEmpty) {
          apiKey = AppSecrets.revenueCatApiKeyIos;
        }
      }

      if (apiKey == null && dotenv.isInitialized) {
        if (Platform.isAndroid) {
          apiKey = dotenv.env['REVENUECAT_API_KEY_ANDROID'];
        } else if (Platform.isIOS) {
          apiKey = dotenv.env['REVENUECAT_API_KEY_IOS'];
        }
      }

      if (apiKey == null || apiKey.isEmpty) {
        _configurationError =
            'Subscriptions are not configured. RevenueCat API key missing.';
        if (AppConfig.isProduction) {
          AppLogger.critical(_configurationError!, tag: 'Subscription');
        } else {
          AppLogger.warning(_configurationError!, tag: 'Subscription');
        }
        _isInitialized = true;
        notifyListeners();
        return;
      }

      PurchasesConfiguration configuration = PurchasesConfiguration(apiKey);
      await Purchases.configure(configuration);
      _isConfigured = true;

      // Check subscription status non-blockingly so startup is instant
      unawaited(_checkSubscriptionStatus());

      Purchases.addCustomerInfoUpdateListener(_updateCustomerStatus);

      _configurationError = null;
      _isInitialized = true;
      try {
        HomeWidget.saveWidgetData<bool>('is_premium', _isPremium);
      } catch (_) {}
      notifyListeners();
    } catch (e, s) {
      _errorHandlingService.logError(
        e,
        s,
        reason: 'Initializing SubscriptionService',
      );
      // Even if init fails, we mark as initialized so app doesn't hang,
      // but premium will be false.
      _configurationError ??= 'Subscriptions failed to initialize.';
      _isInitialized = true;
      try {
        HomeWidget.saveWidgetData<bool>('is_premium', false);
      } catch (_) {}
      notifyListeners();
    }
  }

  Future<void> syncWithAuthUserId(String? authUserId) async {
    final normalized = authUserId?.trim();
    if (_syncedAuthUserId == normalized) return;
    _syncedAuthUserId = normalized;

    await _webSubscriptionListener?.cancel();
    _firestorePremium = false;
    _referralProUntil = null;
    _referralExpiry?.cancel();
    _serverSyncedRevenueCat = null;

    if (normalized == null || normalized.isEmpty) {
      _isPremium = false;
      _revenueCatPremium = false;
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('web_is_premium');
      }
      if (!kIsWeb && _isConfigured) {
        try {
          final customerInfo = await Purchases.logOut();
          _updateCustomerStatus(customerInfo);
        } catch (e) {
          // Ignore logout errors
        }
      }
      _updatePremiumState();
      return;
    }

    // Start listening to Firestore (cross-platform)
    _webSubscriptionListener = FirebaseFirestore.instance
        .collection('users')
        .doc(normalized)
        .snapshots()
        .listen((snapshot) async {
          final data = snapshot.data();
          final cloudPremium = data?['is_premium'] == true;
          _setReferralProUntil(data?['referral_pro_until']);
          if (_firestorePremium != cloudPremium) {
            _firestorePremium = cloudPremium;
            if (kIsWeb) {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('web_is_premium', cloudPremium);
            }
            _updatePremiumState();
          }
        });

    if (!kIsWeb && _isConfigured) {
      try {
        final result = await Purchases.logIn(normalized);
        _updateCustomerStatus(result.customerInfo);
      } catch (e, s) {
        _errorHandlingService.logError(
          e,
          s,
          reason: 'Syncing subscription user id',
        );
        await _checkSubscriptionStatus();
      }
    }
  }

  @override
  void dispose() {
    _webSubscriptionListener?.cancel();
    _referralExpiry?.cancel();
    if (!kIsWeb) {
      Purchases.removeCustomerInfoUpdateListener(_updateCustomerStatus);
    }
    super.dispose();
  }

  Future<void> _checkSubscriptionStatus() async {
    try {
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      _updateCustomerStatus(customerInfo);
    } catch (e, s) {
      _errorHandlingService.logError(
        e,
        s,
        reason: 'Checking subscription status',
      );
    }
  }

  void _setReferralProUntil(Object? raw) {
    final until = raw is Timestamp ? raw.toDate() : null;
    if (until == _referralProUntil) return;
    _referralProUntil = until;
    _referralExpiry?.cancel();
    final left = until?.difference(DateTime.now());
    if (left != null && !left.isNegative) {
      // Turn Pro off when the reward ends while the app is open.
      _referralExpiry = Timer(
        left + const Duration(seconds: 1),
        _updatePremiumState,
      );
    }
    _updatePremiumState();
  }

  void _updatePremiumState() {
    final newPremium =
        _screenshotPremium ||
        _revenueCatPremium ||
        _firestorePremium ||
        _referralPremium;
    if (_isPremium != newPremium) {
      _isPremium = newPremium;
      notifyListeners();

      // Sync to HomeWidget
      try {
        HomeWidget.saveWidgetData<bool>('is_premium', _isPremium);
        final providers = [
          ('TaskWidgetProvider', 'TaskWidget'),
          ('FullCalendarWidgetProvider', 'FullCalendarWidget'),
          ('WeekViewWidgetProvider', 'WeekViewWidget'),
          ('MonthAgendaWidgetProvider', 'MonthAgendaWidget'),
          ('TimelineAgendaWidgetProvider', 'TimelineAgendaWidget'),
          ('QuickActionWidgetProvider', 'QuickActionWidget'),
          ('UpNextWidgetProvider', 'UpNextWidget'),
        ];
        for (final p in providers) {
          HomeWidget.updateWidget(name: p.$1, iOSName: p.$2);
        }
      } catch (e) {
        // Ignore widget update errors
      }
    }
  }

  /// RevenueCat state the server was last asked to record for this user.
  bool? _serverSyncedRevenueCat;

  /// Asks the server to re-read this user's RevenueCat entitlement and update
  /// Firestore (clients can't write premium fields), so web and the widgets
  /// follow mobile purchases. The Firestore listener picks up the result.
  Future<void> _syncPremiumToServer() async {
    if (_serverSyncedRevenueCat == _revenueCatPremium) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != _syncedAuthUserId) return;
    _serverSyncedRevenueCat = _revenueCatPremium;
    try {
      final token = await user.getIdToken();
      final response = await http
          .post(
            Uri.parse(AppConfig.syncPremiumUrl),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      _serverSyncedRevenueCat = null; // Retry on the next status update.
      AppLogger.warning(
        'Failed to sync premium status to the server: $e',
        tag: 'Subscription',
      );
    }
  }

  Future<void> _updateCustomerStatus(CustomerInfo customerInfo) async {
    // Check for "premium" entitlement.
    // Make sure to match this entitlement identifier in RevenueCat dashboard.
    const entitlementId = AppConfig.entitlementId;

    final wasPremium = _isPremium;
    _revenueCatPremium =
        customerInfo.entitlements.all[entitlementId]?.isActive ?? false;

    _updatePremiumState();

    // Always log entitlement data for debugging
    final activeEntitlements = customerInfo.entitlements.active.keys.join(', ');
    final allEntitlements = customerInfo.entitlements.all.keys.join(', ');
    AppLogger.info(
      'Customer status update: isPremium=$_isPremium (RevenueCat=$_revenueCatPremium, Firestore=$_firestorePremium), activeEntitlements=[$activeEntitlements], allEntitlements=[$allEntitlements]',
      tag: 'Subscription',
    );

    if (wasPremium != _isPremium) {
      AppLogger.info(
        'Premium status changed: $_isPremium (Entitlement: $entitlementId)',
        tag: 'Subscription',
      );

      if (!_isPremium) {
        final activeEntitlements = customerInfo.entitlements.active.keys.join(
          ', ',
        );
        final allEntitlements = customerInfo.entitlements.all.keys.join(', ');
        AppLogger.warning(
          'Premium status is false. Active entitlements: [$activeEntitlements]. All available entitlements: [$allEntitlements]',
          tag: 'Subscription',
        );
      }
    }

    if (_syncedAuthUserId != null) {
      unawaited(_syncPremiumToServer());
    }
  }

  Future<void> restorePurchases() async {
    if (kIsWeb) return;
    if (!_isConfigured) return;
    try {
      CustomerInfo customerInfo = await Purchases.restorePurchases();
      _updateCustomerStatus(customerInfo);
    } catch (e, s) {
      if (e is PlatformException &&
          e.code ==
              PurchasesErrorCode.receiptAlreadyInUseError.index.toString()) {
        return;
      }
      _errorHandlingService.logError(e, s, reason: 'Restoring purchases');
      rethrow; // Let UI handle error display
    }
  }

  /// Shows the app's plan picker ([PaywallScreen]) on every platform: Google
  /// Play purchases through RevenueCat on Android, Lemon Squeezy checkout on
  /// web. [source] is logged and names the feature on the sheet. Returns true
  /// if the user has Pro afterwards.
  Future<bool> showPaywall({
    PaywallSource source = PaywallSource.settings,
  }) async {
    if (_isPremium) return true;
    final context = AppRouter.navigatorKey.currentContext;
    if (context == null) return false;

    final analytics = AnalyticsService();
    unawaited(analytics.logPaywallShown(source: source.name));
    final purchased =
        await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (context) => PaywallScreen(source: source),
        ) ??
        false;
    unawaited(
      analytics.logPaywallResult(
        source: source.name,
        result: purchased ? 'purchased' : 'closed',
      ),
    );
    if (purchased && !kIsWeb && _isConfigured) {
      await _checkSubscriptionStatus();
    }
    return purchased || _isPremium;
  }

  /// Toggles premium status specifically for the web platform.
  Future<void> toggleWebPremium(bool value) async {
    if (!kIsWeb) return;
    _firestorePremium = value;
    _updatePremiumState();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('web_is_premium', value);
  }

  /// Fetches the current offerings from RevenueCat.
  Future<Offerings?> getOfferings() async {
    if (kIsWeb) return null;
    if (!_isConfigured) return null;
    try {
      return await Purchases.getOfferings();
    } catch (e, s) {
      _errorHandlingService.logError(e, s, reason: 'Fetching offerings');
      return null;
    }
  }

  /// Purchases a specific package.
  Future<bool> purchasePackage(Package package) async {
    if (kIsWeb) return false;
    if (!_isConfigured) return false;
    try {
      AppLogger.info(
        'Purchasing package: ${package.identifier}',
        tag: 'Subscription',
      );
      // In newer versions of purchases_flutter, purchasePackage returns CustomerInfo
      // If it returns PurchaseResult, we need to extract customerInfo
      final result = await Purchases.purchase(PurchaseParams.package(package));

      // Handle both cases if possible, but usually it's one or the other based on version
      // In some versions it's CustomerInfo, in others it's PurchaseResult
      // Based on the lint error, it's PurchaseResult
      _updateCustomerStatus(result.customerInfo);
      return _isPremium;
    } catch (e, s) {
      // Check if user cancelled
      if (e is PlatformException &&
          e.code ==
              PurchasesErrorCode.purchaseCancelledError.index.toString()) {
        AppLogger.info('Purchase cancelled by user', tag: 'Subscription');
        return false;
      }
      _errorHandlingService.logError(e, s, reason: 'Purchasing package');
      rethrow;
    }
  }

  /// Directs the user to the platform's subscription management page.
  /// Uses RevenueCat's modern Customer Center if available.
  Future<void> manageSubscription() async {
    try {
      if (kIsWeb) return;
      if (!_isConfigured) return;
      await RevenueCatUI.presentCustomerCenter();
    } catch (e) {
      AppLogger.warning(
        'Failed to present Customer Center, falling back to manual links: $e',
        tag: 'Subscription',
      );
      // Fallback to manual links if Customer Center fails
      try {
        String url = '';
        if (Platform.isAndroid) {
          url = 'https://play.google.com/store/account/subscriptions';
        } else if (Platform.isIOS) {
          url = 'https://apps.apple.com/account/subscriptions';
        }

        if (url.isNotEmpty) {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }
      } catch (e2, s2) {
        _errorHandlingService.logError(
          e2,
          s2,
          reason: 'Opening subscription management fallback',
        );
      }
    }
  }
}
