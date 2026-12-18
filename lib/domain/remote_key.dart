/// Teclas universais do controle. Cada driver traduz para o protocolo da marca.
enum RemoteKey {
  power('Ligar/Desligar'),
  up('Cima'),
  down('Baixo'),
  left('Esquerda'),
  right('Direita'),
  enter('OK'),
  back('Voltar'),
  home('Início'),
  menu('Menu'),
  source('Fonte'),
  volumeUp('Volume +'),
  volumeDown('Volume -'),
  mute('Mudo'),
  channelUp('Canal +'),
  channelDown('Canal -'),
  rewind('Retroceder'),
  play('Play'),
  pause('Pausa'),
  fastForward('Avançar'),
  digit0('0'),
  digit1('1'),
  digit2('2'),
  digit3('3'),
  digit4('4'),
  digit5('5'),
  digit6('6'),
  digit7('7'),
  digit8('8'),
  digit9('9');

  const RemoteKey(this.label);
  final String label;

  static RemoteKey digit(int n) => values[digit0.index + n];

  /// Dígito 0-9 se a tecla for numérica.
  int? get digitValue => index >= digit0.index ? index - digit0.index : null;

  static RemoteKey? parse(String? name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}