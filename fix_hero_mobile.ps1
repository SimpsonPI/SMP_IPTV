$files = @(
  "lib\features\movies\screens\movies_screen.dart",
  "lib\features\series\screens\series_screen.dart"
)

foreach ($f in $files) {
  if (-not (Test-Path $f)) { continue }
  $c = Get-Content $f -Raw -Encoding UTF8

  $c = [regex]::Replace($c, "expandedHeight:\s*450,", "expandedHeight: MediaQuery.sizeOf(context).width < 700 ? 400 : 450,")
  $c = [regex]::Replace($c, "Image\.network\(\s*m\['stream_icon'\] \?\? '',\s*width:\s*140,", "Image.network(m['stream_icon'] ?? '', width: MediaQuery.sizeOf(context).width < 700 ? 92 : 140,")
  $c = [regex]::Replace($c, "Image\.network\(\s*s\['cover'\] \?\? '',\s*width:\s*140,", "Image.network(s['cover'] ?? '', width: MediaQuery.sizeOf(context).width < 700 ? 92 : 140,")
  $c = [regex]::Replace($c, "const SizedBox\(width: 20\),", "SizedBox(width: MediaQuery.sizeOf(context).width < 700 ? 10 : 20),")
  $c = [regex]::Replace($c, "fontSize: 32,", "fontSize: MediaQuery.sizeOf(context).width < 700 ? 20 : 32,")
  $c = [regex]::Replace($c, "maxLines: 3,", "maxLines: MediaQuery.sizeOf(context).width < 700 ? 2 : 3,")
  $c = [regex]::Replace($c, "Row\(\s*children:\s*\[\s*Container\(\s*padding:\s*const\s+EdgeInsets\.symmetric\(\s*horizontal:\s*8,\s*vertical:\s*4\),", "Wrap(spacing: 6, runSpacing: 4, children: [ Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),")
  $c = [regex]::Replace($c, "Row\(\s*children:\s*\[\s*ElevatedButton\.icon\(", "Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [ ElevatedButton.icon(")

  Set-Content -Path $f -Value $c -Encoding UTF8
  Write-Host "Ajustado: $f" -ForegroundColor Green
}