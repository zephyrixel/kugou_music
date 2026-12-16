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

  test(
    'logout drains old requests before clearing the native session',
    () async {
      const storage = FlutterSecureStorage();
      FlutterSecureStorage.setMockInitialValues({
        KugouMusicSdk.sessionKey: 'old-test-session',
      });
      final native = _NativeSdk();
      RustLib.initMock(api: native);
      addTearDown(RustLib.dispose);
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
}

class _NativeSdk extends Fake implements RustLibApi {
  final started = Completer<void>();
  final release = Completer<void>();
  final events = <String>[];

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
    return const bridge.AuthStateDto(
      authenticated: false,
      fingerprintRegistered: false,
    );
  }

  @override
  Future<bridge.AuthStateDto> crateApiSdkLoginBySms({
    required String mobile,
    required String code,
  }) async {
    events.add('new login');
    return const bridge.AuthStateDto(
      authenticated: true,
      fingerprintRegistered: true,
      userId: 9,
    );
  }

  @override
  Future<String> crateApiSdkExportSession() async => 'new-test-session';
}
