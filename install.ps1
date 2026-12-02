<#
.SYNOPSIS
  Memasang skill engineering-guardrails ke Claude Code dan/atau Codex.

.EXAMPLE
  .\install.ps1                      # pasang ke Claude Code dan Codex
  .\install.ps1 -Target codex        # hanya Codex
  .\install.ps1 -AlwaysOn            # sekaligus tambahkan aturan ke CLAUDE.md / AGENTS.md
  .\install.ps1 -Uninstall           # hapus skill (aturan always-on dihapus manual)
#>
param(
    [ValidateSet('all', 'claude', 'codex')]
    [string]$Target = 'all',
    [switch]$AlwaysOn,
    [switch]$Uninstall,
    # Untuk pengujian: ganti folder home yang dipakai.
    [string]$HomeDir = $HOME
)

$ErrorActionPreference = 'Stop'
$skillName = 'engineering-guardrails'
$source = Join-Path $PSScriptRoot "skills\$skillName"
$snippetPath = Join-Path $PSScriptRoot 'snippets\always-on.md'
$marker = '## Engineering guardrails'

$agents = @()
if ($Target -in 'all', 'claude') {
    $agents += @{ Name = 'Claude Code'; Root = Join-Path $HomeDir '.claude'; Rules = 'CLAUDE.md' }
}
if ($Target -in 'all', 'codex') {
    $agents += @{ Name = 'Codex'; Root = Join-Path $HomeDir '.codex'; Rules = 'AGENTS.md' }
}

foreach ($agent in $agents) {
    $dest = Join-Path $agent.Root "skills\$skillName"

    if ($Uninstall) {
        if (Test-Path $dest) {
            Remove-Item -Recurse -Force $dest
            Write-Host "[$($agent.Name)] skill dihapus: $dest"
        } else {
            Write-Host "[$($agent.Name)] skill tidak terpasang."
        }
        continue
    }

    if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    Copy-Item -Recurse $source $dest
    Write-Host "[$($agent.Name)] skill terpasang: $dest"

    if ($AlwaysOn) {
        $rulesFile = Join-Path $agent.Root $agent.Rules
        $existing = ''
        if (Test-Path $rulesFile) { $existing = [IO.File]::ReadAllText($rulesFile) }
        if ($existing.Contains($marker)) {
            Write-Host "[$($agent.Name)] aturan always-on sudah ada di $rulesFile"
        } else {
            $snippet = [IO.File]::ReadAllText($snippetPath)
            $prefix = ''
            if ($existing.Length -gt 0) { $prefix = "`n`n" }
            [IO.File]::AppendAllText($rulesFile, $prefix + $snippet)
            Write-Host "[$($agent.Name)] aturan always-on ditambahkan ke $rulesFile"
        }
    }
}

if (-not $Uninstall) {
    Write-Host ''
    Write-Host 'Selesai. Mulai sesi baru di agent supaya skill terbaca.'
}
