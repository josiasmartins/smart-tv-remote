import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tv_remote/domain/remote_key.dart';
import 'package:smart_tv_remote/domain/tv_brand.dart';

void main() {
  test('digit devolve a tecla numÃ©rica certa', () {
    expect(RemoteKey.digit(7), RemoteKey.digit7);
    expect(RemoteKey.digit(0).digitValue, 0);
    expect(RemoteKey.volumeUp.digitValue, isNull);
  });

  test('parse de teclas e marcas vindas de tags NFC', () {
    expect(RemoteKey.parse('power'), RemoteKey.power);
    expect(RemoteKey.parse('xyz'), isNull);
    expect(TvBrand.parse('lg'), TvBrand.lg);
    expect(TvBrand.parse(null), isNull);
  });
}
