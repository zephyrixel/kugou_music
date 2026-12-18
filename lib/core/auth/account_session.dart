import 'dart:async';

import 'package:kgmusic/core/models/account.dart';

/// Shared identity for in-flight work. A generation remains invalid even if
/// the user signs back into the same account.
class AccountSession {
  static const guest = AuthSnapshot(
    authenticated: false,
    fingerprintRegistered: false,
  );
  AuthSnapshot _snapshot = guest;
  int _generation = 0;
  final _expirations = StreamController<void>.broadcast(sync: true);

  final _generationChanges = StreamController<int>.broadcast(sync: true);

  AuthSnapshot get snapshot => _snapshot;
  int? get userId => _snapshot.authenticated ? _snapshot.userId : null;
  int get generation => _generation;
  Stream<int> get generationChanges => _generationChanges.stream;
  Stream<void> get expirations => _expirations.stream;
  bool isCurrent(int generation) =>
      generation == _generation && !_expirations.isClosed;

  void update(AuthSnapshot snapshot) {
    final changed =
        _snapshot.userId != snapshot.userId ||
        _snapshot.authenticated != snapshot.authenticated;
    _snapshot = snapshot;
    if (changed) _advanceGeneration();
  }

  void invalidate() {
    _snapshot = guest;
    _advanceGeneration();
  }

  void _advanceGeneration() {
    _generation++;
    if (!_generationChanges.isClosed) _generationChanges.add(_generation);
  }

  void expire() {
    if (!_snapshot.authenticated || _expirations.isClosed) return;
    invalidate();
    _expirations.add(null);
  }

  Future<void> dispose() async {
    invalidate();
    await _generationChanges.close();
    await _expirations.close();
  }
}
