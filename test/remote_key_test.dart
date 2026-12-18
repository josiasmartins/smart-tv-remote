import 'package:flutter_test/flutter_test.dart';
import 'package:samsung_remote/domain/remote_key.dart';

void main() {
  test('digit devolve o código KEY_n', () {
    expect(RemoteKey.digit(7).code, 'KEY_7');
  });

  test('códigos seguem o padrão Samsung', () {
    expect(RemoteKey.volumeUp.code, 'KEY_VOLUP');
    expect(RemoteKey.enter.code, 'KEY_ENTER');
  });
}