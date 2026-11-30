# SMP IPTV - Passo 3: corrigir imports (relativos -> package + remapeamento)
$ErrorActionPreference = "Stop"

if (-not (Test-Path "pubspec.yaml")) {
    Write-Host "Execute na raiz do projeto" -ForegroundColor Red
    exit 1
}

$pkgName = ((Get-Content "pubspec.yaml" | Select-String -Pattern '^name:\s*(.+)$').Matches)[0].Groups[1].Value.Trim()
Write-Host "Pacote: $pkgName" -ForegroundColor Cyan

# Mapa: caminho NOVO (relativo a lib/) -> caminho ANTIGO (relativo a lib/)
$oldPaths = @{
    "features/auth/screens/login_screen.dart"                = "screens/home_screen.dart"
    "features/dashboard/screens/dashboard_screen.dart"       = "screens/dashboard_screen.dart"
    "features/live_tv/screens/live_tv_screen.dart"           = "screens/live_tv_screen.dart"
    "features/live_tv/screens/channels_screen.dart"          = "screens/channels_screen.dart"
    "features/player/screens/player_screen.dart"             = "screens/player_screen.dart"
    "features/football/screens/football_today_screen.dart"   = "screens/futebol_hoje_screen.dart"
    "features/settings/screens/settings_screen.dart"         = "screens/settings_screen.dart"
}

# Mapa: caminho ANTIGO (relativo a lib/) -> caminho NOVO
$remap = @{
    "screens/home_screen.dart"          = "features/auth/screens/login_screen.dart"
    "screens/dashboard_screen.dart"     = "features/dashboard/screens/dashboard_screen.dart"
    "screens/live_tv_screen.dart"       = "features/live_tv/screens/live_tv_screen.dart"
    "screens/channels_screen.dart"      = "features/live_tv/screens/channels_screen.dart"
    "screens/player_screen.dart"        = "features/player/screens/player_screen.dart"
    "screens/futebol_hoje_screen.dart"  = "features/football/screens/football_today_screen.dart"
    "screens/settings_screen.dart"      = "features/settings/screens/settings_screen.dart"
}

$libRoot = (Resolve-Path "lib").Path

Get-ChildItem -Path "lib" -Recurse -Filter "*.dart" | ForEach-Object {
    $file = $_.FullName
    $currentPath = ($file.Substring($libRoot.Length + 1)) -replace '\\','/'

    $oldPathInLib = if ($oldPaths.ContainsKey($currentPath)) { $oldPaths[$currentPath] } else { $currentPath }
    $oldDirInLib = Split-Path $oldPathInLib -Parent
    if ($null -eq $oldDirInLib) { $oldDirInLib = "" }
    $oldDirInLib = $oldDirInLib -replace '\\','/'

    $content = [System.IO.File]::ReadAllText($file)
    $original = $content

    # --- 1) converter relativos -> package (usando o diretorio ANTIGO) ---
    $pattern = "(?<=(?:import|export|part)\s+['""])(\.[^'""]+)(?=['""])"
    $relMatches = [regex]::Matches($content, $pattern)
    foreach ($m in $relMatches) {
        $oldRel = $m.Groups[1].Value
        $oldAbs = if ($oldDirInLib) { "$oldDirInLib/$oldRel" } else { $oldRel }

        # normaliza ../ e ./
        $parts = @()
        foreach ($p in $oldAbs -split '/') {
            if ($p -eq '..') { if ($parts.Count -gt 0) { $parts = $parts[0..($parts.Count - 2)] } }
            elseif ($p -ne '.' -and $p -ne '') { $parts += $p }
        }
        $normalized = $parts -join '/'

        $newPath = if ($remap.ContainsKey($normalized)) { $remap[$normalized] } else { $normalized }
        $newImport = "package:$pkgName/$newPath"

        $content = $content -replace "(?<=import\s+['""])$([regex]::Escape($oldRel))(?=['""])", $newImport
        $content = $content -replace "(?<=export\s+['""])$([regex]::Escape($oldRel))(?=['""])", $newImport
        $content = $content -replace "(?<=part\s+['""])$([regex]::Escape($oldRel))(?=['""])", $newImport
    }

    # --- 2) remapear package imports que ja existiam ---
    foreach ($key in $remap.Keys) {
        $content = $content.Replace("package:$pkgName/$key", "package:$pkgName/$($remap[$key])")
    }

    if ($content -ne $original) {
        [System.IO.File]::WriteAllText($file, $content)
        Write-Host "  editado: $currentPath" -ForegroundColor Green
    }
}

Write-Host "Imports corrigidos" -ForegroundColor Green