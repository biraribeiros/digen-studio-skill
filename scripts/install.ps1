<#
Instala a skill e o comando /digen no Claude Code e, opcionalmente, o MCP do Digen.

Exemplos:
  install.ps1                                         -> skill global (%USERPROFILE%\.claude), pede a chave no prompt
  install.ps1 -Destino D:\CLAUDE\.claude              -> skill nessa pasta .claude (projeto)
  install.ps1 -ArquivoChave D:\CLAUDE\keys\digen_api_key.txt -Escopo user -Forcar
        -> le a chave de um arquivo (cole no editor, sem digitar no terminal), registra o MCP
           para todas as pastas e troca o registro anterior
  install.ps1 -SemMcp                                 -> so a skill e o comando
  install.ps1 -Visivel                                -> prompt sem ocultar (se colar no terminal falhar)

Ordem de busca da chave: -ArquivoChave, $env:DIGEN_API_KEY, prompt.
A chave nunca e gravada neste repositorio.
#>
param(
  [string]$Destino = (Join-Path $env:USERPROFILE '.claude'),
  [string]$ArquivoChave,
  [ValidateSet('user','local')][string]$Escopo,
  [switch]$SemMcp,
  [switch]$Visivel,
  [switch]$Forcar,
  [switch]$ApagarArquivo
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

# claude.cmd evita o bloqueio de claude.ps1 pela politica de execucao
$cli = Get-Command claude.cmd -ErrorAction SilentlyContinue
if (-not $cli) { $cli = Get-Command claude -ErrorAction SilentlyContinue }
if (-not $cli) { Write-Warning 'Comando "claude" nao encontrado; instale o Claude Code e rode de novo.'; return }

$isGlobal = ($Destino -ieq (Join-Path $env:USERPROFILE '.claude'))
if (-not $Escopo) { $Escopo = if ($isGlobal) { 'user' } else { 'local' } }
$workDir = if ($isGlobal) { (Get-Location).Path } else { Split-Path -Parent $Destino }

Push-Location $workDir
try {
  $existe = (& $cli.Source mcp list 2>$null) -match 'digen-agent'
  if ($existe -and -not $Forcar) { Write-Host 'MCP digen-agent ja instalado. Use -Forcar para trocar a chave.'; return }

  # 1) chave
  $key = $null
  if ($ArquivoChave) {
    if (-not (Test-Path $ArquivoChave)) { throw "Arquivo nao encontrado: $ArquivoChave" }
    $key = ((Get-Content $ArquivoChave -Raw) -replace '[\s"'']', '')
  } elseif ($env:DIGEN_API_KEY) { $key = $env:DIGEN_API_KEY.Trim() }
  else {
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
  if (-not ($key -and $key.StartsWith('digen_'))) { throw 'Chave ausente ou nao comeca com digen_. Cole a chave no arquivo e use -ArquivoChave.' }
  if ($key.Length -lt 40) { Write-Warning "A chave tem so $($key.Length) caracteres; parece incompleta." }
  Write-Host "Chave lida: $($key.Length) caracteres, comeca com digen_ (valor nao exibido)."

  # 2) registrar (e trocar se -Forcar)
  if ($existe) {
    # remove o registro antigo em qualquer escopo (o erro "nao existe neste escopo" e esperado)
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    foreach ($s in 'local','user','project') { & $cli.Source mcp remove digen-agent --scope $s *> $null }
    $ErrorActionPreference = $eap
  }
  & $cli.Source mcp add --transport http --scope $Escopo digen-agent 'https://api.digen.ai/v2/gateway/agent/openapi/mcp' --header "Authorization: Bearer $key"
  Remove-Variable key

  # 3) testar
  $saida = (& $cli.Source mcp list 2>&1 | Select-String 'digen-agent') -join ' '
  if ($saida -match 'Connected') { Write-Host 'CONECTADO: chave aceita pelo Digen.' -ForegroundColor Green }
  elseif ($saida -match '401') { Write-Warning 'O Digen recusou a chave (401): invalida, revogada ou colada incompleta.' }
  else { Write-Host $saida }
  if ($ApagarArquivo -and $ArquivoChave -and ($saida -match 'Connected')) { Remove-Item $ArquivoChave -Force; Write-Host 'Arquivo da chave apagado.' }
  Write-Host "Escopo: $Escopo. Reinicie o Claude Code e use /digen setup."
} finally { Pop-Location }
