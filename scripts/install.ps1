<#
Instala a skill e o comando /digen no Claude Code e, opcionalmente, o MCP do Digen.

Exemplos:
  install.ps1                              -> instala em %USERPROFILE%\.claude (global)
  install.ps1 -Destino D:\CLAUDE\.claude   -> instala nessa pasta .claude (projeto); o MCP fica so nesse projeto
  install.ps1 -SemMcp                      -> so a skill e o comando
  install.ps1 -Visivel                     -> mostra a chave ao colar (use se a entrada oculta falhar)

A chave digen_xxx vem de $env:DIGEN_API_KEY ou e pedida no prompt. Nunca e gravada neste repositorio.
#>
param(
  [string]$Destino = (Join-Path $env:USERPROFILE '.claude'),
  [switch]$SemMcp,
  [switch]$Visivel
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Destino = [IO.Path]::GetFullPath($Destino)

$skillDst = Join-Path $Destino 'skills\digen-studio'
$cmdDst   = Join-Path $Destino 'commands'
New-Item -ItemType Directory -Force $skillDst, $cmdDst | Out-Null
Copy-Item (Join-Path $root 'skills\digen-studio\SKILL.md') $skillDst -Force
Copy-Item (Join-Path $root 'commands\digen.md') $cmdDst -Force
Write-Host "Skill e comando /digen instalados em $Destino"

if ($SemMcp) { return }
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  Write-Warning 'Comando "claude" nao encontrado; instale o Claude Code e rode de novo.'; return
}

# Pasta-projeto = pai de uma pasta .claude que nao seja a do usuario; senao escopo global.
$isGlobal = ($Destino -ieq (Join-Path $env:USERPROFILE '.claude'))
$scope = if ($isGlobal) { 'user' } else { 'local' }
$workDir = if ($isGlobal) { (Get-Location).Path } else { Split-Path -Parent $Destino }

Push-Location $workDir
try {
  if ((claude mcp list 2>$null) -match 'digen-agent') { Write-Host 'MCP digen-agent ja instalado.'; return }

  $key = $env:DIGEN_API_KEY
  if (-not $key) {
    Write-Host 'Crie a chave em https://agent.digen.ai/en?account=api-keys (vale 90 dias).'
    for ($i = 1; $i -le 3 -and -not ($key -and $key.StartsWith('digen_')); $i++) {
      if ($Visivel) { $key = Read-Host 'Cole a chave digen_xxx' }
      else {
        $sec = Read-Host 'Cole a chave digen_xxx (entrada oculta; nada aparece ao colar)' -AsSecureString
        $key = [System.Net.NetworkCredential]::new('', $sec).Password
      }
      $key = "$key".Trim()
      if (-not $key.StartsWith('digen_')) { Write-Warning "Entrada invalida ($($key.Length) caracteres). Tentativa $i de 3." }
    }
  }
  if (-not ($key -and $key.StartsWith('digen_'))) { throw 'Chave nao informada. Rode de novo com -Visivel.' }

  claude mcp add --transport http --scope $scope digen-agent 'https://api.digen.ai/v2/gateway/agent/openapi/mcp' --header "Authorization: Bearer $key"
  Remove-Variable key
  Write-Host "MCP instalado (escopo $scope, pasta $workDir). Reinicie o Claude Code e use /digen setup."
} finally { Pop-Location }
