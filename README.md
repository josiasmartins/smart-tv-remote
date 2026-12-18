# Controle TV Samsung

App Flutter (Android) para controlar TVs Samsung (Tizen, 2016+) pela rede Wi-Fi.

## Estrutura
```
lib/
  core/theme/            tema e cores
  domain/                RemoteKey, TvStatus
  data/                  SamsungTvClient (WebSocket), TvScanner, TvStorage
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
