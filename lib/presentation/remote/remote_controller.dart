import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/samsung_tv_client.dart';
import '../../data/tv_scanner.dart';
import '../../data/tv_storage.dart';
import '../../domain/remote_key.dart';
import '../../domain/tv_status.dart';

/// Estado e ações da tela do controle.
class RemoteController extends ChangeNotifier {
  RemoteController({
    TvStorage? storage,
    SamsungTvClient? client,
    TvScanner? scanner,
  })  : _storage = storage ?? TvStorage(),
        scanner = scanner ?? TvScanner() {
    _client = client ?? SamsungTvClient(_storage);
    _sub = _client.statusStream.listen((_) => notifyListeners());
  }

  final TvStorage _storage;
  final TvScanner scanner;
  late final SamsungTvClient _client;
  late final StreamSubscription<TvStatus> _sub;
  String? ip;
  String? error;

  TvStatus get status => _client.status;

  /// Reconecta na última TV usada, se houver.
  Future<void> restore() async {
    final saved = await _storage.lastIp();
    if (saved != null) await connect(saved);
  }

  Future<void> connect(String address) async {
    ip = address;
    error = null;
    notifyListeners();
    try {
      await _client.connect(address);
    } catch (_) {
      error = 'Não consegui conectar. A TV está ligada?';
      notifyListeners();
    }
  }

  void press(RemoteKey key) {
    HapticFeedback.lightImpact();
    _client.send(key);
  }

  @override
  void dispose() {
    _sub.cancel();
    _client.dispose();
    super.dispose();
  }
}