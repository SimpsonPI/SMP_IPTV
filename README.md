# SMP IPTV

Sistema IPTV desenvolvido em Flutter com suporte a **Xtream Codes API** e **M3U**,
reprodução de canais ao vivo, filmes, séries, EPG (Guia de Programação),
canais de futebol com dados da ESPN e EPG do provedor, controle dos pais
com PIN e assistente de IA integrado.

---

## 📱 Plataformas

- ✅ Windows
- ✅ Android
- 🔄 Android TV (em desenvolvimento)
- 🔄 TV Box (em desenvolvimento)

---

## 🚀 Funcionalidades

### Autenticação
- Login via **Xtream Codes API** (URL, usuário, senha)
- Login via **M3U Playlist** (link direto)
- Credenciais salvas localmente (`shared_preferences`)
- Auto-login (a splash decide a rota conforme login salvo)
- Tela de login unificada em **Ajustes**

### Navegação principal
- Shell `MainLayoutScreen` com `IndexedStack` + `BottomNavigationBar` (6 abas):
  **Ao Vivo, Filmes, Séries, Futebol, Guia, Ajustes**
- Botão flutuante abre o **Assistente SMP** (chat de IA)
- Detecção responsiva: `width < 700` **ou** `shortestSide < 600` → layout mobile

### TV ao Vivo
- Carregamento dinâmico de categorias e canais
- **Filtro de conteúdo adulto centralizado** (`AdultFilter`) — aplicado em
  canais, categorias, filmes, séries e futebol
- **Categoria restrita "Adultos"** no fim da lista, protegida por PIN
- **Busca** por nome de canal
- **Favoritos** (estrela por canal + aba "Favoritos")
- **Cache em memória** (categorias e canais ficam entre trocas de aba)
- **Detecção de mobile** separa o layout: sidebar no desktop, `Drawer` no mobile
- Canais ordenados por nome; categorias seguras filtradas na fonte

### Player (`PlayerScreen`)
Dividido em widgets pequenos e independentes:

| Widget | Responsabilidade |
| --- | --- |
| `PlayerBackground` | gradiente preto → laranja → preto |
| `PlayerTopBar` | botão voltar + título |
| `PlayerStatusOverlay` | indicador de volume/brilho |
| `PlayerVolumeDialog` | pop-up compacto de volume |
| `PlayerPlaylistSheet` | gaveta swipe-up com canais da categoria |
| `player_screen.dart` | lifecycle, `player.open`, gestos, orquestração |

Recursos:
- **Gestos**: deslizar na metade esquerda ajusta **brilho**;
  na direita ajusta **volume**; horizontal em filmes/séries avança/retrocede 10s
- **Swipe para cima** (ao vivo) abre a lista de canais da categoria
- **Botões**: play/pause, próximo/anterior, volume, legendas
- **Legendas**: lê as faixas do stream e mostra menu de seleção
- **Fundo**: gradiente laranja (5 cores) exato

### Filmes e Séries
- Lista em `GridView` responsivo (mais colunas no celular)
- **Chips horizontais** de categoria (padrão Netflix/Globoplay)
- **Tela de detalhes em hero** com:
  - fundo desfocado (`ImageFilter.blur`) da capa
  - pôster nítido à esquerda
  - título, duração, gênero, sinopse
  - botão **Assistir** e botão **Favoritar** (coração)
- **"Mais como este"** — fileira horizontal de sugestões da mesma categoria
- **Favoritos** por filme/série (aba "Favoritos" nos chips)
- **Cache em memória** (categorias e itens)
- Filtro de conteúdo adulto centralizado

### EPG (Guia de Programação)
Arquitetura **em 4 arquivos** (fatiada durante refatoração):

| Arquivo | Papel |
| --- | --- |
| `epg_models.dart` | modelo `EpgProgramItem` |
| `epg_time_parser.dart` | parse de datas XMLTV (UTC → local) + `formatHour` |
| `epg_xml_parser.dart` | parse do XMLTV (canais + programas) |
| `epg_xml_repository.dart` | download + cache + lookup |

- **Fuso horário corrigido**: datas no formato XMLTV (`YYYYMMDDHHMMSS +0000`) são
  interpretadas como UTC e convertidas para o fuso local (`toLocal()`)
- `getCurrentProgram` retorna o programa em exibição agora
- `getProgramsForChannel` retorna a grade completa
- Cache estático (o XMLTV só é baixado uma vez, exceto `forceRefresh: true`)

### Futebol Hoje
Combina **ESPN API** (fonte de jogos reais do dia) com **EPG do IPTV**
(descoberta do canal transmissor):

| Arquivo | Papel |
| --- | --- |
| `espn_service.dart` | busca os jogos de hoje na ESPN (filtra `post`) |
| `football_models.dart` | `FootballMatch` (`isLive`, `score`, `channels`, `groupName`) |
| `match_detector.dart` | detecta "é jogo de futebol" + limpa título + exclui reprises e outros esportes |
| `channel_ranker.dart` | ordena canais FHD > HD > SD e corta em 3 |
| `football_repository.dart` | orquestra: ESPN → canais do IPTV → cruzamento por times |

