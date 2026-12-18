import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/native/rust_bridge.dart' as bridge;
import 'package:kgmusic/src/rust/frb_generated.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final native = _NativeSdk();
  setUpAll(() => RustLib.initMock(api: native));
  tearDownAll(RustLib.dispose);
  setUp(native.reset);

  for (final succeeds in [true, false]) {
    test(
      'login is not visible until local commit (succeeds: $succeeds)',
      () async {
        final storage = _FailingSessionStorage()..failWrite = !succeeds;
        final session = AccountSession();
        final sdk = KugouMusicSdk(storage, accountSession: session);
        addTearDown(session.dispose);
        addTearDown(sdk.close);

        final login = expectLater(
          sdk.loginBySms('mock-mobile', 'mock-code'),
          succeeds
              ? completion(isA<AuthSnapshot>().having((s) => s.userId, 'id', 9))
              : throwsA(isA<SessionPersistenceException>()),
        );
        await storage.writing.future;
        expect(session.userId, isNull);
        final browse = expectLater(
          sdk.ensureDeviceRegistered(),
          succeeds
              ? throwsA(isA<StaleSessionException>())
              : completion(
                  isA<AuthSnapshot>().having((s) => s.userId, 'id', null),
                ),
        );
        expect(native.events, ['new login']);

        storage.release.complete();
        await Future.wait([login, browse]);
        expect(session.userId, succeeds ? 9 : null);
        expect(native.authenticated, succeeds);
        expect(native.events, [
          'new login',
          if (!succeeds) ...['logout', 'guest request'],
        ]);
        expect(
          storage.persisted,
          succeeds ? 'new-test-session' : 'guest-test-session',
        );
      },
    );
  }

  test('refresh save failure expires the current account', () async {
    native.authenticated = true;
    final storage = _FailingSessionStorage()..failWrite = true;
    final session = AccountSession()
      ..update(
        const AuthSnapshot(
          authenticated: true,
          fingerprintRegistered: true,
          userId: 9,
        ),
      );
    final sdk = KugouMusicSdk(storage, accountSession: session);
    addTearDown(session.dispose);
    addTearDown(sdk.close);
    final expired = expectLater(session.expirations, emits(isNull));
    storage.release.complete();

    await expectLater(
      sdk.refreshLogin(),
      throwsA(isA<SessionPersistenceException>()),
    );
    await expired;
    expect(session.userId, isNull);
    expect(native.authenticated, isFalse);
    expect(storage.persisted, isNull);
  });

  test(
    'failed cleanup blocks native requests until explicit recovery',
    () async {
      native.failLogout = true;
      final storage = _FailingSessionStorage()..failWrite = true;
      final session = AccountSession();
      final sdk = KugouMusicSdk(storage, accountSession: session);
      addTearDown(session.dispose);
      addTearDown(sdk.close);
      storage.release.complete();

      await expectLater(
        sdk.loginBySms('mock-mobile', 'mock-code'),
        throwsA(isA<SessionPersistenceException>()),
      );
      await expectLater(
        sdk.ensureDeviceRegistered(),
        throwsA(isA<SessionPersistenceException>()),
      );
      expect(session.userId, isNull);
      expect(native.events, ['new login', 'logout']);
      expect(storage.persisted, isNull);

      native.failLogout = false;
      await sdk.logout();
      expect((await sdk.ensureDeviceRegistered()).authenticated, isFalse);
      expect(native.events, ['new login', 'logout', 'logout', 'guest request']);
    },
  );

  test(
    'logout drains old requests before clearing the native session',
    () async {
      const storage = FlutterSecureStorage();
      FlutterSecureStorage.setMockInitialValues({
        KugouMusicSdk.sessionKey: 'old-test-session',
      });
      final session = AccountSession()
        ..update(
          const AuthSnapshot(
            authenticated: true,
            fingerprintRegistered: true,
            userId: 7,
          ),
        );
      final sdk = KugouMusicSdk(storage, accountSession: session);
      addTearDown(session.dispose);
      addTearDown(sdk.close);
      const song = Song(id: 'song', title: 'Song', hashes: AudioHashes());

      final oldRequest = expectLater(
        sdk.addSongToPlaylist(4, song),
        throwsA(isA<StaleSessionException>()),
      );
      await native.started.future;
      final logout = sdk.logout();

      expect(sdk.logout(), same(logout));
      expect(session.userId, isNull);
      await expectLater(
        sdk.loginBySms('mock-mobile', 'mock-code'),
        throwsA(isA<StaleSessionException>()),
      );
      expect(native.events, ['old write started']);

      native.release.complete();
      await Future.wait([oldRequest, logout]);
      expect(native.events, [
        'old write started',
        'old write finished',
        'logout',
      ]);
      expect(await storage.read(key: KugouMusicSdk.sessionKey), isNull);

      expect((await sdk.loginBySms('mock-mobile', 'mock-code')).userId, 9);
      expect(native.events.last, 'new login');
    },
  );

  test('logout wins over a login waiting on secure storage', () async {
    final storage = _FailingSessionStorage();
    final session = AccountSession();
    final sdk = KugouMusicSdk(storage, accountSession: session);
    addTearDown(session.dispose);
    addTearDown(sdk.close);
    final login = expectLater(
      sdk.loginBySms('mock-mobile', 'mock-code'),
      throwsA(isA<StaleSessionException>()),
    );
    await storage.writing.future;
    final logout = sdk.logout();
    expect(session.userId, isNull);
    expect(native.events, ['new login']);

    storage.release.complete();
    await Future.wait([login, logout]);
    expect(session.userId, isNull);
    expect(native.events, ['new login', 'logout']);
    expect(native.authenticated, isFalse);
    expect(storage.persisted, isNull);
  });
}

