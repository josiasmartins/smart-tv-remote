import 'dart:async';

import '../../domain/remote_key.dart';
import '../../domain/streaming_app.dart';
import '../../domain/tv_brand.dart';
import '../../domain/tv_device.dart';
import '../../domain/tv_status.dart';
import '../tv_storage.dart';
import 'ir_driver.dart';
import 'lg_driver.dart';
import 'roku_driver.dart';
import 'samsung_driver.dart';
import 'sony_driver.dart';

/// Contrato comum a todas as marcas.
abstract class TvDriver {
  TvDriver(this.storage);

  final TvStorage storage;
  final _status = StreamController<TvStatus>.broadcast();
  TvStatus _current = TvStatus.disconnected;

  Stream<TvStatus> get statusStream => _status.stream;
  TvStatus get status => _current;

  factory TvDriver.forBrand(TvBrand brand, TvStorage storage) => switch (brand) {
        TvBrand.samsung => SamsungDriver(storage),
        TvBrand.lg => LgDriver(storage),
        TvBrand.roku => RokuDriver(storage),
        TvBrand.sony => SonyDriver(storage),
      };

  factory TvDriver.forDevice(TvDevice d, TvStorage storage) =>
      d.isIr ? IrDriver(storage, d.brand) : TvDriver.forBrand(d.brand, storage);

  void setStatus(TvStatus s) {
    _current = s;
    if (!_status.isClosed) _status.add(s);
  }

  Future<void> connect(String ip);
  void send(RemoteKey key);
  Future<void> disconnect();

  /// Abre o app na TV. Devolve false se a TV não o tem.
  Future<bool> launchApp(StreamingApp app);

  /// Digita [text] no campo de texto aberto na TV.
  Future<bool> sendText(String text);

  Future<void> dispose() async {
    await disconnect();
    await _status.close();
  }

  /// Marca a TV como conectada e lembra dela para a próxima vez.
  Future<void> markConnected(TvBrand brand, String ip) async {
    await storage.saveDevice(TvDevice(brand, ip));
    setStatus(TvStatus.connected);
  }
}