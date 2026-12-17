<#
Instala a skill e o comando /digen no Claude Code e, opcionalmente, o MCP do Digen.
Uso:  powershell -ExecutionPolicy Bypass -File scripts\install.ps1 [-SemMcp]
A chave digen_xxx é pedida em entrada oculta e nunca é gravada neste repositório.
#>
param([switch]$SemMcp)
$ErrorActionPreference = 'Stop'
$root   = Split-Path -Parent $PSScriptRoot
$claude = Join-Path $env:USERPROFILE '.claude'

$skillDst = Join-Path $claude 'skills\digen-studio'
$cmdDst   = Join-Path $claude 'commands'
New-Item -ItemType Directory -Force $skillDst, $cmdDst | Out-Null
Copy-Item (Join-Path $root 'skills\digen-studio\SKILL.md') $skillDst -Force
Copy-Item (Join-Path $root 'commands\digen.md') $cmdDst -Force
Write-Host "Skill e comando /digen instalados em $claude"

if ($SemMcp) { return }
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  Write-Warning 'Comando "claude" não encontrado; instale o Claude Code e rode de novo.'; return
}
if ((claude mcp list 2>$null) -match 'digen-agent') { Write-Host 'MCP digen-agent já instalado.'; return }

Write-Host 'Crie a chave em https://agent.digen.ai/en?account=api-keys (vale 90 dias).'
$sec = Read-Host 'Cole a chave digen_xxx (entrada oculta)' -AsSecureString
$key = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
if (-not $key.StartsWith('digen_')) { throw 'A chave deve começar com digen_' }
claude mcp add --transport http --scope user digen-agent 'https://api.digen.ai/v2/gateway/agent/openapi/mcp' --header "Authorization: Bearer $key"
Remove-Variable key, sec
Write-Host 'Pronto. Reinicie o Claude Code e use /digen setup para conferir.'
