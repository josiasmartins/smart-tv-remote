import 'dart:convert';
import 'dart:io';

import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_status.dart';
import 'tv_driver.dart';

/// Sony Bravia: comandos IRCC por HTTP. A TV precisa ter
/// Configurações > Rede > Controle IP > Autenticação "Pre-Shared Key".
/// A chave padrão usada aqui é "0000" (a mesma definida na TV).
class SonyDriver extends TvDriver {
  SonyDriver(super.storage);

  String? _ip;
  String _psk = '0000';
  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 4);

  static const _digits = 'ABCDEFGHIJ'; // Num1..Num9, Num0
  static const _base = 'AAAAAQAAAAEAAAA';

  static String _code(RemoteKey k) {
    final d = k.digitValue;
    if (d != null) return '$_base${_digits[(d + 9) % 10]}Aw==';
    return switch (k) {
      RemoteKey.power => 'AAAAAQAAAAEAAAAVAw==',
      RemoteKey.up => 'AAAAAQAAAAEAAAB0Aw==',
      RemoteKey.down => 'AAAAAQAAAAEAAAB1Aw==',
      RemoteKey.left => 'AAAAAQAAAAEAAAA0Aw==',
      RemoteKey.right => 'AAAAAQAAAAEAAAAzAw==',
      RemoteKey.enter => 'AAAAAQAAAAEAAABlAw==',
      RemoteKey.back => 'AAAAAgAAAJcAAAAjAw==',
      RemoteKey.home => 'AAAAAQAAAAEAAABgAw==',
      RemoteKey.menu => 'AAAAAgAAAJcAAAA2Aw==',
      RemoteKey.source => 'AAAAAQAAAAEAAAAlAw==',
      RemoteKey.volumeUp => 'AAAAAQAAAAEAAAASAw==',
      RemoteKey.volumeDown => 'AAAAAQAAAAEAAAATAw==',
      RemoteKey.mute => 'AAAAAQAAAAEAAAAUAw==',
      RemoteKey.channelUp => 'AAAAAQAAAAEAAAAQAw==',
      RemoteKey.channelDown => 'AAAAAQAAAAEAAAARAw==',
      RemoteKey.rewind => 'AAAAAgAAAJcAAAAbAw==',
      RemoteKey.play => 'AAAAAgAAAJcAAAAaAw==',
      RemoteKey.pause => 'AAAAAgAAAJcAAAAZAw==',
      RemoteKey.fastForward => 'AAAAAgAAAJcAAAAcAw==',
      _ => '',
    };
  }

  @override
  Future<void> connect(String ip) async {
    setStatus(TvStatus.connecting);
    _psk = await storage.token(ip) ?? '0000';
    try {
      final req = await _http.postUrl(Uri.parse('http://$ip/sony/system'));
      req.headers
        ..contentType = ContentType('application', 'json')
        ..set('X-Auth-PSK', _psk);
      req.write(jsonEncode({
        'method': 'getPowerStatus',
        'id': 1,
        'params': <Object>[],
        'version': '1.0',
      }));
      final res = await req.close().timeout(const Duration(seconds: 5));
      await res.drain<void>();
      if (res.statusCode != 200) {
        throw HttpException('Sony recusou (${res.statusCode}). Confira a chave PSK.');
      }
      _ip = ip;
      await markConnected(TvBrand.sony, ip);
    } catch (_) {
      setStatus(TvStatus.disconnected);
      rethrow;
    }
  }

  @override
  void send(RemoteKey key) async {
    final ip = _ip;
    final code = _code(key);
    if (ip == null || code.isEmpty || status != TvStatus.connected) return;
    try {
      final req = await _http.postUrl(Uri.parse('http://$ip/sony/IRCC'));
      req.headers
        ..contentType = ContentType('text', 'xml', charset: 'utf-8')
        ..set('SOAPACTION', '"urn:schemas-sony-com:service:IRCC:1#X_SendIRCC"')
        ..set('X-Auth-PSK', _psk);
      req.write('<?xml version="1.0"?>'
          '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
          's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
          '<s:Body><u:X_SendIRCC xmlns:u="urn:schemas-sony-com:service:IRCC:1">'
          '<IRCCCode>$code</IRCCCode></u:X_SendIRCC></s:Body></s:Envelope>');
      await (await req.close()).drain<void>();
    } catch (_) {
      setStatus(TvStatus.disconnected);
    }
  }

  Future<Map<String, dynamic>> _rpc(String service, String method, List<Object> params) async {
    final req = await _http.postUrl(Uri.parse('http://$_ip/sony/$service'));
    req.headers
      ..contentType = ContentType('application', 'json')
      ..set('X-Auth-PSK', _psk);
    req.write(jsonEncode({'method': method, 'id': 1, 'params': params, 'version': '1.0'}));
    final body = await (await req.close()).transform(utf8.decoder).join();
    return jsonDecode(body) as Map<String, dynamic>;
  }

  @override
  Future<bool> launchApp(StreamingApp app) async {
    if (_ip == null || status != TvStatus.connected) return false;
    try {
      final res = await _rpc('appControl', 'getApplicationList', []);
      final list = ((res['result'] as List?)?.firstOrNull as List?) ?? const [];
      for (final a in list) {
        if (app.matches('${(a as Map)['title']}')) {
          await _rpc('appControl', 'setActiveApp', [
            {'uri': a['uri']}
          ]);
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<bool> sendText(String text) async {
    if (_ip == null || status != TvStatus.connected) return false;
    try {
      await _rpc('appControl', 'setTextForm', [text]);
      return true;
    } catch (_) {
      return false;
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