import 'package:shared_preferences/shared_preferences.dart';

/// Guarda o IP da última TV e o token de pareamento de cada TV.
class TvStorage {
  Future<String?> lastIp() async =>
      (await SharedPreferences.getInstance()).getString('tv_ip');

  Future<void> saveIp(String ip) async =>
      (await SharedPreferences.getInstance()).setString('tv_ip', ip);

  Future<String?> token(String ip) async =>
      (await SharedPreferences.getInstance()).getString('tv_token_$ip');

  Future<void> saveToken(String ip, String token) async =>
      (await SharedPreferences.getInstance()).setString('tv_token_$ip', token);
}