# Ventilador Remote

App Flutter (Android) para controlar um ventilador por infravermelho usando o emissor IR do celular.
Feito para o Arno Eole Ultra Torre Neo2, mas serve para qualquer ventilador com controle IR.

- Segure um botão e cole o código IR do controle original (NEC, Pronto ou bruto).
- A lupa abre o modo de descoberta, que testa códigos NEC até o ventilador reagir.

## Estrutura
```
lib/
  core/            tema
  domain/          IrCode (parse), FanButton
  data/            IrTransmitter (canal nativo), CodeStorage
  presentation/    FanPage, DiscoveryPage, widgets
android/.../MainActivity.kt   ponte com ConsumerIrManager
```

## Rodar
```
flutter pub get
flutter run --release
flutter test
```
Precisa de celular com emissor infravermelho.

## Banco de códigos
O app embute códigos de controles de ventilador do projeto [Flipper-IRDB](https://github.com/Lucaslhm/Flipper-IRDB) (pasta Fans). A tela Configurar testa o Ligar de cada controle até o ventilador reagir.
