import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:rocis_tasks/core/config/app_config.dart';

/// The signed-in user's invite code and how many friends used it.
class InviteInfo {
  const InviteInfo({
    required this.code,
    required this.invited,
    required this.max,
  });

  final String code;
  final int invited;
  final int max;
}

enum InviteClaimResult {
  ok,
  invalidCode,
  self,
  alreadyClaimed,
  notNew,
  inviterFull,
  unverified,
  inviterUnverified,
  failed,
}

/// Talks to the `invite` Cloud Function, which owns every rule: codes,
/// who may claim, and the month of Pro both people get.
class InviteService {
  InviteService({http.Client? client, FirebaseAuth? auth})
    : _client = client ?? http.Client(),
      _auth = auth;

  final http.Client _client;
  final FirebaseAuth? _auth;

  /// How long after sign-up an account may still claim a code (the server
  /// enforces the same window).
  static const Duration newAccountWindow = Duration(days: 7);

  /// Link that opens the invite screen with [code] filled in.
  static String linkFor(String code) =>
      'https://tasks.rocisapps.com/share?invite=$code';

  /// Play listing tagged so invite installs show in Play Console.
  static const String playUrl =
      'https://play.google.com/store/apps/details?id=com.rocisapps.tasks'
      '&referrer=utm_source%3Dinvite%26utm_medium%3Dshare';

  /// The invite code in a link, or null for any other link.
  static String? codeOf(Uri link) {
    final code = link.queryParameters['invite']?.trim();
    return code == null || code.isEmpty ? null : code;
  }

  /// Whether [user] signed up recently enough to claim a code.
  static bool isNewAccount(User? user, {DateTime? now}) {
    final created = user?.metadata.creationTime;
    if (created == null) return false;
    return (now ?? DateTime.now()).difference(created) <= newAccountWindow;
  }

  static InviteClaimResult resultFor(int status, String body) {
    if (status == 200) return InviteClaimResult.ok;
    if (status != 400) return InviteClaimResult.failed;
    Object? error;
    try {
      error = (jsonDecode(body) as Map)['error'];
    } catch (_) {}
    return switch (error) {
      'invalid_code' => InviteClaimResult.invalidCode,
      'self' => InviteClaimResult.self,
      'already_claimed' => InviteClaimResult.alreadyClaimed,
      'not_new' => InviteClaimResult.notNew,
      'inviter_full' => InviteClaimResult.inviterFull,
      'unverified' => InviteClaimResult.unverified,
      'inviter_unverified' => InviteClaimResult.inviterUnverified,
      _ => InviteClaimResult.failed,
    };
  }

  Future<http.Response?> _post(Map<String, Object?> body) async {
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) return null;
    final token = await user.getIdToken();
    return _client
        .post(
          Uri.parse(AppConfig.inviteUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
  }

  /// The caller's code (made on first use). Null when signed out or offline.
  Future<InviteInfo?> myInvite() async {
    try {
      final res = await _post({'action': 'code'});
      if (res == null || res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return InviteInfo(
        code: data['code'] as String,
        invited: (data['invited'] as num?)?.toInt() ?? 0,
        max: (data['max'] as num?)?.toInt() ?? 12,
      );
    } catch (_) {
      return null;
    }
  }

  Future<InviteClaimResult> claim(String code) async {
    try {
      final res = await _post({'action': 'claim', 'code': code});
      if (res == null) return InviteClaimResult.failed;
      return resultFor(res.statusCode, res.body);
    } catch (_) {
      return InviteClaimResult.failed;
    }
  }
}
