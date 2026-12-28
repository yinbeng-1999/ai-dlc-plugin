$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
foreach ($manifest in @('.agents/plugins/marketplace.json', '.claude-plugin/marketplace.json')) {
    $data = Get-Content -Raw -Encoding utf8 (Join-Path $root $manifest) | ConvertFrom-Json
    if ($data.name -ne 'ai-dlc-plugin' -or $data.plugins[0].name -ne 'ai-dlc') { throw "Invalid marketplace $manifest" }
    $source = $data.plugins[0].source
    if ($source -isnot [string]) { $source = $source.path }
    if (-not (Test-Path (Join-Path $root "$source/.claude-plugin/plugin.json"))) { throw "Missing plugin $source" }
}
$plugin = Join-Path $root 'plugins/ai-dlc'
foreach ($hostName in @('.claude-plugin', '.codex-plugin')) {
    $manifest = Get-Content -Raw -Encoding utf8 (Join-Path $plugin "$hostName/plugin.json") | ConvertFrom-Json
    if ($manifest.name -ne 'ai-dlc' -or -not $manifest.version) { throw "Invalid manifest $hostName" }
}
$claudeManifest = Get-Content -Raw -Encoding utf8 (Join-Path $plugin '.claude-plugin/plugin.json') | ConvertFrom-Json
$codexManifest = Get-Content -Raw -Encoding utf8 (Join-Path $plugin '.codex-plugin/plugin.json') | ConvertFrom-Json
if ($claudeManifest.version -ne $codexManifest.version) { throw 'Plugin versions differ' }
if (-not (Test-Path -LiteralPath (Join-Path $plugin $codexManifest.skills) -PathType Container)) { throw 'Missing Codex skills directory' }
$skills = @(Get-ChildItem -Directory (Join-Path $plugin 'skills'))
if ($skills.Count -eq 0) { throw 'No skills' }
foreach ($skill in $skills) {
    $content = Get-Content -Raw -Encoding utf8 (Join-Path $skill.FullName 'SKILL.md')
    if ($skill.Name -notmatch '^[a-z0-9-]+$' -or $content -notmatch ("^---\r?\nname: " + [regex]::Escape($skill.Name) + "\r?\ndescription: .+\r?\n---")) { throw "Invalid skill $($skill.Name)" }
    foreach ($match in [regex]::Matches($content, '\]\(([^)]+)\)')) {
        $target = $match.Groups[1].Value
        if ($target -match '^(https?://|#)') { continue }
        if (-not (Test-Path -LiteralPath (Join-Path $skill.FullName $target))) { throw "Missing reference $target in $($skill.Name)" }
    }
}
foreach ($json in Get-ChildItem -LiteralPath (Join-Path $plugin 'skills') -Recurse -Filter '*.json' -File) {
    Get-Content -LiteralPath $json.FullName -Raw -Encoding UTF8 | ConvertFrom-Json | Out-Null
}
foreach ($document in Get-ChildItem -LiteralPath (Join-Path $plugin 'skills') -Recurse -Filter '*.md' -File) {
    $content = Get-Content -LiteralPath $document.FullName -Raw -Encoding UTF8
    foreach ($match in [regex]::Matches($content, '\]\(([^)]+)\)')) {
        $target = $match.Groups[1].Value
        if ($target -match '^(https?://|#)') { continue }
        $target = $target.Split('#')[0]
        if (-not (Test-Path -LiteralPath (Join-Path $document.DirectoryName $target))) {
            throw "Missing reference $target in $($document.FullName)"
        }
    }
}
Write-Output "Validated manifests and $($skills.Count) skills."
