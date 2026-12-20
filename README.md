# Controle TV — controle remoto universal para Smart TVs

App Flutter (Android) que controla a TV pelo **Wi-Fi** (Samsung, LG, Roku e Sony) ou pelo
**infravermelho** do celular (Samsung e LG), sem precisar de rede. Tem atalhos de apps
(YouTube, Netflix, Crunchyroll), digitação por voz, teclado numérico e reconexão automática.

| Controle | Teclado numérico | Digitar por voz |
|---|---|---|
| ![Controle](docs/screenshots/01-controle.png) | ![Teclado](docs/screenshots/02-teclado-numerico.png) | ![Voz](docs/screenshots/03-voz.png) |

> O primeiro print é do celular real, conectado à TV Samsung QN43QEF1AGXZD. Os outros dois foram
> feitos num emulador (por isso as cores mudam: o Android do emulador usa outro tema dinâmico).

## Sumário

1. [Como usar](#como-usar)
2. [Wi-Fi ou infravermelho: quando cada um é usado](#wi-fi-ou-infravermelho)
3. [Como o infravermelho funciona (a fundo)](#como-o-infravermelho-funciona-a-fundo)
4. [Como o Wi-Fi funciona, marca por marca](#como-o-wi-fi-funciona-marca-por-marca)
5. [Atalhos de apps](#atalhos-de-apps)
6. [Velocidade de resposta](#velocidade-de-resposta)
7. [Arquitetura do código](#arquitetura-do-código)
8. [Como testar](#como-testar)
9. [O que foi verificado e o que não foi](#o-que-foi-verificado-e-o-que-não-foi)
10. [Limitações conhecidas](#limitações-conhecidas)

## Como usar

1. Celular e TV no mesmo Wi-Fi. Abra o app e toque na barra de status ("Toque para conectar").
2. O app procura TVs na rede. Escolha a sua (ou digite o IP e a marca).
   - **Samsung:** na primeira conexão a TV mostra um pedido de autorização; aceite uma vez.
     O app guarda o token e não pede mais.
3. A partir daí o app **reconecta sozinho** quando você volta a ele, quando o Wi-Fi cai ou
   quando a TV liga.
4. Sem Wi-Fi: na tela de conexão toque em **"Usar infravermelho (sem Wi-Fi)"** (só aparece se o
   celular tem emissor IR) e aponte o celular para a TV.

Botões: segure as setas, volume e canal para repetir, como no controle original.
Atalhos de apps ficam na faixa superior; o microfone abre o ditado por voz.

## Wi-Fi ou infravermelho

| | Wi-Fi | Infravermelho |
|---|---|---|
| Precisa de rede | sim | não |
| Precisa apontar para a TV | não | sim (linha de visão) |
| Sabe se a TV recebeu | sim | não (só vai, não volta) |
| Abre apps | sim | não, exceto pelos botões dedicados que o controle original tem |
| Digita texto (voz) | sim | não |
| Marcas | Samsung, LG, Roku, Sony | Samsung, LG |

Se você escolheu uma TV por Wi-Fi e ela fica inalcançável, o app envia o comando por
infravermelho (se a marca for suportada e o celular tiver emissor) enquanto tenta reconectar.

## Como o infravermelho funciona (a fundo)

**A luz.** O controle (e o emissor do celular) tem um LED que emite luz infravermelha, de
~940 nm, invisível a olho nu. A câmera do celular a enxerga como uma luz roxa/branca: aponte o
emissor para a câmera frontal e aperte um botão para ver.

**A portadora de 38 kHz.** Durante cada pulso "aceso", o LED não fica ligado continuamente: ele
pisca ~38.000 vezes por segundo. O receptor da TV é um sensor que só deixa passar essa
frequência, o que o protege da luz do sol e de lâmpadas. Um pulso "aceso" é, na verdade, um
trem de piscadas a 38 kHz; um pulso "apagado" é silêncio.

**A mensagem é feita de tempos.** O que se envia é uma lista de durações em microssegundos:
aceso, apagado, aceso, apagado... É exatamente o que o Android espera em
`ConsumerIrManager.transmit(frequência, padrão)`; ver `android/.../MainActivity.kt`.

**O protocolo Samsung32 (variante do NEC).** Um quadro tem:

```
 cabeçalho         bit 0       bit 1        marca final
 4500 µs aceso     560 aceso   560 aceso    560 aceso
 4500 µs apagado   560 apagado 1690 apagado
```

- Cabeçalho (4500/4500) acorda o receptor.
- Cada bit é um pulso de 560 µs seguido de pausa: **curta (560 µs) = 0, longa (1690 µs) = 1**.
- 32 bits = **endereço** (2 bytes, "qual aparelho") + **comando** (1 byte, "qual botão") +
  **comando invertido** (1 byte, checagem de erro: se não for o complemento, o receptor descarta).
- Na Samsung o endereço é `07 07` e Volume+ é o comando `07` (com `F8` de complemento).
- Um quadro dura cerca de 68 ms.

**A pegadinha da ordem dos bits (um bug que existiu aqui).** Os bits saem do **menos
significativo para o mais significativo** (LSB primeiro). As tabelas de códigos Samsung
(LIRC) são escritas ao contrário (MSB primeiro): Volume+ aparece como `E0E0E01F`, mas no ar
vai `07 07 07 F8`. O app enviava a tabela sem inverter, a TV via um código que não era nenhum
botão, e nada acontecia. A correção está em `IrDriver._rev` (`lib/data/drivers/ir_driver.dart`).
A tabela da LG já estava na ordem de transmissão e não é invertida.

**Por que nunca há confirmação.** O infravermelho é só de ida: o celular emite, mas a TV não
responde. Por isso o app não mostra "TV recebeu". Cada toque envia **um** quadro (enviar
dois seguidos pode ser lido como dois botões; foi o que aconteceu no ventilador).

**Como um controle abre um app por IR.** O controle oficial tem botões dedicados (Netflix,
Prime Video, Disney+...). Cada um é só mais um comando IR, como o Volume+. O Netflix é o comando
`F3` (`CF` na notação MSB) no padrão Samsung32 e está implementado como reserva em
`IrDriver.launchApp`. **Nos testes desta TV (QN43QEF1AGXZD, 2025) ele não abriu o Netflix**,
então o app usa o Wi-Fi primeiro e deixa o IR como último recurso. Apps sem botão dedicado
(YouTube, Crunchyroll) só podem ser abertos pelo Wi-Fi ou navegando pelos menus com as setas.

Para ver quais botões existem em cada modelo de controle, o banco
[Flipper-IRDB](https://github.com/Lucaslhm/Flipper-IRDB) (pasta `TVs/Samsung`) lista os códigos.

## Como o Wi-Fi funciona, marca por marca

- **Samsung (Tizen).** WebSocket seguro em `wss://IP:8002/api/v2/channels/samsung.remote.control`.
  Cada tecla é um `ms.remote.control` com `Cmd: Click` e `DataOfCmd: KEY_VOLUP`. Na primeira
  conexão a TV devolve um token, que o app guarda (`TvStorage`) e reenvia depois. Texto por
  voz usa `SendInputString`.
- **LG (webOS).** WebSocket SSAP em 3001/3000, com registro por chave; botões de navegação
  vão por um segundo socket de ponteiro.
- **Roku.** HTTP simples (ECP) na porta 8060: `POST /keypress/Home`.
- **Sony (Bravia).** HTTP com IRCC e chave pré-compartilhada (PSK).

A descoberta (`TvScanner`) testa as portas características de cada marca em todos os endereços
da sua sub-rede.

## Atalhos de apps

- **YouTube e Netflix** abrem por **DIAL** (porta 8080 da TV Samsung), um protocolo aberto que não
  pede senha: `POST http://IP:8080/ws/app/Netflix`. O YouTube só aceita o pedido se vier com o
  cabeçalho `Origin: package:com.google.android.youtube`; sem ele a TV responde 403.
- O app **confere** se o app realmente abriu (lê o estado `running` do DIAL) antes de dizer
  "Abrindo...".
- **No modo infravermelho** o app guarda o IP Wi-Fi da última conexão (e procura a TV na rede se
  ele mudou) para abrir apps mesmo com o controle em modo IR.
- **Crunchyroll:** nesta TV o DIAL responde "ok" mas o app não abre (o estado continua
  `stopped`), e a TV 2025 ignora os comandos de abrir app por WebSocket. Não há como abri-lo
  direto; o app leva você ao menu inicial (Home) para escolher.

## Velocidade de resposta

O controle oficial parece mais rápido por três motivos, e dois deles foram atacados:

1. **O toque esperava o dedo soltar.** Antes, os botões usavam `onTap`, que só dispara quando você
   levanta o dedo (e depois de o Flutter decidir que não era arrastar). Agora `FastTap`
   (`lib/presentation/remote/widgets/fast_tap.dart`) dispara no instante em que o dedo **encosta**
   (`onPointerDown`).
2. **Segurar repete.** Com o dedo parado, volume, canal e setas repetem a cada 160 ms depois de
   450 ms, como no controle original (antes era preciso tocar repetidamente).
3. **O sinal em si.** Um quadro IR leva ~68 ms para ser emitido e o Android tem alguma latência
   interna para o emissor. Isso é físico e não dá para reduzir no app. Por Wi-Fi, o comando
   viaja numa conexão já aberta, sem custo de conexão por toque.

## Arquitetura do código

```
lib/
  core/theme/            tema (Material 3, escuro)
  domain/                regras puras: RemoteKey, TvBrand, TvDevice, TvStatus, StreamingApp
  data/
    tv_scanner.dart      descobre TVs na rede
    tv_storage.dart      última TV, tokens, último IP Wi-Fi por marca
    drivers/             um driver por marca (Samsung, LG, Roku, Sony) + IrDriver
  presentation/remote/   RemoteController (estado, reconexão), página e widgets
android/.../MainActivity.kt   ponte para ConsumerIrManager (canal smart_tv_remote/ir)
```

Cada marca implementa `TvDriver` (`connect`, `send`, `launchApp`, `sendText`). O
`RemoteController` escolhe o driver, reconecta com espera crescente (até 6 tentativas, depois
reprocura a TV na rede) e faz o fallback para IR.

Links `tvremote://tv?brand=samsung&ip=192.168.1.7&key=power` (ou `&app=netflix`, ou `ip=ir`)
abrem o app e executam a ação; são úteis para automação e testes.

## Como testar

```powershell
flutter pub get
flutter analyze
flutter test                      # testes de unidade (teclas e parsing)
flutter run -d <id-do-celular> --release
```

Teste manual sugerido (celular + TV Samsung):

1. **Wi-Fi:** conecte, toque Volume+ e veja o volume subir. Para conferir sem olhar a TV:
   `GET http://IP:9197/upnp/control/RenderingControl1` com a ação `GetVolume`.
2. **Infravermelho:** escolha "Usar infravermelho", aponte e toque Volume+/Volume−; o volume muda
   e volta. Teste o Ligar com a TV em espera.
3. **Apps:** toque YouTube e Netflix; o estado em `GET http://IP:8080/ws/app/YouTube` passa a
   `running`.
4. Por linha de comando (celular no USB):

```powershell
adb shell "am start -a android.intent.action.VIEW -d 'tvremote://tv?brand=samsung&ip=ir&key=volumeUp' com.josias.samsung_remote"
```

Dica: o emulador do Android serve para ver a interface, mas não tem emissor IR nem sua TV.

## O que foi verificado e o que não foi

Na TV Samsung QN43QEF1AGXZD (2025), por um celular Xiaomi com emissor IR:

| Recurso | Resultado |
|---|---|
| Volume+/− por Wi-Fi | verificado (volume lido pela rede) |
| Volume+/− por IR | verificado (30 → 33 → 30) |
| Ligar por IR | funcionou (TV em espera passou a responder na rede) |
| YouTube / Netflix por atalho | verificado (estado `running` no DIAL), inclusive no modo IR |
| Crunchyroll por atalho | **não funciona** nesta TV |
| Canal +/− | enviado, **não confirmado** (só muda canal em TV aberta/antena) |
| Netflix pelo código IR dedicado | **não funcionou** nesta TV |
| Voz, LG, Roku, Sony | implementados, sem hardware para testar |

## Limitações conhecidas

- Infravermelho exige emissor no celular e linha de visão com a TV.
- Crunchyroll não abre por atalho nesta TV.
- LG, Roku e Sony não foram testados em aparelhos reais.
- O app não lê o estado da TV (ligada, volume) por IR.

Códigos IR de referência: Flipper-IRDB e LIRC (Samsung32).