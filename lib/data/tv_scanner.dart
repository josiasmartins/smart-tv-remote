import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Procura TVs Samsung na rede local testando a porta 8001 de cada IP.
class TvScanner {
  Stream<String> scan() async* {
    final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final iface in ifaces) {
      for (final addr in iface.addresses) {
        final p = addr.address.split('.');
        if (p.length != 4 || addr.isLoopback) continue;
        final base = '${p[0]}.${p[1]}.${p[2]}';
        final found = StreamController<String>();
        var pending = 254;
        for (var n = 1; n <= 254; n++) {
          final host = '$base.$n';
          _isSamsung(host).then((ok) {
            if (ok) found.add(host);
            if (--pending == 0) found.close();
          });
        }
        yield* found.stream;
      }
    }
  }

  Future<bool> _isSamsung(String host) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 600);
    try {
      final req = await client.getUrl(Uri.parse('http://$host:8001/api/v2/'));
      final res = await req.close().timeout(const Duration(seconds: 1));
      final body = await res.transform(utf8.decoder).join();
      return body.contains('Samsung');
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}