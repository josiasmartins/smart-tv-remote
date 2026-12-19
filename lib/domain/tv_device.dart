import 'tv_brand.dart';

class TvDevice {
  const TvDevice(this.brand, this.ip);

  /// TV controlada por infravermelho (sem Wi-Fi).
  const TvDevice.ir(this.brand) : ip = irAddress;

  static const irAddress = 'ir';

  final TvBrand brand;
  final String ip;

  bool get isIr => ip == irAddress;

  @override
  bool operator ==(Object other) =>
      other is TvDevice && other.brand == brand && other.ip == ip;

  @override
  int get hashCode => Object.hash(brand, ip);
}