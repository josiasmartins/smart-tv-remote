import 'dart:io';

import '../../domain/remote_key.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import 'tv_driver.dart';

/// Roku (TVs TCL, Hisense, etc. com Roku): API ECP na porta 8060.
class RokuDriver extends TvDriver {
  RokuDriver(super.storage);

  String? _ip;
  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 4);

  static String _code(RemoteKey k) => switch (k) {
        RemoteKey.power => 'Power',
        RemoteKey.up => 'Up',
        RemoteKey.down => 'Down',
        RemoteKey.left => 'Left',
        RemoteKey.right => 'Right',
        RemoteKey.enter => 'Select',
        RemoteKey.back => 'Back',
        RemoteKey.home => 'Home',
        RemoteKey.menu => 'Info',
        RemoteKey.source => 'InputHDMI1',
        RemoteKey.volumeUp => 'VolumeUp',
        RemoteKey.volumeDown => 'VolumeDown',
        RemoteKey.mute => 'VolumeMute',
        RemoteKey.channelUp => 'ChannelUp',
        RemoteKey.channelDown => 'ChannelDown',
        RemoteKey.rewind => 'Rev',
        RemoteKey.play || RemoteKey.pause => 'Play',
        RemoteKey.fastForward => 'Fwd',
        _ => 'Lit_${k.digitValue}',
      };

  @override
  Future<void> connect(String ip) async {
    setStatus(TvStatus.connecting);
    try {
      final req = await _http.getUrl(Uri.parse('http://$ip:8060/query/device-info'));
      final res = await req.close().timeout(const Duration(seconds: 5));
      await res.drain<void>();
      if (res.statusCode != 200) throw const HttpException('Roku não respondeu');
      _ip = ip;
      await markConnected(TvBrand.roku, ip);
    } catch (_) {
      setStatus(TvStatus.disconnected);
      rethrow;
    }
  }

  @override
  void send(RemoteKey key) async {
    final ip = _ip;
    if (ip == null || status != TvStatus.connected) return;
    try {
      final req = await _http.postUrl(Uri.parse('http://$ip:8060/keypress/${_code(key)}'));
      await (await req.close()).drain<void>();
    } catch (_) {
      setStatus(TvStatus.disconnected);
    }
  }

  @override
  Future<void> disconnect() async {
    _ip = null;
    setStatus(TvStatus.disconnected);
  }

  @override
  Future<void> dispose() async {
    _http.close(force: true);
    await super.dispose();
  }
}