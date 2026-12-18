# Controle TV Samsung

App Flutter (Android) de controle remoto universal por Wi-Fi, com NFC.

| Marca | Protocolo | Observação |
|---|---|---|
| Samsung (Tizen 2016+) | WebSocket 8002 | aceitar o pedido na TV na 1ª vez |
| LG webOS | SSAP 3000/3001 | aceitar o pedido na TV na 1ª vez |
| Roku (TCL, Hisense...) | ECP 8060 | ativar "Controle por apps de rede" |
| Sony Bravia | IRCC HTTP | ativar Controle IP e chave PSK na TV |

## NFC
Em NFC, grave uma tag com a ação (ex.: ligar/desligar, mudo). Encostar o celular na tag abre o app e envia o comando. As tags guardam o link `tvremote://tv?brand=samsung&ip=192.168.0.20&key=power`.

## Estrutura
```
lib/
  core/theme/            tema e cores
  domain/                RemoteKey, TvStatus
  data/drivers/          um driver por marca (Samsung, LG, Roku, Sony)
  data/                  TvScanner, TvStorage, NfcService
  presentation/remote/   RemotePage, RemoteController e widgets
```

## Rodar
```
flutter pub get
flutter run          # com o celular conectado por USB (depuração USB ativa)
flutter test
```
Para regenerar o ícone: `flutter pub run flutter_launcher_icons`.

## Uso
- Toque em "Toque para conectar": o app procura a TV na rede ou você digita o IP.
- Na primeira vez, aceite o pedido na tela da TV (o token fica salvo).
- Ligar a TV desligada exige Wake-on-LAN (não incluído).

