# Ventilador — controle remoto de ventilador pelo celular

App Flutter (Android) que transforma o celular em controle do ventilador (feito para o
Arno Eole Ultra Torre Neo2), usando o **emissor infravermelho** do celular. Sem Wi-Fi, sem
Bluetooth, sem nuvem.

| Primeiro uso | Procurando | Confirmando | Controle (celular real) |
|---|---|---|---|
| ![Primeiro uso](docs/screenshots/01-primeiro-uso.png) | ![Procurando](docs/screenshots/02-detectando.png) | ![Confirmando](docs/screenshots/03-confirmar.png) | ![Controle](docs/screenshots/04-controle.png) |

> Os três primeiros prints foram feitos num emulador (que não tem emissor IR, por isso o aviso
> em amarelo); o último é do celular real, já configurado.

## Sumário

1. [É infravermelho mesmo?](#é-infravermelho-mesmo)
2. [Como usar](#como-usar)
3. [Como o infravermelho funciona (a fundo)](#como-o-infravermelho-funciona-a-fundo)
4. [Como o app descobre o seu ventilador](#como-o-app-descobre-o-seu-ventilador)
5. [Botões que faltam ou erram](#botões-que-faltam-ou-erram)
6. [Como testar](#como-testar)
7. [Arquitetura do código](#arquitetura-do-código)
8. [Limites](#limites)

## É infravermelho mesmo?

Sim. O app chama a API `ConsumerIrManager` do Android (`MainActivity.kt`, canal `ventilador/ir`),
que pisca o LED infravermelho do celular a 38 kHz com o mesmo padrão de pulsos do controle
original. Não há conexão de rede: o ventilador reage a uma luz.

Para ver: aponte o emissor do celular para a câmera frontal (de outro celular) e toque num botão:
aparece uma luz roxa/branca piscando.

Requisitos: celular Android **com emissor IR** (alguns Xiaomi, Samsung antigos, Huawei...) e
ventilador com controle **infravermelho** (não funciona com controles de rádio/RF; teste:
aponte o controle original para a câmera e aperte um botão; se não houver luz, é rádio).

## Como usar

1. Abra o app e toque em **Ligar/Desligar** (ou em **Configurar**).
2. Aponte a borda de cima do celular (onde fica o emissor) para o ventilador, a ~1 metro, com
   ele ligado na tomada.
3. O app testa o "Ligar" de 128 modelos conhecidos, um por segundo. Quando o ventilador reagir,
   toque em **FUNCIONOU!**.
4. Na tela de confirmação o app reenvia o sinal. Se o ventilador não reagiu, use **Anterior /
   Próximo** (você toca um pouco depois da reação, então o certo costuma estar logo antes) e
   toque em **É esse! Salvar**.
5. Pronto. Isso é feito **uma vez só**; depois é só tocar nos botões.

## Como o infravermelho funciona (a fundo)

**Luz codificada em tempo.** O controle tem um LED que emite luz de ~940 nm. A informação não
está na cor nem na intensidade, mas em **quanto tempo** a luz fica acesa e apagada, em
microssegundos. O Android recebe exatamente isso: `transmit(38000, [9000, 4500, 560, 1690, ...])`
(aceso, apagado, aceso, apagado...).

**Portadora de 38 kHz.** Durante cada período "aceso" o LED liga e desliga ~38.000 vezes por
segundo. O sensor do ventilador só responde a essa frequência, o que o protege da luz do sol e de
lâmpadas.

**Protocolo NEC (o mais comum).**

```
 cabeçalho          bit 0         bit 1
 9000 µs aceso      560 aceso     560 aceso
 4500 µs apagado    560 apagado   1690 apagado     + 560 aceso no final
```

Bit 0 = pausa curta, bit 1 = pausa longa. Os bits saem do menos significativo para o mais
significativo. Um quadro NEC tem 32 bits: **endereço**, endereço invertido, **comando**,
comando invertido (o invertido serve para o receptor descartar quadros corrompidos).

**O seu ventilador usa 48 bits.** O código que funcionou (modelo `Generic_Floor_Fan`) é NEC com
endereço `0x01` e o par comando/inverso **repetido duas vezes**:

| Botão | Comando |
|---|---|
| Ligar/Desligar | `0x03` |
| Velocidade | `0x07` |
| Timer | `0x0B` |
| Modo | `0x0F` |

(a decodificação está em `FanController.decodeNec` e coberta por teste).

**Um quadro por toque.** Enviar o mesmo quadro duas vezes seguidas fazia o ventilador mudar a
velocidade e a oscilação junto com o Ligar (ele lia como botões extras). Agora é um quadro por
toque.

**Sem resposta.** Infravermelho é só de ida: o app não sabe se o ventilador ligou. Se você usar o
controle original, o app não percebe.

## Como o app descobre o seu ventilador

Não existe lista pública com o código da Arno, então o app usa o banco
[Flipper-IRDB](https://github.com/Lucaslhm/Flipper-IRDB) (pasta `Fans`), convertido em
`assets/fan_profiles.json` (128 controles). Cada controle é um **perfil**: o conjunto de códigos
de seus botões.

- **Detecção (`DetectPage`).** Envia o "Ligar" de cada perfil, um por segundo. O toque em
  FUNCIONOU leva ao refinamento, que começa 1 perfil antes (o seu dedo atrasa) e deixa você
  andar para frente e para trás.
- **Botão que o perfil não tem (`SetupPage`).** Como o app já sabe o **endereço** do controle,
  basta testar os 256 comandos possíveis (~25 s a 10 por segundo). A busca pula os comandos já
  usados por outros botões e começa pelos que seguem o padrão do controle (dois últimos bits
  `11`: `0x13`, `0x17`...). Os quadros usam o mesmo formato de 48 bits.
- **Armazenamento.** O perfil e os códigos achados ficam no aparelho (`SharedPreferences`).

## Botões que faltam ou erram

- **Toque** num botão sem código: abre a busca rápida só desse botão.
- **Segure** um botão (mesmo configurado): refaz a busca dele. Útil se o código do perfil não bate
  com o seu ventilador.
- O controle genérico tem **um** botão de velocidade que troca de uma velocidade para a próxima;
  por isso o app mostra "Velocidade (troca)" e não "+" e "−".
- O botão **Modo** gira por Normal, Natural e Sono, e numa dessas voltas o painel mostra a
  velocidade; parece ser o comportamento do próprio ventilador (o código é o do controle genérico detectado).

## Como testar

```powershell
flutter pub get
flutter analyze
flutter test      # decodificação NEC, parser de códigos, validade dos 128 perfis
flutter run -d <id-do-celular> --release
```

Teste real (celular com emissor IR + ventilador): faça o fluxo de "Como usar" e confira que cada
botão do app reproduz o do controle original. No emulador, o app abre e a interface funciona, mas
nenhum sinal é emitido (o app avisa que não há emissor).

Para ver as telas no emulador sem emissor, rode o app e use a detecção normalmente: ela avança
mesmo sem emissor, só que sem efeito.

## Arquitetura do código

```
lib/
  core/theme.dart            tema (verde-azulado sobre escuro)
  domain/                    IrCode (NEC, Pronto, raw), FanProfile, FanButton
  data/
    ir_transmitter.dart      canal nativo para ConsumerIrManager
    profile_library.dart     lê assets/fan_profiles.json
    code_storage.dart        perfil e códigos salvos
  presentation/
    fan_controller.dart      estado, envio, decodificação NEC
    fan_page.dart            tela principal
    detect_page.dart         detecção automática por perfis
    setup_page.dart          busca de um botão (NEC, endereço conhecido)
    widgets/                 botões e folha de colar código
android/.../MainActivity.kt  ConsumerIrManager
```

## Limites

- Controle de rádio (RF) não é suportado.
- O app não lê o estado do ventilador.
- Se nenhum dos 128 perfis reagir, use a **Busca avançada** (testa códigos NEC um a um; de alguns
  minutos a ~30 min) ou capture o código do controle com um receptor IR e cole-o.
- Celular sem emissor IR: o app avisa e não envia nada.

Códigos: Flipper-IRDB (licença do projeto original).