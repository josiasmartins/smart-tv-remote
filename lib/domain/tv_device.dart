import 'tv_brand.dart';

class TvDevice {
  const TvDevice(this.brand, this.ip);

  final TvBrand brand;
  final String ip;

  @override
  bool operator ==(Object other) =>
      other is TvDevice && other.brand == brand && other.ip == ip;

  @override
  int get hashCode => Object.hash(brand, ip);
}