class _NativeSdk extends Fake implements RustLibApi {
  late Completer<void> started;
  late Completer<void> release;
  final events = <String>[];
  bool authenticated = false;
  bool failLogout = false;

  void reset() {
    started = Completer<void>();
    release = Completer<void>();
    events.clear();
    authenticated = false;
    failLogout = false;
  }

  bridge.AuthStateDto get snapshot => bridge.AuthStateDto(
    authenticated: authenticated,
    fingerprintRegistered: true,
    userId: authenticated ? 9 : null,
  );

  @override
  Future<bridge.PlaylistTracksMutationDto> crateApiSdkAddSongToPlaylist({
    required int listId,
    required bridge.SongDto song,
  }) async {
    events.add('old write started');
    started.complete();
    await release.future;
    events.add('old write finished');
    return const bridge.PlaylistTracksMutationDto(fileIds: [1]);
  }

  @override
  Future<bridge.AuthStateDto> crateApiSdkLogout() async {
    events.add('logout');
    if (failLogout) throw StateError('native cleanup unavailable');
    authenticated = false;
    return snapshot;
  }

  @override
  Future<bridge.AuthStateDto> crateApiSdkLoginBySms({
    required String mobile,
    required String code,
  }) async {
    events.add('new login');
    authenticated = true;
    return snapshot;
  }

  @override
  Future<bridge.AuthStateDto> crateApiSdkRefreshLogin() async => snapshot;

  @override
  Future<bridge.AuthStateDto> crateApiSdkEnsureDeviceRegistered() async {
    events.add(authenticated ? 'authenticated request' : 'guest request');
    return snapshot;
  }

  @override
  Future<String> crateApiSdkExportSession() async =>
      authenticated ? 'new-test-session' : 'guest-test-session';
}

class _FailingSessionStorage extends FlutterSecureStorage {
  String? persisted;
  bool failWrite = false;
  final writing = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == 'new-test-session') {
      if (!writing.isCompleted) writing.complete();
      await release.future;
      // Simulate a platform write reaching storage before the error returned.
      persisted = value;
      if (failWrite) throw StateError('could not confirm local write');
    } else {
      persisted = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => persisted = null;
}