Regras:
- **Somente futebol**: `isSoccer` exclui NFL, NBA, boxe, vôlei, tênis, etc.
- **Sem reprises**: `isRepay` exclui "reprise", "replay", "melhores momentos", etc.
- **Diferenciação visual**:
  - **AO VIVO** — badge vermelha com placar (`1 x 0`)
  - **Hoje, HH:mm** — jogo previsto para hoje
- **Ranking**: FHD > HD > SD > resto; **máximo 3 canais por jogo**
- **Agrupamento** por competição (extraído da ESPN ou categoria)
- **Fallback**: se a ESPN não tem o jogo mas o EPG do provedor tem, aparece
  como "EPG only" (sem duplicar com os da ESPN)
- **Normalização de times**: remove acentos/pontuação, ordena par (A_B = B_A)
  para casar "Flamengo x Vasco" com "Vasco x Flamengo"

### Controle dos Pais
- PIN de 4 dígitos (hash em `shared_preferences`)
- Categorias adultas bloqueadas por categoria + lista negra de palavras
- **`AdultFilter` centralizado** (`core/utils/adult_filter.dart`) — usado em
  live, movies, series e football; alteração de palavras em 1 lugar só
- Categoria "Adultos" separada no fim, protegida por diálogo de PIN
- Detecção de canal adulto por: `is_adult == '1'`, nome do canal ou categoria

### Assistente SMP (IA)
- Botão flutuante abre chat (`AiAssistantScreen`)
- Integração com **Google Gemini** (chave via `flutter_dotenv` / `.env`)
- Usa a **API da ESPN** como contexto (jogos de hoje) antes de chamar o modelo
- Prompt com regras estritas: responder apenas com base nos dados da ESPN,
  não usar conhecimento interno
- Entende "amanhã" e "ontem" além de "hoje"

### Splash Screen
- Fundo preto
- Texto **SMP IPTV** com animação (escala + blur + opacidade) por 3s
- **Áudio de abertura** (`audioplayers`, asset `assets/audio/abertura.mp3`)
- Decide rota: `MainLayoutScreen` se logado, `SettingsScreen` se não
- Carrega `.env` no `main.dart` (via `flutter_dotenv`)

### Configurações (`SettingsScreen`)
- Alterna entre **Xtream Codes** e **M3U Playlist**
- Salva `login_type`, `url`/`server`, `username`, `password` ou `m3u_url`
- Acesso ao **Controle dos Pais**

---

## 🏗 Arquitetura

O projeto foi **fatiado por feature**, com helpers em `core/`. A regra:

> Cada arquivo tem uma responsabilidade. Regra de negócio (fuso, ranking, filtro
> adulto, detecção de jogo) vive em helper isolado; UI vive em widget próprio;
> orquestração (HTTP, cache, navegação) vive em repository/controller.

```text
lib/
├── main.dart                          # bootstrap: dotenv, MediaKit, tema
│
├── core/
│   ├── theme/
│   │   └── app_colors.dart            # cores centralizadas
│   ├── storage/
│   │   ├── parental_control_service.dart
│   │   └── favorites_service.dart
│   └── utils/
│       ├── adult_filter.dart          # filtro adulto único
│       └── stream_url_builder.dart
│
├── models/category.dart
├── services/
│   ├── xtream_service.dart
│   └── m3u_service.dart
│
└── features/
    ├── splash/screens/splash_screen.dart
    ├── dashboard/screens/main_layout_screen.dart
    ├── live_tv/
    │   ├── screens/live_tv_screen.dart
    │   └── widgets/
    │       ├── channel_list.dart
    │       ├── category_drawer.dart
    │       └── category_sidebar.dart
    ├── movies/screens/movies_screen.dart
    ├── series/screens/series_screen.dart
    ├── player/
    │   ├── screens/player_screen.dart
    │   └── widgets/
    │       ├── player_background.dart
    │       ├── player_status_overlay.dart
    │       ├── player_top_bar.dart
    │       ├── player_volume_dialog.dart
    │       └── player_playlist_sheet.dart
    ├── epg/
    │   ├── data/
    │   │   ├── epg_models.dart
    │   │   ├── epg_time_parser.dart
    │   │   ├── epg_xml_parser.dart
    │   │   └── epg_xml_repository.dart
    │   └── screens/epg_screen.dart
    ├── football/
    │   ├── data/
    │   │   ├── espn_service.dart
    │   │   ├── football_models.dart
    │   │   ├── match_detector.dart
    │   │   ├── channel_ranker.dart
    │   │   └── football_repository.dart
    │   └── screens/football_today_screen.dart
    ├── settings/screens/
    │   ├── settings_screen.dart
    │   └── parental_control_screen.dart
    └── ai/ai_assistant_screen.dart