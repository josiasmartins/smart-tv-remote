import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import 'tv_driver.dart';

/// LG webOS: comandos SSAP por WebSocket (3000/3001) + socket de ponteiro
/// para os botões.
class LgDriver extends TvDriver {
  LgDriver(super.storage);

  WebSocket? _ws;
  WebSocket? _pointer;
  int _id = 0;
  final _pending = <String, Completer<Map<String, dynamic>>>{};

  static const _knownIds = {
    StreamingApp.netflix: 'netflix',
    StreamingApp.youtube: 'youtube.leanback.v4',
    StreamingApp.crunchyroll: 'crunchyroll',
  };

  static const _manifest = {
    'manifestVersion': 1,
    'permissions': [
      'LAUNCH',
      'CONTROL_AUDIO',
      'CONTROL_POWER',
      'CONTROL_INPUT_MEDIA_PLAYBACK',
      'CONTROL_INPUT_TV',
      'CONTROL_MOUSE_AND_KEYBOARD',
      'READ_TV_CHANNEL_LIST',
    ],
  };

  Future<WebSocket> _open(String ip) async {
    final http = HttpClient()
      ..badCertificateCallback = (cert, host, port) => true;
    try {
      return await WebSocket.connect('wss://$ip:3001', customClient: http)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return WebSocket.connect('ws://$ip:3000')
          .timeout(const Duration(seconds: 6));
    }
  }

  @override
  Future<void> connect(String ip) async {
    await disconnect();
    setStatus(TvStatus.connecting);
    try {
      final ws = await _open(ip);
      _ws = ws;
      setStatus(TvStatus.waitingApproval);
      ws.listen(
        (raw) => _onMessage(ip, raw),
        onDone: () => setStatus(TvStatus.disconnected),
        onError: (_) => setStatus(TvStatus.disconnected),
      );
      final key = await storage.token(ip);
      ws.add(jsonEncode({
        'type': 'register',
        'id': 'register_0',
        'payload': {
          'forcePairing': false,
          'pairingType': 'PROMPT',
          'client-key': ?key,
          'manifest': _manifest,
        },
      }));
    } catch (_) {
      setStatus(TvStatus.disconnected);
      rethrow;
    }
  }

  Future<void> _onMessage(String ip, dynamic raw) async {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      final payload = msg['payload'] as Map<String, dynamic>? ?? {};
      switch (msg['type']) {
        case 'registered':
          final key = payload['client-key'];
          if (key != null) await storage.saveToken(ip, '$key');
          await markConnected(TvBrand.lg, ip);
          _openPointer();
        case 'response' || 'error':
          _pending.remove(msg['id'])?.complete(payload);
      }
    } catch (_) {
      // Mensagem inesperada: ignora.
    }
  }

  void _request(String id, String uri, [Map<String, Object>? payload]) {
    _ws?.add(jsonEncode({
      'type': 'request',
      'id': id,
      'uri': uri,
      'payload': ?payload,
    }));
  }

  /// Envia um pedido SSAP e espera a resposta.
  Future<Map<String, dynamic>> _call(String uri, [Map<String, Object>? payload]) {
    final id = 'call_';
    final c = _pending[id] = Completer();
    _request(id, uri, payload);
    return c.future.timeout(const Duration(seconds: 5), onTimeout: () {
      _pending.remove(id);
      return <String, dynamic>{};
    });
  }

  Future<void> _openPointer() async {
    final res = await _call('ssap://com.webos.service.networkinput/getPointerInputSocket');
    final path = res['socketPath'];
    if (path == null) return;
    final http = HttpClient()..badCertificateCallback = (cert, host, port) => true;
    _pointer = await WebSocket.connect('$path', customClient: http);
  }

  @override
  Future<bool> launchApp(StreamingApp app) async {
    if (status != TvStatus.connected) return false;
    var id = _knownIds[app];
    final res = await _call('ssap://com.webos.applicationManager/listLaunchPoints');
    for (final p in (res['launchPoints'] as List?) ?? const []) {
      if (app.matches('${(p as Map)['title']}')) id = '${p['id']}';
    }
    if (id == null) return false;
    final r = await _call('ssap://system.launcher/launch', {'id': id});
    return r['returnValue'] != false;
  }

  @override
  Future<bool> sendText(String text) async {
    if (status != TvStatus.connected) return false;
    final r = await _call('ssap://com.webos.service.ime/insertText', {'text': text, 'replace': 0});
    return r['returnValue'] != false;
  }

  void _button(String name) => _pointer?.add('type:button\nname:$name\n\n');

  @override
  void send(RemoteKey key) {
    if (status != TvStatus.connected) return;
    final id = 'cmd_${_id++}';
    switch (key) {
      case RemoteKey.power:
        _request(id, 'ssap://system/turnOff');
      case RemoteKey.play:
        _request(id, 'ssap://media.controls/play');
      case RemoteKey.pause:
        _request(id, 'ssap://media.controls/pause');
      case RemoteKey.rewind:
        _request(id, 'ssap://media.controls/rewind');
      case RemoteKey.fastForward:
        _request(id, 'ssap://media.controls/fastForward');
      case RemoteKey.source:
        _button('EXIT');
      default:
        final name = switch (key) {
          RemoteKey.up => 'UP',
          RemoteKey.down => 'DOWN',
          RemoteKey.left => 'LEFT',
          RemoteKey.right => 'RIGHT',
          RemoteKey.enter => 'ENTER',
          RemoteKey.back => 'BACK',
          RemoteKey.home => 'HOME',
          RemoteKey.menu => 'MENU',
          RemoteKey.volumeUp => 'VOLUMEUP',
          RemoteKey.volumeDown => 'VOLUMEDOWN',
          RemoteKey.mute => 'MUTE',
          RemoteKey.channelUp => 'CHANNELUP',
          RemoteKey.channelDown => 'CHANNELDOWN',
          _ => '${key.digitValue}',
        };
        _button(name);
    }
  }

  @override
  Future<void> disconnect() async {
    final a = _ws, b = _pointer;
    _ws = null;
    _pointer = null;
    await a?.close();
    await b?.close();
    setStatus(TvStatus.disconnected);
  }
}