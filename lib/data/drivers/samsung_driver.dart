import 'dart:convert';
import 'dart:io';

import '../../domain/remote_key.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import 'tv_driver.dart';

/// Samsung Tizen (2016+): WebSocket seguro na porta 8002.
class SamsungDriver extends TvDriver {
  SamsungDriver(super.storage);

  WebSocket? _socket;

  static String _code(RemoteKey k) => switch (k) {
        RemoteKey.power => 'KEY_POWER',
        RemoteKey.up => 'KEY_UP',
        RemoteKey.down => 'KEY_DOWN',
        RemoteKey.left => 'KEY_LEFT',
        RemoteKey.right => 'KEY_RIGHT',
        RemoteKey.enter => 'KEY_ENTER',
        RemoteKey.back => 'KEY_RETURN',
        RemoteKey.home => 'KEY_HOME',
        RemoteKey.menu => 'KEY_MENU',
        RemoteKey.source => 'KEY_SOURCE',
        RemoteKey.volumeUp => 'KEY_VOLUP',
        RemoteKey.volumeDown => 'KEY_VOLDOWN',
        RemoteKey.mute => 'KEY_MUTE',
        RemoteKey.channelUp => 'KEY_CHUP',
        RemoteKey.channelDown => 'KEY_CHDOWN',
        RemoteKey.rewind => 'KEY_REWIND',
        RemoteKey.play => 'KEY_PLAY',
        RemoteKey.pause => 'KEY_PAUSE',
        RemoteKey.fastForward => 'KEY_FF',
        _ => 'KEY_${k.digitValue}',
      };

  @override
  Future<void> connect(String ip) async {
    await disconnect();
    setStatus(TvStatus.connecting);
    final token = await storage.token(ip);
    final name = base64.encode(utf8.encode('Meu Controle'));
    final url = 'wss://$ip:8002/api/v2/channels/samsung.remote.control'
        '?name=$name${token != null ? '&token=$token' : ''}';
    try {
      // A TV usa certificado autoassinado.
      final http = HttpClient()
        ..badCertificateCallback = (cert, host, port) => true;
      final ws = await WebSocket.connect(url, customClient: http)
          .timeout(const Duration(seconds: 8));
      _socket = ws;
      setStatus(TvStatus.waitingApproval);
      ws.listen(
        (raw) => _onMessage(ip, raw),
        onDone: () => setStatus(TvStatus.disconnected),
        onError: (_) => setStatus(TvStatus.disconnected),
      );
    } catch (_) {
      setStatus(TvStatus.disconnected);
      rethrow;
    }
  }

  Future<void> _onMessage(String ip, dynamic raw) async {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      if (msg['event'] == 'ms.channel.connect') {
        final token = (msg['data'] as Map?)?['token'];
        if (token != null) await storage.saveToken(ip, '$token');
        await markConnected(TvBrand.samsung, ip);
      }
    } catch (_) {
      // Mensagem inesperada: ignora.
    }
  }

  @override
  void send(RemoteKey key) {
    if (status != TvStatus.connected) return;
    _socket?.add(jsonEncode({
      'method': 'ms.remote.control',
      'params': {
        'Cmd': 'Click',
        'DataOfCmd': _code(key),
        'Option': 'false',
        'TypeOfRemote': 'SendRemoteKey',
      },
    }));
  }

  @override
  Future<void> disconnect() async {
    final s = _socket;
    _socket = null;
    await s?.close();
    setStatus(TvStatus.disconnected);
  }
}