/// Apps com atalho na tela do controle.
enum StreamingApp {
  youtube('YouTube'),
  netflix('Netflix'),
  crunchyroll('Crunchyroll');

  const StreamingApp(this.label);
  final String label;

  /// O nome do app instalado na TV contém este texto?
  bool matches(String title) =>
      title.toLowerCase().contains(label.toLowerCase());
}