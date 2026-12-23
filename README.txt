# SMP IPTV

Sistema IPTV desenvolvido em **Flutter** com suporte a **Xtream Codes API** e **M3U**, reprodução de canais ao vivo, filmes, séries, futebol ao vivo, EPG (guia de programação), favoritos, controle dos pais e assistente de IA. Compatível com **Windows** e **Android**.

---

## 📱 Plataformas

| Plataforma | Status |
|---|---|
| Windows | ✅ |
| Android | ✅ |
| Android TV / TV Box | 🔄 em desenvolvimento |
| Linux | 🔄 planejado |
| Web | 🔄 planejado |

---

## 🚀 Funcionalidades

### Autenticação
- Login via Xtream Codes API
- Validação automática de credenciais
- Salvamento local de acesso (`shared_preferences`)
- Login automático
- Suporte a lista M3U

### Tela Inicial (Home)
- Carrossel de destaques com capa vertical + informações (nota, ano, sinopse)
- **Agora na TV**: programa atual dos canais (via EPG), com descrição e barra de progresso
- **Continuar assistindo** (histórico)
- **Lançamentos** (carrossel)
- **Minha Lista** (favoritos)
- **Categorias** dinâmicas do provedor
- Busca global
- Filtro de conteúdo adulto e rádio
- Deduplicação de canais

### TV Ao Vivo
- Categorias na sidebar (desktop) ou drawer (mobile)
- Grid de canais adaptativo (2 colunas no mobile / 3 no desktop)
- Busca no topo
- **Canais abertos** (carrossel) e **Filmes em exibição agora** (carrossel com pôster via TMDB)
- EPG ativo por canal (título, horário, progresso)
- Seletor de resolução (FHD/HD/SD) por canal
- Favoritos
- Filtro de adultos/rádio
- Canais sem EPG aparecem no grid (não nos destaques)
- Controle dos Pais (PIN) para categoria Adultos

### Player
- Reprodução com **MediaKit** (Android e Windows)
- Streaming direto via Xtream (`/live/`, `/movie/`, `/series/`)
- Gestos: volume, brilho, avanço/retrocesso
- Legendas
- **Faixa de EPG ao vivo**: "Você está assistindo / A seguir" + lista de programação (estilo Megapix, com blur translúcido)
- Barra de controles adaptativa (mobile: botões principais + menu "mais"; desktop/TV: todos os botões)
- Botões: resolução, grade (Ao Vivo/Filmes/Séries), lista de canais, brilho
- Reconexão automática e fallback de candidatos de URL
- Suporte a playlist (canal anterior/próximo)

### Filmes
- Carrossel "Em alta" (top por rating)
- Grid adaptativo (2 colunas mobile / 4 desktop)
- Busca e chips de categorias
- Detalhes: sinopse, elenco, diretor, gênero, ano, nota
- Favoritos
- Filtro de adultos

### Séries
- Carrossel "Em alta"
- Grid adaptativo
- Busca e categorias
- Detalhes com temporadas e episódios
- Favoritos
- Filtro de adultos
- Reprodução de episódios (URL `/series/`)

### Futebol
- Jogos de **hoje e amanhã** (ESPN Scoreboard API)
- Menu lateral retrátil (drawer) de campeonatos no mobile
- Lista vertical com data/hora, escudos, placar/VS, status (Ao Vivo / Não começou / Encerrado)
- Filtro de jogos encerrados
- Ordenação de campeonatos por relevância (Brasileirão, Premier League, Champions, La Liga, Serie A, Bundesliga, Ligue 1)
- **Classificação** (Brasileirão via API Futebol; europeias via openfootball)
- **Estatísticas ao vivo** (PitchAPI) — posse, chutes, escanteios, cartões
- Canais que exibem o jogo (via EPG + tabela de canais por liga/time)
- Cópia do link do stream do canal

### EPG (Guia de Programação)
- XMLTV com fuso horário local
- Cache em disco e atualização periódica
- Atualização reativa (stream de updates)
- Exibição na Home ("Agora na TV"), na TV Ao Vivo e no Player

### Assistente de IA
- Integração com **Google Gemini** (via `flutter_dotenv`)
- Consultas sobre futebol (ESPN) e programação

### Outros
- Splash animada com áudio
- Tema escuro com laranja (`#FF6D1A`)
- Suporte a foco D-pad (TV)
- Controle dos Pais com PIN
- Favoritos (live, filmes, séries)
- Histórico de reprodução

---

## 🛠 Tecnologias

### Flutter / Dart
```yaml
Flutter 3.x
Dart 3.x