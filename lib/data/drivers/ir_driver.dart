import 'package:flutter/services.dart';

import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import '../../domain/tv_device.dart';
import '../tv_scanner.dart';
import 'samsung_driver.dart';
import 'tv_driver.dart';

/// Controle por infravermelho, como o controle original. Não usa Wi-Fi.
/// Precisa de celular com emissor IR (ex.: Xiaomi). Samsung e LG.
class IrDriver extends TvDriver {
  IrDriver(super.storage, this.brand);

  final TvBrand brand;
  static const _channel = MethodChannel('smart_tv_remote/ir');

  static Future<bool> hasEmitter() async {
    try {
      return await _channel.invokeMethod<bool>('hasEmitter') ?? false;
    } catch (_) {
      return false;
    }
  }

  static bool supports(TvBrand b) => b == TvBrand.samsung || b == TvBrand.lg;

  // Samsung32 em notação LIRC (bit mais significativo primeiro): endereço E0E0,
  // comando e seu complemento. Na emissão os bits saem do menos significativo,
  // então cada byte é invertido em _rev.
  static const _samsung = <RemoteKey, int>{
    RemoteKey.power: 0x40,
    RemoteKey.up: 0x06,
    RemoteKey.down: 0x86,
    RemoteKey.left: 0xA6,
    RemoteKey.right: 0x46,
    RemoteKey.enter: 0x16,
    RemoteKey.back: 0x1A,
    RemoteKey.home: 0x9E,
    RemoteKey.menu: 0x58,
    RemoteKey.source: 0x80,
    RemoteKey.volumeUp: 0xE0,
    RemoteKey.volumeDown: 0xD0,
    RemoteKey.mute: 0xF0,
    RemoteKey.channelUp: 0x48,
    RemoteKey.channelDown: 0x08,
    RemoteKey.rewind: 0xA2,
    RemoteKey.play: 0xE2,
    RemoteKey.pause: 0x52,
    RemoteKey.fastForward: 0x12,
    RemoteKey.digit0: 0x88,
    RemoteKey.digit1: 0x20,
    RemoteKey.digit2: 0xA0,
    RemoteKey.digit3: 0x60,
    RemoteKey.digit4: 0x10,
    RemoteKey.digit5: 0x90,
    RemoteKey.digit6: 0x50,
    RemoteKey.digit7: 0x30,
    RemoteKey.digit8: 0xB0,
    RemoteKey.digit9: 0x70,
  };

  // LG (NEC): endereço 04, comando.
  static const _lg = <RemoteKey, int>{
    RemoteKey.power: 0x08,
    RemoteKey.up: 0x40,
    RemoteKey.down: 0x41,
    RemoteKey.left: 0x07,
    RemoteKey.right: 0x06,
    RemoteKey.enter: 0x44,
    RemoteKey.back: 0x28,
    RemoteKey.home: 0x7C,
    RemoteKey.menu: 0x43,
    RemoteKey.source: 0x0B,
    RemoteKey.volumeUp: 0x02,
    RemoteKey.volumeDown: 0x03,
    RemoteKey.mute: 0x09,
    RemoteKey.channelUp: 0x00,
    RemoteKey.channelDown: 0x01,
    RemoteKey.rewind: 0x8F,
    RemoteKey.play: 0xB0,
    RemoteKey.pause: 0xBA,
    RemoteKey.fastForward: 0x8E,
    RemoteKey.digit0: 0x10,
    RemoteKey.digit1: 0x11,
    RemoteKey.digit2: 0x12,
    RemoteKey.digit3: 0x13,
    RemoteKey.digit4: 0x14,
    RemoteKey.digit5: 0x15,
    RemoteKey.digit6: 0x16,
    RemoteKey.digit7: 0x17,
    RemoteKey.digit8: 0x18,
    RemoteKey.digit9: 0x19,
  };

  static int _rev(int b) {
    var r = 0;
    for (var i = 0; i < 8; i++) {
      r = (r << 1) | ((b >> i) & 1);
    }
    return r;
  }

  /// Padrão de pulsos (microssegundos) para os 4 bytes no formato NEC/Samsung.
  static List<int> pattern(List<int> bytes, {required int header}) {
    final p = <int>[header, header];
    for (final byte in bytes) {
      for (var bit = 0; bit < 8; bit++) {
        p.add(560);
        p.add((byte >> bit) & 1 == 1 ? 1690 : 560);
      }
    }
    p.add(560); // marca final
    return p;
  }

  static List<int>? patternFor(TvBrand brand, RemoteKey key) {
    if (brand == TvBrand.samsung) {
      final c = _samsung[key];
      return c == null ? null : pattern([0xE0, 0xE0, c, ~c & 0xFF].map(_rev).toList(), header: 4500);
    }
    if (brand == TvBrand.lg) {
      final c = _lg[key];
      return c == null ? null : pattern([0x04, 0xFB, c, ~c & 0xFF], header: 9000);
    }
    return null;
  }

  @override
  Future<void> connect(String ip) async {
    if (!await hasEmitter()) {
      setStatus(TvStatus.disconnected);
      throw StateError('Este celular não tem emissor infravermelho.');
    }
    await markConnected(brand, TvDeviceIr.address);
  }

  static void _transmit(List<int> p) =>
      _channel.invokeMethod<void>('transmit', {'frequency': 38000, 'pattern': p});

  @override
  void send(RemoteKey key) {
    final p = patternFor(brand, key);
    if (p == null) return;
    // LG usa cabeçalho 9000/4500: ajusta o segundo valor do cabeçalho.
    if (brand == TvBrand.lg) p[1] = 4500;
    _transmit(p);
  }

  @override
  Future<bool> launchApp(StreamingApp app) async {
    if (brand != TvBrand.samsung) return false;
    // Os demais apps não têm botão: usa o Wi-Fi só para abrir (DIAL).
    var ip = await storage.wifiIp(brand);
    if (ip != null && await SamsungDriver.dial(ip, app)) return true;
    // Reserva sem Wi-Fi: o Netflix tem botão próprio no controle oficial (código IR
    // Samsung32 07/F3). Não funcionou na QN43QEF1AGXZD nos testes, mas existe em
    // outros modelos.
    if (app == StreamingApp.netflix && ip == null) {
      _transmit(pattern([0xE0, 0xE0, 0xCF, ~0xCF & 0xFF].map(_rev).toList(), header: 4500));
    }
    // IP desconhecido ou mudou: procura a TV na rede e tenta de novo.
    await for (final d in TvScanner().scan()) {
      if (d.brand != brand) continue;
      ip = d.ip;
      await storage.saveDevice(TvDevice(brand, ip));
      await storage.saveDevice(TvDevice.ir(brand));
      return SamsungDriver.dial(ip, app);
    }
    return false;
  }

  @override
  Future<bool> sendText(String text) async => false;

  @override
  Future<void> disconnect() async => setStatus(TvStatus.disconnected);
}

/// Endereço usado para TVs por infravermelho.
abstract final class TvDeviceIr {
  static const address = 'ir';
}