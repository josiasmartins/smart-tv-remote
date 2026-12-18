import 'dart:async';
import 'dart:io' show InternetAddress;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/drivers/tv_driver.dart';
import '../../data/tv_scanner.dart';
import '../../data/tv_storage.dart';
import '../../domain/remote_key.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_device.dart';
import '../../domain/tv_status.dart';

/// Estado e aÃ§Ãµes da tela do controle (qualquer marca).
class RemoteController extends ChangeNotifier {
  RemoteController({TvStorage? storage, TvScanner? scanner})
      : storage = storage ?? TvStorage(),
        scanner = scanner ?? TvScanner();

  final TvStorage storage;
  final TvScanner scanner;
  TvDriver? _driver;
  StreamSubscription<TvStatus>? _sub;
  TvDevice? device;

  /// Mensagem para mostrar ao usuÃ¡rio (erro ou aviso); a tela a consome.
  String? notice;

  TvStatus get status => _driver?.status ?? TvStatus.disconnected;

  /// Reconecta na Ãºltima TV usada, se houver.
  Future<void> restore() async {
    final last = await storage.lastDevice();
    if (last != null) await connect(last);
  }

  Future<void> connect(TvDevice target, {String? key}) async {
    await _sub?.cancel();
    await _driver?.dispose();
    device = target;
    final driver = TvDriver.forBrand(target.brand, storage);
    _driver = driver;
    _sub = driver.statusStream.listen((_) => notifyListeners());
    if (key != null) await storage.saveToken(target.ip, key);
    notifyListeners();
    try {
      await driver.connect(target.ip);
    } catch (_) {
      notice = 'NÃ£o consegui conectar na ${target.brand.label}. '
          'A TV estÃ¡ ligada e na mesma rede?';
      notifyListeners();
    }
  }

  void press(RemoteKey key) {
    HapticFeedback.lightImpact();
    _driver?.send(key);
  }

  /// Link gravado nas tags NFC: tvremote://tv?brand=samsung&ip=...&key=power
  Uri buildLink([RemoteKey? key]) => Uri(
        scheme: 'tvremote',
        host: 'tv',
        queryParameters: {
          'brand': device!.brand.name,
          'ip': device!.ip,
          if (key != null) 'key': key.name,
        },
      );

  /// Executa um link de tag NFC: conecta (se preciso) e envia a tecla.
  Future<void> handleLink(Uri uri) async {
    if (uri.scheme != 'tvremote') return;
    final brand = TvBrand.parse(uri.queryParameters['brand']);
    final ip = uri.queryParameters['ip'];
    final key = RemoteKey.parse(uri.queryParameters['key']);
    if (brand == null || ip == null || InternetAddress.tryParse(ip) == null) {
      notice = 'Tag invÃ¡lida.';
      notifyListeners();
      return;
    }
    final target = TvDevice(brand, ip);
    if (device != target || status != TvStatus.connected) {
      await connect(target);
      if (!await _waitConnected()) {
        notice ??= 'NÃ£o consegui conectar. Confira a TV.';
        notifyListeners();
        return;
      }
    }
    if (key != null) {
      press(key);
      notice = '${key.label} enviado para ${brand.label}.';
    } else {
      notice = 'Conectado Ã  ${brand.label}.';
    }
    notifyListeners();
  }

  Future<bool> _waitConnected() async {
    final driver = _driver;
    if (driver == null) return false;
    if (driver.status == TvStatus.connected) return true;
    try {
      await driver.statusStream
          .firstWhere((s) => s == TvStatus.connected)
          .timeout(const Duration(seconds: 15));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _driver?.dispose();
    super.dispose();
  }
}