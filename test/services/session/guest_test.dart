import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grimoji/services/session/guest.dart';
import 'package:grimoji_shared/dto/auth.dart';
import 'package:hive/hive.dart';

import '../../mocks/auth_api.dart';

AuthTokenResp _tokens(String id, String refresh) => AuthTokenResp(
  playerId: id,
  accessToken: 'a-$refresh',
  refreshToken: refresh,
  expiresIn: 3600,
);

void main() {
  group('GuestSession', () {
    const guestKey = 'guest_session';
    late MockAuthApi auth;

    setUpAll(() async {
      final dir = await Directory.systemTemp.createTemp(guestKey);
      Hive.init(dir.path);
    });

    setUp(() async {
      auth = MockAuthApi();
      final box = await Hive.openBox(guestKey);
      await box.clear();
    });

    test('fresh install should create a guest and store its creds', () async {
      auth.guestResults.add(_tokens('p1', 'r1'));

      final session = await GuestSession.open(auth);

      expect(await session.sync(), isTrue);
      expect(session.playerId, 'p1');
      expect(auth.guestCalls, 1);
      expect(auth.refreshCalls, 0);
    });

    test('stored creds should refresh instead of making a new guest', () async {
      auth.guestResults.add(_tokens('p1', 'r1'));
      final first = await GuestSession.open(auth);
      await first.sync();

      auth.refreshResults.add(_tokens('p1', 'r3'));

      final second = await GuestSession.open(auth);
      await second.sync();

      expect(second.playerId, 'p1');
      expect(auth.guestCalls, 1);
      expect(auth.refreshCalls, 1);
    });

    test('rejected refresh should fall back to guest creation', () async {
      auth.guestResults.add(_tokens('p1', 'r1'));
      final first = await GuestSession.open(auth);
      await first.sync();

      auth.refreshResults.add(null);
      auth.guestResults.add(_tokens('p2', 'r2'));

      final second = await GuestSession.open(auth);
      await second.sync();

      expect(second.playerId, 'p2');
      expect(auth.guestCalls, 2);
      expect(auth.refreshCalls, 1);
    });

    test('reguest conflict should rotate the device id and rety', () async {
      auth.guestResults.addAll([null, _tokens('p1', 'r1')]);

      final before = Hive.box(guestKey).get('deviceid');

      final session = await GuestSession.open(auth);
      await session.sync();

      expect(session.playerId, 'p1');
      expect(Hive.box(guestKey).get('deviceId'), isNot(before));
      expect(auth.guestCalls, 2);
    });

    test('unreachable server should keep the cached session', () async {
      auth.guestResults.addAll([null, _tokens('p1', 'r1')]);

      final first = await GuestSession.open(auth);
      await first.sync();

      auth.refreshResults.add(null);
      auth.guestResults.addAll([null, null]);

      final offline = await GuestSession.open(auth);
      expect(await offline.sync(), isTrue);
      expect(offline.playerId, 'p1');
    });
  });
}
