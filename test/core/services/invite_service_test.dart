import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rocis_tasks/core/services/invite_service.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

class _Metadata implements UserMetadata {
  _Metadata(this.creationTime);
  @override
  final DateTime? creationTime;
  @override
  DateTime? get lastSignInTime => null;
}

void main() {
  late _MockAuth auth;
  late _MockUser user;

  setUp(() {
    auth = _MockAuth();
    user = _MockUser();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.getIdToken()).thenAnswer((_) async => 'token');
  });

  test('claim errors from the server map to their messages', () {
    String body(String e) => jsonEncode({'error': e});
    expect(InviteService.resultFor(200, '{}'), InviteClaimResult.ok);
    expect(
      InviteService.resultFor(400, body('invalid_code')),
      InviteClaimResult.invalidCode,
    );
    expect(InviteService.resultFor(400, body('self')), InviteClaimResult.self);
    expect(
      InviteService.resultFor(400, body('already_claimed')),
      InviteClaimResult.alreadyClaimed,
    );
    expect(
      InviteService.resultFor(400, body('not_new')),
      InviteClaimResult.notNew,
    );
    expect(
      InviteService.resultFor(400, body('inviter_full')),
      InviteClaimResult.inviterFull,
    );
    expect(
      InviteService.resultFor(400, body('unverified')),
      InviteClaimResult.unverified,
    );
    expect(
      InviteService.resultFor(400, body('inviter_unverified')),
      InviteClaimResult.inviterUnverified,
    );
    expect(InviteService.resultFor(500, ''), InviteClaimResult.failed);
    expect(InviteService.resultFor(400, 'nope'), InviteClaimResult.failed);
  });

  test('a claim posts the code with the ID token', () async {
    late http.Request sent;
    final service = InviteService(
      auth: auth,
      client: MockClient((req) async {
        sent = req;
        return http.Response('{"referral_pro_until":"2027-01-01"}', 200);
      }),
    );
    expect(await service.claim('ABCD2345'), InviteClaimResult.ok);
    expect(sent.method, 'POST');
    expect(sent.headers['Authorization'], 'Bearer token');
    expect(jsonDecode(sent.body), {'action': 'claim', 'code': 'ABCD2345'});
  });

  test('my invite reads the code and the count; failures give null', () async {
    final ok = InviteService(
      auth: auth,
      client: MockClient(
        (_) async =>
            http.Response('{"code":"ABCD2345","invited":3,"max":12}', 200),
      ),
    );
    final info = await ok.myInvite();
    expect(info?.code, 'ABCD2345');
    expect(info?.invited, 3);
    expect(info?.max, 12);

    final down = InviteService(
      auth: auth,
      client: MockClient((_) async => http.Response('Error', 500)),
    );
    expect(await down.myInvite(), isNull);
  });

  test('signed out, nothing is sent', () async {
    when(() => auth.currentUser).thenReturn(null);
    var calls = 0;
    final service = InviteService(
      auth: auth,
      client: MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      }),
    );
    expect(await service.claim('ABCD2345'), InviteClaimResult.failed);
    expect(calls, 0);
  });

  test('only accounts from the last 7 days count as new', () {
    final now = DateTime(2026, 12, 1, 12);
    when(() => user.metadata).thenReturn(
      _Metadata(now.subtract(const Duration(days: 6))),
    );
    expect(InviteService.isNewAccount(user, now: now), isTrue);
    when(() => user.metadata).thenReturn(
      _Metadata(now.subtract(const Duration(days: 8))),
    );
    expect(InviteService.isNewAccount(user, now: now), isFalse);
    expect(InviteService.isNewAccount(null, now: now), isFalse);
  });

  test('invite links carry the code', () {
    final link = Uri.parse(InviteService.linkFor('ABCD2345'));
    expect(InviteService.codeOf(link), 'ABCD2345');
    expect(
      InviteService.codeOf(Uri.parse('https://tasks.rocisapps.com/share?id=x')),
      isNull,
    );
  });
}
