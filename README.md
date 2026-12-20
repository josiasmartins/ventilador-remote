# Ventilador

App Flutter (Android) que transforma o celular em controle remoto de um ventilador de torre
(testado com o Arno Eole Ultra Torre Neo2), usando o **emissor infravermelho (IR)** do celular.

## É infravermelho mesmo?

Sim. O app **não usa Wi-Fi nem Bluetooth**. Ele chama a API `ConsumerIrManager` do Android
(`MainActivity.kt`, canal `ventilador/ir`), que pisca o LED infravermelho do celular na
frequência de 38 kHz, com os mesmos pulsos de luz que o controle original emite.
Por isso o ventilador reage sem nenhuma conexão de rede.

Como conferir sozinho: abra a câmera do celular (a câmera frontal costuma mostrar IR),
aponte o emissor do celular para ela e toque num botão do app. Aparece uma luz roxa/branca piscando.

Requisitos: celular Android com emissor IR (alguns Xiaomi, Samsung antigos, Huawei, etc.) e
ventilador com controle infravermelho (não funciona com controles de rádio/RF).

## Como usar

1. Abra o app e toque em **Ligar/Desligar** (ou em "Configurar").
2. Aponte a ponta de cima do celular para o ventilador (cerca de 1 metro) e deixe-o ligado na tomada.
3. O app testa, um por segundo, o código de Ligar de 127 modelos conhecidos.
   Quando o ventilador reagir, toque em **FUNCIONOU!**.
4. Na tela seguinte o app reenvia o sinal. Se o ventilador não reagir, use **Anterior / Próximo**
   (você toca um pouco depois da reação, então o código certo está perto) e salve em **É esse!**.
5. Pronto: Ligar, Velocidade, Modo, Timer e Oscilar ficam disponíveis.

### Botões sem código

Se um botão não tem código no modelo detectado (por exemplo **Oscilar**), toque nele: o app
faz uma busca rápida (~20 s) só para esse botão, usando o endereço do seu controle.
Toque em **FUNCIONOU!** quando o ventilador reagir e salve.

### Botão que faz outra coisa ou nada

**Segure** o botão: o app refaz a busca do código dele.

### Se nenhum modelo reagir

Na tela de detecção use **Busca avançada**: testa códigos NEC um a um (de alguns minutos até
~30 minutos para o primeiro botão). Só funciona para controles NEC. Para outros protocolos,
capture o código do controle original com um receptor IR (ou Broadlink) e cole-o ao segurar o botão
quando o controle ainda não foi detectado.

## Como testar o app (desenvolvimento)

```powershell
flutter pub get
flutter analyze
flutter test          # decodificação NEC, códigos e banco embutido
flutter run -d <id-do-celular> --release
```

O teste real exige um celular com emissor IR e o ventilador. No emulador, o app abre mas
mostra "Este celular não tem emissor infravermelho".

## Como funciona por dentro

- `assets/fan_profiles.json`: códigos de ~128 controles do projeto
  [Flipper-IRDB](https://github.com/Lucaslhm/Flipper-IRDB) (pasta `Fans`), convertidos em pulsos.
- `lib/domain`: `IrCode` (aceita NEC, Pronto e raw), `FanProfile`, `FanButton`.
- `lib/data`: `IrTransmitter` (canal nativo), `ProfileLibrary`, `CodeStorage` (guarda o modelo e
  os códigos no aparelho).
- `lib/presentation`: `FanController`, tela principal, `DetectPage` (detecção automática),
  `SetupPage` (busca NEC de um botão; com endereço conhecido testa só 256 comandos).
- Cada toque envia o sinal **uma vez**; enviar duas vezes seguidas fazia o ventilador
  interpretar botões extras.
- Muitos controles usam NEC de 48 bits (comando e comando invertido repetidos): a busca usa esse formato.

## Limites

- Controle de rádio (RF) não é suportado.
- O app não sabe o estado do ventilador (IR é só de ida): se ligar/desligar pelo controle
  original, o app não percebe.

Códigos: Flipper-IRDB (licença do projeto original).