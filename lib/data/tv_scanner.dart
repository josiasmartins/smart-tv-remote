import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/tv_brand.dart';
import '../domain/tv_device.dart';

/// Procura TVs de várias marcas na rede local.
class TvScanner {
  static const _chunk = 48;

  Stream<TvDevice> scan() async* {
    final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final iface in ifaces) {
      for (final addr in iface.addresses) {
        final p = addr.address.split('.');
        if (p.length != 4 || addr.isLoopback) continue;
        final hosts = [for (var n = 1; n <= 254; n++) '${p[0]}.${p[1]}.${p[2]}.$n'];
        for (var i = 0; i < hosts.length; i += _chunk) {
          final batch = hosts.skip(i).take(_chunk);
          final results = await Future.wait(batch.map(_probe));
          for (final d in results) {
            if (d != null) yield d;
          }
        }
      }
    }
  }

  Future<TvDevice?> _probe(String host) async {
    final found = await Future.wait([
      _samsung(host),
      _roku(host),
      _lg(host),
      _sony(host),
    ]);
    for (final d in found) {
      if (d != null) return d;
    }
    return null;
  }

  Future<String?> _http(String method, String url, {String? body}) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 700);
    try {
      final req = await client.openUrl(method, Uri.parse(url));
      if (body != null) {
        req.headers.contentType = ContentType('application', 'json');
        req.write(body);
      }
      final res = await req.close().timeout(const Duration(seconds: 1));
      return await res.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<TvDevice?> _samsung(String h) async {
    final b = await _http('GET', 'http://$h:8001/api/v2/');
    return b != null && b.contains('Samsung') ? TvDevice(TvBrand.samsung, h) : null;
  }

  Future<TvDevice?> _roku(String h) async {
    final b = await _http('GET', 'http://$h:8060/query/device-info');
    return b != null && b.toLowerCase().contains('roku') ? TvDevice(TvBrand.roku, h) : null;
  }

  Future<TvDevice?> _sony(String h) async {
    final b = await _http('POST', 'http://$h/sony/system',
        body: '{"method":"getInterfaceInformation","id":1,"params":[],"version":"1.0"}');
    return b != null && b.contains('productCategory') ? TvDevice(TvBrand.sony, h) : null;
  }

  /// webOS responde na porta 3000.
  Future<TvDevice?> _lg(String h) async {
    try {
      final s = await Socket.connect(h, 3000,
          timeout: const Duration(milliseconds: 700));
      s.destroy();
      return TvDevice(TvBrand.lg, h);
    } catch (_) {
      return null;
    }
  }
}