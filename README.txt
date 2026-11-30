# SMP IPTV

Sistema IPTV desenvolvido em Flutter com suporte a Xtream Codes API, reprodução de canais ao vivo, autenticação, busca de canais e compatibilidade com Windows e Android.

## 📱 Plataforma

- ✅ Windows
- ✅ Android
- 🔄 Android TV (em desenvolvimento)
- 🔄 TV Box (em desenvolvimento)
- 🔄 Linux (planejado)
- 🔄 Web (planejado)

---

## 🚀 Funcionalidades

### Autenticação

- Login via Xtream Codes API
- Validação automática de credenciais
- Salvamento local de acesso
- Login automático

### TV Ao Vivo

- Carregamento dinâmico de categorias
- Listagem de canais
- Exibição de logotipos
- Busca de canais
- Reprodução em tempo real

### Player

- Reprodução utilizando MediaKit
- Streaming direto via Xtream
- Compatível com Android e Windows

### Navegação

- Dashboard principal
- TV Ao Vivo
- Filmes (estrutura criada)
- Séries (estrutura criada)
- Futebol Hoje
- Configurações

---

## 🛠 Tecnologias Utilizadas

### Flutter

```yaml
Flutter 3.x
Dart 3.x
```

### Dependências

```yaml
http
provider
shared_preferences
media_kit
media_kit_video
media_kit_libs_video
```

---

## 🏗 Arquitetura

```text
Login
 ├── Dashboard
 │
 ├── TV Ao Vivo
 │    ├── Categorias
 │    ├── Lista de canais
 │    └── Player
 │
 ├── Filmes
 │
 ├── Séries
 │
 ├── Futebol Hoje
 │
 └── Configurações
```

---

## 📂 Estrutura do Projeto

```text
lib
│
├── main.dart
│
├── screens
│   ├── home_screen.dart
│   ├── dashboard_screen.dart
│   ├── live_tv_screen.dart
│   ├── channels_screen.dart
│   ├── player_screen.dart
│   ├── futebol_hoje_screen.dart
│   └── settings_screen.dart
│
└── services
    └── xtream_service.dart
```

---

## 🔐 Segurança

- Credenciais armazenadas localmente
- Comunicação via Xtream API
- Futuro suporte a Controle dos Pais

---

## 🎯 Roadmap

### Versão Atual

- [x] Login Xtream
- [x] Categorias
- [x] Canais
- [x] Busca
- [x] Reprodução
- [x] Android
- [x] Windows

### Próximas Funcionalidades

- [ ] Controle dos Pais
- [ ] Favoritos
- [ ] Guia de Programação (EPG)
- [ ] Atualização automática
- [ ] Android TV
- [ ] Tema escuro
- [ ] Histórico de reprodução
- [ ] Continuação automática do último canal
- [ ] Multi-perfil

---

## 📸 Screenshots

### Login

Adicionar captura de tela.

### Dashboard

Adicionar captura de tela.

### TV Ao Vivo

Adicionar captura de tela.

### Player

Adicionar captura de tela.

---

## ⚙ Instalação

### Clonar repositório

```bash
git clone https://github.com/SimpsonPI/SMP_IPTV.git
```

### Entrar no projeto

```bash
cd SMP_IPTV
```

### Instalar dependências

```bash
flutter pub get
```

### Executar

```bash
flutter run
```

---

## 📦 Gerar APK

```bash
flutter build apk --release
```

APK gerado em:

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## 🤝 Contribuição

Pull requests são bem-vindos.

Para mudanças importantes, abra uma Issue primeiro para discutirmos a proposta.

---

## 📄 Licença

Projeto para fins educacionais e de demonstração tecnológica.

O usuário é responsável pelo uso de conteúdos e serviços IPTV de acordo com a legislação aplicável.

---

## 👨‍💻 Autor

SimpsonPI

GitHub:
https://github.com/SimpsonPI

Projeto desenvolvido com Flutter e Dart.