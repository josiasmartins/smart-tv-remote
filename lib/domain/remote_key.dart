/// Teclas do controle remoto Samsung.
enum RemoteKey {
  power('KEY_POWER'),
  up('KEY_UP'),
  down('KEY_DOWN'),
  left('KEY_LEFT'),
  right('KEY_RIGHT'),
  enter('KEY_ENTER'),
  back('KEY_RETURN'),
  home('KEY_HOME'),
  menu('KEY_MENU'),
  source('KEY_SOURCE'),
  volumeUp('KEY_VOLUP'),
  volumeDown('KEY_VOLDOWN'),
  mute('KEY_MUTE'),
  channelUp('KEY_CHUP'),
  channelDown('KEY_CHDOWN'),
  rewind('KEY_REWIND'),
  play('KEY_PLAY'),
  pause('KEY_PAUSE'),
  fastForward('KEY_FF'),
  digit0('KEY_0'),
  digit1('KEY_1'),
  digit2('KEY_2'),
  digit3('KEY_3'),
  digit4('KEY_4'),
  digit5('KEY_5'),
  digit6('KEY_6'),
  digit7('KEY_7'),
  digit8('KEY_8'),
  digit9('KEY_9');

  const RemoteKey(this.code);
  final String code;

  static RemoteKey digit(int n) => values.firstWhere((k) => k.code == 'KEY_$n');
}