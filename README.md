# Media Dashboard

Este é um projeto **Flutter Desktop** desenvolvido para exibir informações da música que está tocando no computador em tempo real.

## 🎯 Objetivo

Recuperar e apresentar na tela o nome da música, artista, álbum e capa (artwork) diretamente do player do sistema operacional.

## 🖥️ Plataformas Suportadas

- **macOS**: ✅ Implementado (via `MediaRemote` API privada)
- **Windows**: 🚧 Planejado (via `SMTC` - System Media Transport Controls)
- **Linux**: 🚧 Planejado (via `MPRIS` / `DBus`)

## 🚀 Como Funciona

A aplicação utiliza **Platform Channels** (Event Channels) para se comunicar com o código nativo de cada sistema:

1. **Flutter** inicia a escuta de eventos.
2. **Código Nativo (`Swift`, `C++`, etc)** se registra para receber notificações de mudança de mídia do sistema.
3. Quando a música muda (Spotify, Apple Music, Chrome, etc.), o código nativo extrai os metadados (Título, Artista, Capa).
4. Os dados são enviados de volta ao Flutter e exibidos na interface.

## 🛠️ Como Rodar

### Pré-requisitos
- Flutter SDK instalado.
- macOS (para testar a versão atual).

### Comandos
```bash
# Instalar dependências
flutter pub get

# Rodar no macOS
flutter run -d macos
```

## 🐛 Debugging (Atual)

Atualmente estamos em fase de verificação no macOS. Se notar que o app não mostra dados, verifique o quadrado "DEBUG INFO" na parte inferior da tela, que mostra os dados brutos recebidos do sistema.
