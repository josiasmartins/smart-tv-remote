import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import 'tv_driver.dart';

/// Samsung Tizen (2016+): WebSocket seguro na porta 8002.
class SamsungDriver extends TvDriver {
  SamsungDriver(super.storage);

  WebSocket? _socket;
  String? _ip;
  Completer<List<Map<String, dynamic>>>? _apps;

  static const _knownIds = {
    StreamingApp.netflix: '11101200001',
    StreamingApp.youtube: '111299001912',
  };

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
    _ip = ip;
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
      if (msg['event'] == 'ed.installedApp.get') {
        final list = ((msg['data'] as Map?)?['data'] as List?) ?? const [];
        _apps?.complete([for (final a in list) Map<String, dynamic>.from(a as Map)]);
      }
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

  Future<List<Map<String, dynamic>>> _installedApps() async {
    final c = _apps = Completer();
    _socket?.add(jsonEncode({
      'method': 'ms.channel.emit',
      'params': {'event': 'ed.installedApp.get', 'to': 'host'},
    }));
    return c.future.timeout(const Duration(seconds: 3), onTimeout: () => []);
  }

  @override
  Future<bool> launchApp(StreamingApp app) async {
    if (status != TvStatus.connected) return false;
    if (await _launchViaDial(app)) return true;
    String? id;
    var type = 2;
    for (final a in await _installedApps()) {
      if (app.matches('${a['name']}')) {
        id = '${a['appId']}';
        type = (a['app_type'] as num?)?.toInt() ?? 2;
        break;
      }
    }
    id ??= _knownIds[app];
    debugPrint('SAMSUNG launch ${app.name} id=$id type=$type');
    if (id == null) return false;
    _socket?.add(jsonEncode({
      'method': 'ms.channel.emit',
      'params': {
        'event': 'ed.apps.launch',
        'to': 'host',
        'data': {
          'appId': id,
          'action_type': type == 2 ? 'DEEP_LINK' : 'NATIVE_LAUNCH',
        },
      },
    }));
    _launchViaHttp(app, id);
    return true;
  }

  /// DIAL (porta 8080): o jeito padrão e sem senha de abrir apps em Smart TVs.
  Future<bool> _launchViaDial(StreamingApp app) async {
    final ip = _ip;
    if (ip == null) return false;
    return dial(ip, app);
  }

  /// Abre [app] por DIAL no [ip] (não precisa de senha nem de pareamento).
  static Future<bool> dial(String ip, StreamingApp app) async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await http.postUrl(Uri.parse('http://$ip:8080/ws/app/${app.label}'));
      req.headers.contentType = ContentType.text;
      // O YouTube na TV só aceita o pedido de apps Android (senão responde 403).
      if (app == StreamingApp.youtube) {
        req.headers.set('Origin', 'package:com.google.android.youtube');
      }
      final res = await req.close();
      await res.drain<void>();
      debugPrint('SAMSUNG dial ${app.label} -> ${res.statusCode}');
      if (res.statusCode != 200 && res.statusCode != 201) return false;
      // Algumas TVs respondem 200 mas não abrem o app: confere o estado.
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        final st = await http.getUrl(Uri.parse('http://$ip:8080/ws/app/${app.label}'));
        final r = await st.close();
        final body = await r.transform(utf8.decoder).join();
        if (body.contains('<state>running</state>')) return true;
      }
      return false;
    } catch (e) {
      debugPrint('SAMSUNG dial falhou: $e');
      return false;
    } finally {
      http.close(force: true);
    }
  }

  /// Plano B: API HTTP da TV (REST e DIAL), usada quando o WebSocket ignora o comando.
  Future<void> _launchViaHttp(StreamingApp app, String id) async {
    final ip = _ip;
    if (ip == null) return;
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    final urls = [
      'http://$ip:8001/api/v2/applications/$id',
      if (app == StreamingApp.youtube || app == StreamingApp.netflix)
        'http://$ip:8001/ws/apps/${app.label}',
    ];
    for (final url in urls) {
      try {
        final req = await http.postUrl(Uri.parse(url));
        final res = await req.close();
        debugPrint('SAMSUNG http POST $url -> ${res.statusCode}');
        await res.drain<void>();
        if (res.statusCode < 300) break;
      } catch (e) {
        debugPrint('SAMSUNG http POST $url falhou: $e');
      }
    }
    http.close(force: true);
  }

  @override
  Future<bool> sendText(String text) async {
    if (status != TvStatus.connected) return false;
    void remote(String cmd, String data, String type) =>
        _socket?.add(jsonEncode({
          'method': 'ms.remote.control',
          'params': {'Cmd': cmd, 'DataOfCmd': data, 'TypeOfRemote': type},
        }));
    remote(base64.encode(utf8.encode(text)), 'base64', 'SendInputString');
    remote('', 'base64', 'SendInputEnd');
    return true;
  }

  @override
  Future<void> disconnect() async {
    final s = _socket;
    _socket = null;
    await s?.close();
    setStatus(TvStatus.disconnected);
  }
}