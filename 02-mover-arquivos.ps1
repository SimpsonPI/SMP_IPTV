# SMP IPTV - Passo 2: mover arquivos existentes para features/
$ErrorActionPreference = "Stop"

if (-not (Test-Path "pubspec.yaml")) {
    Write-Host "Execute na raiz do projeto (onde esta pubspec.yaml)" -ForegroundColor Red
    exit 1
}

$moves = @(
    @{ From = "lib/screens/home_screen.dart";         To = "lib/features/auth/screens/login_screen.dart" },
    @{ From = "lib/screens/dashboard_screen.dart";    To = "lib/features/dashboard/screens/dashboard_screen.dart" },
    @{ From = "lib/screens/live_tv_screen.dart";      To = "lib/features/live_tv/screens/live_tv_screen.dart" },
    @{ From = "lib/screens/channels_screen.dart";     To = "lib/features/live_tv/screens/channels_screen.dart" },
    @{ From = "lib/screens/player_screen.dart";       To = "lib/features/player/screens/player_screen.dart" },
    @{ From = "lib/screens/futebol_hoje_screen.dart"; To = "lib/features/football/screens/football_today_screen.dart" },
    @{ From = "lib/screens/settings_screen.dart";     To = "lib/features/settings/screens/settings_screen.dart" }
)

$useGit = ((git rev-parse --is-inside-work-tree 2>$null) -eq "true")
Write-Host "Modo git: $useGit" -ForegroundColor Cyan

foreach ($m in $moves) {
    if (-not (Test-Path $m.From)) {
        Write-Host "Ignorado (nao existe): $($m.From)" -ForegroundColor Yellow
        continue
    }
    if (Test-Path $m.To) {
        Write-Host "Destino ja existe, pulando: $($m.To)" -ForegroundColor Yellow
        continue
    }
    if ($useGit) {
        git mv $m.From $m.To
    } else {
        Move-Item -Path $m.From -Destination $m.To -Force
    }
    Write-Host "  OK  $($m.From)  ->  $($m.To)" -ForegroundColor Green
}

# Remove .gitkeep em pastas que agora tem arquivos
Get-ChildItem -Path "lib/features" -Recurse -Filter ".gitkeep" -Force | ForEach-Object {
    $dir = Split-Path $_.FullName -Parent
    $hasFiles = Get-ChildItem -Path $dir -Force -File | Where-Object { $_.Name -ne '.gitkeep' }
    if ($hasFiles) {
        Remove-Item $_.FullName -Force
        Write-Host "Removido placeholder: $($_.FullName)" -ForegroundColor DarkGray
    }
}

Write-Host "Moves concluidos" -ForegroundColor Green