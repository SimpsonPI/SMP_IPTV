$files = @(
  "lib\features\movies\screens\movies_screen.dart",
  "lib\features\series\screens\series_screen.dart"
)

foreach ($f in $files) {
  if (-not (Test-Path $f)) { continue }
  $c = Get-Content $f -Raw -Encoding UTF8

  $c = $c -replace 'expandedHeight:\s*450,', 'expandedHeight: MediaQuery.sizeOf(context).width < 700 ? 400 : 450,'
  $c = $c -replace 'width:\s*140,\s*fit:\s*BoxFit\.cover,\s*cacheWidth:\s*140', 'width: MediaQuery.sizeOf(context).width < 700 ? 90 : 140, fit: BoxFit.cover, cacheWidth: MediaQuery.sizeOf(context).width < 700 ? 90 : 140'
  $c = $c -replace 'const SizedBox\(width:\s*20\),', 'SizedBox(width: MediaQuery.sizeOf(context).width < 700 ? 12 : 20),'
  $c = $c -replace 'Row\(children:\s*\[\s*Container\(padding:\s*const EdgeInsets\.symmetric\(horizontal:\s*8,\s*vertical:\s*4\),\s*decoration:\s*BoxDecoration\(color:\s*Colors\.deepOrange', 'Wrap(spacing: 6, runSpacing: 4, children: [ Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.deepOrange'
  $c = $c -replace 'style:\s*const TextStyle\(color:\s*Colors\.white,\s*fontSize:\s*32,\s*fontWeight:\s*FontWeight\.bold\)', 'style: TextStyle(color: Colors.white, fontSize: MediaQuery.sizeOf(context).width < 700 ? 20 : 32, fontWeight: FontWeight.bold)'
  $c = $c -replace 'maxLines:\s*3,\s*overflow:\s*TextOverflow\.ellipsis,\s*style:\s*const TextStyle\(color:\s*Colors\.grey,\s*fontSize:\s*14\)', 'maxLines: MediaQuery.sizeOf(context).width < 700 ? 2 : 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 14)'
  $c = $c -replace 'Row\(children:\s*\[\s*ElevatedButton\.icon\(style:\s*ElevatedButton\.styleFrom\(backgroundColor:\s*Colors\.deepOrange', 'Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [ ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange'

  Set-Content -Path $f -Value $c -Encoding utf8
  Write-Host "Ajustado: $f" -ForegroundColor Green
}