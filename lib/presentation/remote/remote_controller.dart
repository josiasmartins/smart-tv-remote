import 'dart:async';
import 'dart:io' show InternetAddress;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/drivers/ir_driver.dart';
import '../../data/drivers/tv_driver.dart';
import '../../data/tv_scanner.dart';
import '../../data/tv_storage.dart';
import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_device.dart';
import '../../domain/tv_status.dart';

/// Estado e ações da tela do controle (qualquer marca).
///
/// Mantém a conexão sozinho: reconecta se cair, ao voltar para o app e ao
/// apertar um botão. Se o IP da TV mudou, procura a TV de novo na rede.
class RemoteController extends ChangeNotifier {
  RemoteController({TvStorage? storage, TvScanner? scanner})
      : storage = storage ?? TvStorage(),
        scanner = scanner ?? TvScanner();

  static const _maxAttempts = 6;

  final TvStorage storage;
  final TvScanner scanner;
  TvDriver? _driver;
  StreamSubscription<TvStatus>? _sub;
  Timer? _retry;
  bool _connecting = false;
  bool _disposed = false;
  int _attempt = 0;
  TvDevice? device;

  /// Mensagem para mostrar ao usuário (erro ou aviso); a tela a consome.
  String? notice;

  TvStatus get status => _driver?.status ?? TvStatus.disconnected;
  bool get isConnected => status == TvStatus.connected;

  void _say(String message) {
    notice = message;
    notifyListeners();
  }

  /// Reconecta na última TV usada, se houver.
  Future<void> restore() async {
    final last = await storage.lastDevice();
    if (last != null) await connect(last, silent: true);
  }

  Future<void> connect(TvDevice target, {String? key, bool silent = false}) async {
    _retry?.cancel();
    _connecting = true;
    await _sub?.cancel();
    await _driver?.dispose();
    device = target;
    final driver = TvDriver.forDevice(target, storage);
    _driver = driver;
    _sub = driver.statusStream.listen(_onStatus);
    if (key != null) await storage.saveToken(target.ip, key);
    notifyListeners();
    var ok = true;
    try {
      await driver.connect(target.ip);
    } catch (_) {
      ok = false;
    }
    _connecting = false;
    if (!ok) {
      if (!silent) {
        _say('Não consegui conectar na ${target.brand.label}. '
            'A TV está ligada e na mesma rede?');
      }
      _scheduleRetry();
    }
  }

  void _onStatus(TvStatus s) {
    notifyListeners();
    if (s == TvStatus.connected) {
      _attempt = 0;
      _retry?.cancel();
    } else if (s == TvStatus.disconnected && !_connecting) {
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_disposed || device == null) return;
    if (_retry?.isActive ?? false) return;
    if (_attempt >= _maxAttempts) return;
    final seconds = (2 << _attempt).clamp(2, 30);
    _attempt++;
    _retry = Timer(Duration(seconds: seconds), _reconnect);
  }

  Future<void> _reconnect() async {
    var target = device;
    if (target == null || _disposed) return;
    // Depois de algumas falhas, o IP pode ter mudado: procura a TV de novo.
    if (_attempt >= 3) {
      final found = await _rediscover(target);
      if (found != null) target = found;
    }
    await connect(target, silent: true);
  }

  Future<TvDevice?> _rediscover(TvDevice old) async {
    try {
      await for (final d in scanner.scan()) {
        if (d.brand == old.brand) return d;
      }
    } catch (_) {}
    return null;
  }

  /// Chamar ao voltar para o app: reconecta se a conexão caiu.
  Future<void> onResumed() async {
    if (device == null) {
      await restore();
    } else if (!isConnected && !_connecting) {
      _attempt = 0;
      await connect(device!, silent: true);
    }
  }

  /// Chamar ao ir para segundo plano: para as tentativas.
  void onPaused() => _retry?.cancel();

  /// Garante a conexão antes de um comando.
  Future<bool> ensureConnected() async {
    if (isConnected) return true;
    final target = device ?? await storage.lastDevice();
    if (target == null) return false;
    if (!_connecting) {
      _attempt = 0;
      await connect(target, silent: true);
    }
    return _waitConnected();
  }

  void press(RemoteKey key) {
    HapticFeedback.lightImpact();
    final driver = _driver;
    if (driver != null && isConnected) {
      driver.send(key);
      return;
    }
    final dev = device;
    () async {
      if (dev != null && !dev.isIr && IrDriver.supports(dev.brand) && await IrDriver.hasEmitter()) {
        IrDriver(storage, dev.brand).send(key);
        ensureConnected();
        return;
      }
      if (await ensureConnected()) {
        _driver?.send(key);
      } else {
        _say('Sem conexão com a TV. Toque na barra de status para escolher a TV.');
      }
    }();
  }
  Future<void> launch(StreamingApp app) async {
    HapticFeedback.lightImpact();
    if (!await ensureConnected()) {
      _say('Sem conexão com a TV.');
      return;
    }
    final ok = await _driver!.launchApp(app);
    _say(ok
        ? 'Abrindo ${app.label}...'
        : '${app.label} não foi encontrado nesta TV.');
  }

  /// Digita [text] na TV; [submit] aperta OK depois.
  Future<bool> typeText(String text, {bool submit = false}) async {
    if (text.trim().isEmpty) return false;
    if (!await ensureConnected()) {
      _say('Sem conexão com a TV.');
      return false;
    }
    final ok = await _driver!.sendText(text);
    if (!ok) {
      _say('A TV não aceitou o texto. Abra um campo de busca nela primeiro.');
      return false;
    }
    if (submit) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      _driver?.send(RemoteKey.enter);
    }
    return true;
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
    final appName = uri.queryParameters['app'];
    final app = StreamingApp.values.where((a) => a.name == appName).firstOrNull;
    if (brand == null || ip == null ||
        (ip != TvDevice.irAddress && InternetAddress.tryParse(ip) == null)) {
      _say('Tag inválida.');
      return;
    }
    final target = TvDevice(brand, ip);
    if (device != target || !isConnected) {
      await connect(target, silent: true);
      if (!await _waitConnected()) {
        _say('Não consegui conectar. Confira a TV.');
        return;
      }
    }
    if (app != null) {
    } else if (key != null) {
      press(key);
      _say('${key.label} enviado para ${brand.label}.');
    } else {
      _say('Conectado à ${brand.label}.');
    }
  }

  Future<bool> _waitConnected() async {
    final driver = _driver;
    if (driver == null) return false;
    if (driver.status == TvStatus.connected) return true;
    try {
      await driver.statusStream
          .firstWhere((s) => s == TvStatus.connected)
          .timeout(const Duration(seconds: 12));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _sub?.cancel();
    _driver?.dispose();
    super.dispose();
  }
}