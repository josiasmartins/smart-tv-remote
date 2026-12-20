import 'package:shared_preferences/shared_preferences.dart';

import '../domain/tv_brand.dart';
import '../domain/tv_device.dart';

/// Guarda a última TV e o token/chave de pareamento de cada TV.
class TvStorage {
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<TvDevice?> lastDevice() async {
    final p = await _prefs;
    final brand = TvBrand.parse(p.getString('tv_brand'));
    final ip = p.getString('tv_ip');
    return brand == null || ip == null ? null : TvDevice(brand, ip);
  }

  Future<void> saveDevice(TvDevice d) async {
    final p = await _prefs;
    await p.setString('tv_brand', d.brand.name);
    await p.setString('tv_ip', d.ip);
    if (!d.isIr) await p.setString('tv_wifi_{d.brand.name}', d.ip);
  }

  /// Último IP (Wi-Fi) conhecido da TV desta marca, mesmo se o modo atual for IR.
  Future<String?> wifiIp(TvBrand brand) async =>
      (await _prefs).getString('tv_wifi_{brand.name}');

  Future<String?> token(String ip) async =>
      (await _prefs).getString('tv_token_$ip');

  Future<void> saveToken(String ip, String token) async =>
      (await _prefs).setString('tv_token_$ip', token);
}