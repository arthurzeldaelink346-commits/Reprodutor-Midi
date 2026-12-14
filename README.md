# TimbreFlow — Reprodutor MIDI para Android

Este repositório está sendo preparado para o aplicativo TimbreFlow.

## Estado atual

A primeira estrutura Flutter inclui:
- Seleção de arquivos MIDI (.mid/.midi) pelo seletor do Android.
- Reprodução usando FluidSynth via `flutter_midi_pro`.
- Importação de SoundFont SF2 e salvamento do SF2 escolhido como padrão.
- Controles básicos de reprodução, reverb e taxa de amostragem (11.025, 32.000 e 64.000 Hz).

**Importante:** esta é uma primeira base de desenvolvimento, não um APK final validado. O primeiro uso exige importar um arquivo SF2. O SoundFont padrão ainda não está incluído no repositório. A seleção de instrumento por música, restauração do SF2 original e verificação/notificação automática de atualizações ainda precisam ser implementadas e testadas.

## Compilar APK

O GitHub Actions executa `flutter create` para gerar a pasta Android, instala dependências e compila um APK. O arquivo será publicado como artefato da execução do workflow.

## Requisitos

- Flutter stable
- Android SDK / Java 17

## Privacidade

Os arquivos MIDI e SF2 são selecionados pelo seletor de arquivos do Android. O app não solicita acesso irrestrito a todo o armazenamento.

## Licenças

Confira as licenças das dependências e do SoundFont escolhido antes de redistribuir qualquer arquivo de áudio.
