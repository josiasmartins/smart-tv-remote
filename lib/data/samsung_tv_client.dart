import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/remote_key.dart';
import '../domain/tv_status.dart';
import 'tv_storage.dart';

/// Cliente do protocolo remoto por WebSocket das TVs Samsung (Tizen, 2016+).
class SamsungTvClient {
  SamsungTvClient(this._storage);

  final TvStorage _storage;
  final _statusController = StreamController<TvStatus>.broadcast();
  WebSocket? _socket;
  TvStatus _status = TvStatus.disconnected;

  Stream<TvStatus> get statusStream => _statusController.stream;
  TvStatus get status => _status;

  void _setStatus(TvStatus s) {
    _status = s;
    _statusController.add(s);
  }

  Future<void> connect(String ip) async {
    await disconnect();
    _setStatus(TvStatus.connecting);
    final token = await _storage.token(ip);
    final name = base64.encode(utf8.encode('Meu Controle'));
    final url = 'wss://$ip:8002/api/v2/channels/samsung.remote.control'
        '?name=$name${token != null ? '&token=$token' : ''}';
    try {
      // A TV usa certificado autoassinado.
      final http = HttpClient()..badCertificateCallback = (cert, host, port) => true;
      final ws = await WebSocket.connect(url, customClient: http)
          .timeout(const Duration(seconds: 8));
      _socket = ws;
      _setStatus(TvStatus.waitingApproval);
      ws.listen(
        (raw) => _onMessage(ip, raw),
        onDone: () => _setStatus(TvStatus.disconnected),
        onError: (_) => _setStatus(TvStatus.disconnected),
      );
    } catch (_) {
      _setStatus(TvStatus.disconnected);
      rethrow;
    }
  }

  Future<void> _onMessage(String ip, dynamic raw) async {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      if (msg['event'] == 'ms.channel.connect') {
        final token = (msg['data'] as Map?)?['token'];
        if (token != null) await _storage.saveToken(ip, '$token');
        await _storage.saveIp(ip);
        _setStatus(TvStatus.connected);
      }
    } catch (_) {
      // Mensagem inesperada: ignora.
    }
  }

  void send(RemoteKey key) {
    if (_status != TvStatus.connected) return;
    _socket?.add(jsonEncode({
      'method': 'ms.remote.control',
      'params': {
        'Cmd': 'Click',
        'DataOfCmd': key.code,
        'Option': 'false',
        'TypeOfRemote': 'SendRemoteKey',
      },
    }));
  }

  Future<void> disconnect() async {
    final s = _socket;
    _socket = null;
    await s?.close();
    _setStatus(TvStatus.disconnected);
  }

  void dispose() {
    _socket?.close();
    _statusController.close();
  }
}