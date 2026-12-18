enum TvBrand {
  samsung('Samsung'),
  lg('LG'),
  roku('Roku'),
  sony('Sony');

  const TvBrand(this.label);
  final String label;

  static TvBrand? parse(String? name) {
    for (final b in values) {
      if (b.name == name) return b;
    }
    return null;
  }
}