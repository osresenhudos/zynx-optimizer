<#
  Zynx Optimizer - otimizador gratuito, aberto e transparente para Windows 10/11
  Copyright (C) 2026 ZynxOptimizer <https://github.com/ZynxOptimizer/zynx-optimizer>

  MODIFICAO (AGPLv3, secao 5): em 18/12/2026 este arquivo foi alterado por
  ZynxOptimizer para reformular a interface do terminal (tema, paineis, cores,
  prompts e assets visuais). A logica dos ajustes de sistema NAO foi alterada.
  Veja o arquivo NOTICE.md.

  Este programa é software livre: você pode redistribuí-lo e/ou modificá-lo
  sob os termos da GNU Affero General Public License, versão 3, publicada
  pela Free Software Foundation.

  Este programa é distribuído na esperança de que seja útil, mas SEM NENHUMA
  GARANTIA; sem mesmo a garantia implícita de COMERCIABILIDADE ou ADEQUAÇÃO A
  UM PROPÓSITO PARTICULAR. Veja a GNU AGPL para mais detalhes.
  Você deve ter recebido uma cópia da GNU AGPL junto com este programa
  (arquivo LICENSE). Se não, veja <https://www.gnu.org/licenses/>.

  SPDX-License-Identifier: AGPL-3.0-only

  - Código aberto: tudo que ele faz está escrito neste arquivo.
  - Sem login, sem conta, sem telemetria. Funciona offline; só DNS/ping/winget usam a internet, e só quando você pede.
  - Antes de mexer em qualquer valor do registro, serviço ou tarefa agendada,
    guarda o original: o DESFAZER restaura exatamente como estava.
  - Modo SIMULAR: mostra o que mudaria sem alterar nada.
  - NÃO promete FPS. O ganho depende do seu PC. Meça antes e depois.

  Ajustes em 3 níveis:
    Nível 1 = seguro (pacote recomendado)
    Nível 2 = avançado (mexe em serviços, telemetria, visual; ainda reversível)
    Nível 3 = opcional (varia por PC, ou troca segurança/conforto por desempenho)
#>

$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$Versao = '1.1.2'
$RepoUrl = 'https://github.com/ZynxOptimizer/zynx-optimizer'

# ============================================================================
#  CAMADA VISUAL - tema, cores, painéis e indicadores
#  Toda a lógica de otimização continua exatamente igual: aqui só muda a cara.
# ============================================================================
$ESC = [char]27
$C = @{
    Brand  = '#A78BFA'   # lilás (identidade)
    Accent = '#22D3EE'   # ciano
    Ok     = '#34D399'   # verde
    Warn   = '#FBBF24'   # âmbar
    Err    = '#F87171'   # vermelho
    Text   = '#E2E8F0'   # texto principal
    Muted  = '#94A3B8'   # texto secundário
    Dim    = '#475569'   # bordas
    Line   = '#334155'   # divisórias
}
$script:UiAnsi = $false
$UiW = 78

function Enable-Vt {
    try {
        $src = @'
using System;
using System.Runtime.InteropServices;
public static class ZynxVt {
    [DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int n);
    [DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out uint m);
    [DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, uint m);
}
'@
        if (-not ('ZynxVt' -as [type])) { Add-Type -TypeDefinition $src -ErrorAction Stop }
        foreach ($h in @(-11, -12)) {
            $handle = [ZynxVt]::GetStdHandle($h)
            $mode = [uint32]0
            if ([ZynxVt]::GetConsoleMode($handle, [ref]$mode)) {
                [void][ZynxVt]::SetConsoleMode($handle, ($mode -bor 0x0004))
            }
        }
        $script:UiAnsi = $true
    } catch { $script:UiAnsi = $false }
}

# Pinta um texto em uma cor hex (com graceful fallback se ANSI não estiver disponível)
function P([string]$hex, [string]$text, [switch]$Bold) {
    if (-not $script:UiAnsi -or [string]::IsNullOrEmpty($text)) { return $text }
    $h = $hex.TrimStart('#')
    if ($h.Length -ne 6) { return $text }
    try {
        $r = [Convert]::ToInt32($h.Substring(0, 2), 16)
        $g = [Convert]::ToInt32($h.Substring(2, 2), 16)
        $b = [Convert]::ToInt32($h.Substring(4, 2), 16)
    } catch { return $text }
    $pre = if ($Bold) { "$ESC[1;38;2;$r;$g;${b}m" } else { "$ESC[38;2;$r;$g;${b}m" }
    return "$pre$text$ESC[0m"
}

# Escrita direta (sem passar pelo wrapper de cores abaixo)
function Ui([string]$text, [string]$hex = '', [switch]$Bold, [switch]$NoNewline) {
    if (-not $hex) { $hex = $C.Text }
    Microsoft.PowerShell.Utility\Write-Host (P $hex $text -Bold:$Bold) -NoNewline:$NoNewline
}

# Wrapper global: mapeia as cores antigas para a nova paleta em TODO o script.
# Assim nenhuma mensagem antiga fica com a cara do PowerShell padrão.
function Write-Host {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true)] [AllowNull()][object]$Object,
        [ConsoleColor]$ForegroundColor = [ConsoleColor]::White,
        [ConsoleColor]$BackgroundColor,
        [switch]$NoNewline,
        [switch]$Separator,
        [Parameter(ValueFromRemainingArguments = $true)][object[]]$Rest
    )
    begin   { $buf = @() }
    process { $buf += $Object }
    end {
        $parts = @()
        foreach ($o in $buf) { if ($null -ne $o) { $parts += [string]$o } }
        foreach ($o in $Rest) { if ($null -ne $o) { $parts += [string]$o } }
        $text = $parts -join $(if ($Separator) { ' ' } else { '' })
        $hex = switch ($ForegroundColor.ToString()) {
            'Cyan'     { $C.Accent }
            'Green'    { $C.Ok }
            'Yellow'   { $C.Warn }
            'Red'      { $C.Err }
            'Magenta'  { $C.Brand }
            'Gray'     { $C.Muted }
            'DarkGray' { $C.Dim }
            default    { $C.Text }
        }
        Microsoft.PowerShell.Utility\Write-Host (P $hex $text) -NoNewline:$NoNewline
    }
}

function Init-UI {
    Enable-Vt
    try { $Host.UI.RawUI.WindowTitle = "Zynx Optimizer $Versao" } catch { }
    try {
        $sz = $Host.UI.RawUI.WindowSize
        if ($sz.Width -lt 110) { $sz.Width = 110; $Host.UI.RawUI.WindowSize = $sz }
    } catch { }
}
Init-UI

function Fit([string]$t, [int]$n) {
    if ($null -eq $t) { $t = '' }
    if ($t.Length -gt $n) { return $t.Substring(0, [math]::Max(0, $n - 1)) + '…' }
    return $t.PadRight($n)
}
function Ui-Rule([string]$hex = '', [int]$w = 0) {
    if ($w -le 0) { $w = $UiW }
    Ui ('─' * $w) $(if ($hex) { $hex } else { $C.Line })
}
function Ui-Header([string]$title, [string]$sub = '') {
    Ui ''
    Ui ('┌' + ('─' * ($UiW - 2)) + '┐') $C.Line
    Ui ('│  ' + (Fit $title ($UiW - 4)) + '│') $C.Accent -Bold
    if ($sub) { Ui ('│  ' + (Fit $sub ($UiW - 4)) + '│') $C.Muted }
    Ui ('└' + ('─' * ($UiW - 2)) + '┘') $C.Line
}
function Ui-Section([string]$title) {
    Ui ''
    $t = "  ── $title "
    Ui $t $C.Brand -Bold -NoNewline
    Ui ('─' * [math]::Max(0, $UiW - $t.Length)) $C.Line
}
function Ui-MenuItem([string]$key, [string]$label, [string]$hint = '') {
    Ui '   [' $C.Dim -NoNewline
    Ui $key.PadLeft(2) $C.Accent -Bold -NoNewline
    Ui ']  ' $C.Dim -NoNewline
    if ($hint) {
        Ui (Fit $label 40) $C.Text -NoNewline
        Ui $hint $C.Muted
    } else { Ui $label $C.Text }
}
function Ui-Status([string]$label, [string]$value, [string]$hex = '') {
    Ui ("   {0,-26}" -f $label) $C.Muted -NoNewline
    Ui $value $(if ($hex) { $hex } else { $C.Text })
}
function Ui-Ok([string]$m)   { Ui ("  ✔  $m") $C.Ok }
function Ui-Warn([string]$m) { Ui ("  !  $m") $C.Warn }
function Ui-Err([string]$m)  { Ui ("  ×  $m") $C.Err }
function Ui-Info([string]$m) { Ui ("  ›  $m") $C.Accent }
function Ui-Prompt([string]$text) {
    Ui ("`n  ❯  $text : ") $C.Accent -Bold -NoNewline
    return Read-Host
}
function Ui-Progress([int]$at, [int]$total, [string]$label) {
    $w = 22
    $filled = if ($total -gt 0) { [int][math]::Round($w * $at / $total) } else { 0 }
    $bar = ('█' * $filled) + ('░' * ($w - $filled))
    Ui ("   [$bar] {0}/{1}  " -f $at, $total) $C.Brand -NoNewline
    Ui $label $C.Text
}
function Ui-Logo {
    # ZYNX - confira: 1a letra = Z (nao Y), 2a = Y (nao U)
    $art = @'
███████╗██╗   ██╗███╗   ██╗██╗  ██╗
    ██╔╝╚██╗ ██╔╝████╗  ██║╚██╗██╔╝
   ██╔╝  ╚████╔╝ ██╔██╗ ██║ ╚███╔╝
  ██╔╝    ╚██╔╝  ██║╚██╗██║ ██╔██╗
 ██╔╝      ██║   ██║ ╚████║██╔╝ ██╗
██╔╝       ██║   ██║  ╚██║██╔╝ ██║
███████╝   ██║   ╚═╝   ╚═╝╚═╝  ╚═╝
'@
    $tons = @($C.Brand, $C.Brand, $C.Accent, $C.Accent, $C.Ok, $C.Ok, $C.Ok)
    $i = 0
    foreach ($line in ($art -split "`r?`n")) {
        if (-not $line) { continue }
        Ui $line $tons[$i % $tons.Count] -Bold
        $i++
    }
}

# ---------------------------------------------------------------- Administrador
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Pedindo permissão de administrador (necessária para alguns ajustes)...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

# ---------------------------------------------------------------- Pastas e estado
$Base      = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'ZynxOptimizer'
New-Item -ItemType Directory -Force -Path $Base | Out-Null
$UndoFile  = Join-Path $Base 'desfazer.json'
$PowerFile = Join-Path $Base 'plano-energia-original.txt'
$LogFile   = Join-Path $Base 'registro.log'
$script:Simular = $false
$GuidAlto  = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'

function Log($msg) {
    Add-Content -Path $LogFile -Value ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $msg) -Encoding UTF8
}
function Wait-Enter { Ui ''; [void](Ui-Prompt 'Enter para voltar ao menu') }
function Ask($pergunta) {
    $r = Ui-Prompt "$pergunta (s/n)"
    return ($r -match '^[sSyY]')
}

# ---------------------------------------------------------------- Desfazer
function Load-Undo {
    if (-not (Test-Path $UndoFile)) { return @() }
    $raw = Get-Content $UndoFile -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
    return @($raw | ConvertFrom-Json)
}
function Save-Undo($lista) {
    ConvertTo-Json -InputObject @($lista) -Depth 4 | Set-Content -Path $UndoFile -Encoding UTF8
}
function Get-Kind($u) { if ($u.Kind) { return $u.Kind } else { return 'reg' } }

# guarda o original uma única vez (a primeira), para o desfazer voltar ao estado de verdade
function Remember($entrada) {
    $undo = New-Object System.Collections.ArrayList
    foreach ($u in (Load-Undo)) { [void]$undo.Add($u) }
    $chave = '{0}|{1}|{2}' -f $entrada.Kind, $entrada.Path, $entrada.Name
    $ja = $undo | Where-Object { ('{0}|{1}|{2}' -f (Get-Kind $_), $_.Path, $_.Name) -eq $chave }
    if (-not $ja) { [void]$undo.Add($entrada); Save-Undo $undo }
}

function Set-Reg($Path, $Name, $Value, $Type) {
    if (-not $Type) { $Type = 'DWord' }
    $existia = $false; $antigo = $null; $tipoAntigo = $null
    if (Test-Path $Path) {
        $chave = Get-Item $Path
        if ($chave.GetValueNames() -contains $Name) {
            $existia    = $true
            $antigo     = $chave.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
            $tipoAntigo = $chave.GetValueKind($Name).ToString()
        }
    }
    $de = if (-not $existia) { '(não existia)' } elseif ($antigo -is [array]) { ($antigo -join ',') } else { "$antigo" }
    $para = if ($Value -is [array]) { ($Value -join ',') } else { "$Value" }
    Write-Host ("   {0} | {1}: {2} -> {3}" -f $Path, $Name, $de, $para) -ForegroundColor Gray
    if ($script:Simular) { return }

    try {
        Remember ([pscustomobject]@{ Kind = 'reg'; Path = $Path; Name = $Name; Existed = $existia; OldValue = $antigo; OldType = $tipoAntigo })
        if (-not (Test-Path $Path)) { New-Item -Path $Path -Force -ErrorAction Stop | Out-Null }
        New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force -ErrorAction Stop | Out-Null
        Log "REG  $Path | $Name : $de -> $para"
    } catch {
        Write-Host "   ! Falhou: $($_.Exception.Message)" -ForegroundColor Red
        Log "ERRO $Path | $Name : $($_.Exception.Message)"
    }
}

function Set-TaskOff($TaskPath, $TaskName) {
    $t = Get-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $t) { return }
    Write-Host ("   tarefa agendada: {0}{1} -> desativada" -f $TaskPath, $TaskName) -ForegroundColor Gray
    if ($script:Simular) { return }
    try {
        Remember ([pscustomobject]@{ Kind = 'task'; Path = $TaskPath; Name = $TaskName; Existed = ($t.State -ne 'Disabled'); OldValue = $null; OldType = $null })
        Disable-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction Stop | Out-Null
        Log "TASK $TaskPath$TaskName desativada"
    } catch {
        Write-Host "   ! Falhou: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# ---------------------------------------------------------------- Plano de energia
function Get-ActivePlanGuid {
    $o = powercfg /getactivescheme
    if ($o -match '([0-9a-fA-F]{8}-[0-9a-fA-F-]{27})') { return $Matches[1] }
    return $null
}
function Apply-Power {
    $atual = Get-ActivePlanGuid
    Write-Host "   Plano de energia ativo: $atual -> Alto desempenho"
    if ($script:Simular) { return }
    $linha = (powercfg /list) | Where-Object {
        $_ -match $GuidAlto -or $_ -match 'Alto desempenho|High performance|Desempenho máximo|Ultimate'
    } | Select-Object -First 1
    $alvo = $null
    if ($linha -and $linha -match '([0-9a-fA-F]{8}-[0-9a-fA-F-]{27})') { $alvo = $Matches[1] }
    if (-not $alvo) {
        $dup = powercfg /duplicatescheme $GuidAlto
        if ($dup -match '([0-9a-fA-F]{8}-[0-9a-fA-F-]{27})') { $alvo = $Matches[1] }
    }
    if (-not $alvo) { Write-Host '   ! Não consegui ativar o plano Alto desempenho neste PC.' -ForegroundColor Red; return }
    if (-not (Test-Path $PowerFile)) { Set-Content -Path $PowerFile -Value $atual -Encoding ASCII }
    powercfg /setactive $alvo
    Log "POWER $atual -> $alvo"
}

# ---------------------------------------------------------------- Catálogo de ajustes
$SvcBase = 'HKLM:\SYSTEM\CurrentControlSet\Services'
$Tweaks = @(
 # ===================== NÍVEL 1 - SEGURO =====================
 @{ Id=1; Nivel=1; Nome='Modo de Jogo ligado'
    Desc='Pede ao Windows para priorizar o jogo e evita que o Windows Update instale drivers/reinicie durante a partida.'
    Ganho='nenhum a pequeno'; Risco='nenhum'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\GameBar';N='AllowAutoGameMode';V=1},
      @{P='HKCU:\Software\Microsoft\GameBar';N='AutoGameModeEnabled';V=1}) },
 @{ Id=2; Nivel=1; Nome='Desligar gravação em segundo plano (Game DVR)'
    Desc='Impede o Windows de gravar clipes em segundo plano durante o jogo. Menos uso de GPU e disco.'
    Ganho='pequeno (maior em PCs fracos)'; Risco='nenhum (perde a gravação automática do Xbox)'
    Muda=@(
      @{P='HKCU:\System\GameConfigStore';N='GameDVR_Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR';N='AppCaptureEnabled';V=0},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR';N='AllowGameDVR';V=0}) },
 @{ Id=3; Nivel=1; Nome='Plano de energia: Alto desempenho'; Especial='Power'
    Desc='Evita que a CPU reduza o clock de forma agressiva. Costuma ajudar nos 1% low.'
    Ganho='pequeno a médio (depende da CPU)'; Risco='em notebook gasta mais bateria e esquenta mais'
    Muda=@() },
 @{ Id=4; Nivel=1; Nome='Desligar apps da Loja em segundo plano'
    Desc='Apps da Microsoft Store deixam de rodar escondidos. Libera um pouco de CPU e RAM.'
    Ganho='pequeno'; Risco='baixo (alguns apps deixam de notificar com o app fechado)'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications';N='GlobalUserDisabled';V=1}) },
 @{ Id=5; Nivel=1; Nome='Delivery Optimization sem upload para outros PCs'
    Desc='O Windows deixa de usar sua internet para enviar atualizações a outros computadores. Menos lag de rede em jogo online.'
    Ganho='nenhum em FPS; pode reduzir lag de rede'; Risco='nenhum'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization';N='DODownloadMode';V=0}) },
 @{ Id=6; Nivel=1; Nome='Sem anúncios, sugestões e apps instalados sozinhos'
    Desc='Desliga ID de publicidade, sugestões no Iniciar/Configurações, dicas e a reinstalação silenciosa de apps patrocinados.'
    Ganho='nenhum em FPS (menos lixo e menos processos)'; Risco='nenhum'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo';N='Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SubscribedContent-338388Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SubscribedContent-338389Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SubscribedContent-353694Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SubscribedContent-353696Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SubscribedContent-310093Enabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SilentInstalledAppsEnabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SystemPaneSuggestionsEnabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='SoftLandingEnabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='OemPreInstalledAppsEnabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager';N='PreInstalledAppsEnabled';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';N='ShowSyncProviderNotifications';V=0}) },
 @{ Id=7; Nivel=1; Nome='Desligar pop-ups de Teclas de Aderência/Filtro'
    Desc='Evita aquele aviso que aparece no meio do jogo quando você aperta Shift 5 vezes.'
    Ganho='nenhum em FPS (evita sair do jogo sem querer)'; Risco='nenhum (se você não usa esses recursos de acessibilidade)'
    Muda=@(
      @{P='HKCU:\Control Panel\Accessibility\StickyKeys';N='Flags';V='506';T='String'},
      @{P='HKCU:\Control Panel\Accessibility\Keyboard Response';N='Flags';V='122';T='String'},
      @{P='HKCU:\Control Panel\Accessibility\ToggleKeys';N='Flags';V='58';T='String'}) },

 # ===================== NÍVEL 2 - AVANÇADO =====================
 @{ Id=8; Nivel=2; Nome='Efeitos visuais e animações reduzidos'
    Desc='Menus sem atraso, sem animação de janelas e da barra de tarefas. Só vale depois de sair e entrar no Windows.'
    Ganho='pequeno (maior em PC fraco ou vídeo integrado)'; Risco='só visual'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects';N='VisualFXSetting';V=2},
      @{P='HKCU:\Control Panel\Desktop';N='MenuShowDelay';V='0';T='String'},
      @{P='HKCU:\Control Panel\Desktop\WindowMetrics';N='MinAnimate';V='0';T='String'},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';N='TaskbarAnimations';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\DWM';N='EnableAeroPeek';V=0}) },
 @{ Id=9; Nivel=2; Nome='Telemetria e histórico de atividades no mínimo'
    Desc='Reduz coleta de dados do Windows: nível mínimo, sem histórico de atividades, serviços e tarefas de telemetria desativados.'
    Ganho='pequeno (menos processos e disco em segundo plano)'; Risco='baixo (o Windows pode pedir feedback a menos)'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection';N='AllowTelemetry';V=0},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';N='EnableActivityFeed';V=0},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';N='PublishUserActivities';V=0},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\System';N='UploadUserActivities';V=0},
      @{P="$SvcBase\DiagTrack";N='Start';V=4;SoExiste=$true},
      @{P="$SvcBase\dmwappushservice";N='Start';V=4;SoExiste=$true})
    Tarefas=@(
      @{P='\Microsoft\Windows\Application Experience\';N='Microsoft Compatibility Appraiser'},
      @{P='\Microsoft\Windows\Application Experience\';N='ProgramDataUpdater'},
      @{P='\Microsoft\Windows\Customer Experience Improvement Program\';N='Consolidator'},
      @{P='\Microsoft\Windows\Customer Experience Improvement Program\';N='UsbCeip'}) },
 @{ Id=10; Nivel=2; Nome='Sem Widgets, Copilot e busca da web no Iniciar'
    Desc='Remove processos que rodam em segundo plano e resultados da internet na pesquisa do Iniciar.'
    Ganho='pequeno (libera RAM e CPU)'; Risco='baixo (perde esses recursos; desfazer devolve)'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Dsh';N='AllowNewsAndInterests';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';N='TaskbarDa';V=0},
      @{P='HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot';N='TurnOffWindowsCopilot';V=1},
      @{P='HKCU:\Software\Policies\Microsoft\Windows\Explorer';N='DisableSearchBoxSuggestions';V=1},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Search';N='BingSearchEnabled';V=0}) },
 @{ Id=11; Nivel=2; Nome='Prioridade multimídia para jogos (MMCSS)'
    Desc='Tira o limite de rede para multimídia e dá prioridade de CPU/GPU às tarefas de jogo no agendador do Windows.'
    Ganho='pequeno e incerto (vale medir)'; Risco='baixo'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile';N='NetworkThrottlingIndex';V=-1},
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile';N='SystemResponsiveness';V=10},
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games';N='GPU Priority';V=8},
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games';N='Priority';V=6},
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games';N='Scheduling Category';V='High';T='String'},
      @{P='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games';N='SFIO Priority';V='High';T='String'}) },
 @{ Id=12; Nivel=2; Nome='Tela cheia exclusiva (desliga otimizações de tela cheia)'
    Desc='Faz jogos em tela cheia usarem o modo exclusivo em vez do modo janela otimizado. Em alguns jogos DX11/DX12 reduz input lag e stutter.'
    Ganho='varia por jogo (pode ser nenhum)'; Risco='baixo (alt-tab pode ficar mais lento em alguns jogos)'
    Muda=@(
      @{P='HKCU:\System\GameConfigStore';N='GameDVR_FSEBehaviorMode';V=2},
      @{P='HKCU:\System\GameConfigStore';N='GameDVR_HonorUserFSEBehaviorMode';V=1},
      @{P='HKCU:\System\GameConfigStore';N='GameDVR_DXGIHonorFSEWindowsCompatible';V=1},
      @{P='HKCU:\System\GameConfigStore';N='GameDVR_EFSEFeatureFlags';V=0}) },
 @{ Id=13; Nivel=2; Nome='Desativar serviços que quase ninguém usa'
    Desc='Mapas offline, modo demonstração de loja, Fax e compartilhamento de mídia do Windows Media Player.'
    Ganho='muito pequeno (um pouco de RAM)'; Risco='baixo (se você usa algum desses, não aplique)'
    Muda=@(
      @{P="$SvcBase\MapsBroker";N='Start';V=4;SoExiste=$true},
      @{P="$SvcBase\RetailDemo";N='Start';V=4;SoExiste=$true},
      @{P="$SvcBase\Fax";N='Start';V=4;SoExiste=$true},
      @{P="$SvcBase\WMPNetworkSvc";N='Start';V=4;SoExiste=$true}) },

 # ===================== NÍVEL 3 - OPCIONAL / VARIA =====================
 @{ Id=14; Nivel=3; Nome='Desativar aceleração do mouse'
    Desc='Mira consistente: o cursor passa a ser proporcional ao movimento da mão. NÃO aumenta FPS. Vale após sair e entrar no Windows.'
    Ganho='nenhum em FPS (só na sensação)'; Risco='muda a sensação do mouse'
    Muda=@(
      @{P='HKCU:\Control Panel\Mouse';N='MouseSpeed';V='0';T='String'},
      @{P='HKCU:\Control Panel\Mouse';N='MouseThreshold1';V='0';T='String'},
      @{P='HKCU:\Control Panel\Mouse';N='MouseThreshold2';V='0';T='String'}) },
 @{ Id=15; Nivel=3; Nome='Agendamento de GPU por hardware (HAGS)'
    Desc='A GPU gerencia a própria memória de vídeo. Em alguns PCs ajuda, em outros piora. Precisa reiniciar e GPU/driver compatíveis.'
    Ganho='varia: pode ser negativo'; Risco='baixo (teste e compare)'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers';N='HwSchMode';V=2}) },
 @{ Id=16; Nivel=3; Nome='Desligar transparência do Windows'
    Desc='Menos efeito visual no menu e na barra. Só faz diferença em vídeo integrado fraco.'
    Ganho='quase nenhum'; Risco='só visual'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';N='EnableTransparency';V=0}) },
 @{ Id=17; Nivel=3; Nome='Desativar SysMain (Superfetch)'
    Desc='O serviço pré-carrega apps na RAM. Em SSD quase não ajuda e pode gerar uso de disco/CPU; em HD ele AJUDA, então não desligue.'
    Ganho='pequeno em SSD'; Risco='piora o carregamento em HD'
    Confirma='Seu Windows está instalado em SSD? Em HD, NÃO desative.'
    Muda=@(
      @{P="$SvcBase\SysMain";N='Start';V=4;SoExiste=$true}) },
 @{ Id=18; Nivel=3; Nome='Integridade de memória (VBS/HVCI) desligada'
    Desc='Recurso de segurança do Windows 11 que usa virtualização. Desligar pode dar uns % a mais de FPS em alguns jogos/CPUs.'
    Ganho='varia: 0% a ~10% em alguns PCs'; Risco='REDUZ a proteção contra drivers maliciosos; só faça se entende e aceita isso'
    Confirma='Isso REDUZ a segurança do PC (proteção contra drivers maliciosos). Continuar?'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity';N='Enabled';V=0}) },
 @{ Id=19; Nivel=3; Nome='Não instalar drivers pelo Windows Update'
    Desc='Impede o Windows de trocar seu driver de vídeo por outro pior. Você atualiza o driver manualmente no site da NVIDIA/AMD/Intel.'
    Ganho='nenhum direto (evita regressões)'; Risco='você precisa lembrar de atualizar os drivers'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate';N='ExcludeWUDriversInQualityUpdate';V=1}) },
 @{ Id=20; Nivel=3; Nome='Desligar Inicialização Rápida'
    Desc='Faz "Desligar" desligar de verdade (limpa drivers e RAM). Resolve bugs estranhos; deixa o boot um pouco mais lento.'
    Ganho='nenhum em FPS (estabilidade)'; Risco='boot um pouco mais lento'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power';N='HiberbootEnabled';V=0}) },
 @{ Id=21; Nivel=2; Nome='Sem recursos de consumidor e Cortana (debloat)'
    Desc='Impede o Windows de instalar apps patrocinados sozinho e desliga a Cortana por política.'
    Ganho='nenhum em FPS (menos lixo e processos)'; Risco='baixo'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';N='DisableWindowsConsumerFeatures';V=1},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent';N='DisableSoftLanding';V=1},
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search';N='AllowCortana';V=0}) },
 @{ Id=22; Nivel=2; Nome='Windows Update não reinicia o PC com você logado'
    Desc='Evita reinício automático no meio de uma partida ou de uma gravação.'
    Ganho='nenhum em FPS (evita perder partida)'; Risco='baixo (você precisa reiniciar manualmente para concluir atualizações)'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU';N='NoAutoRebootWithLoggedOnUsers';V=1}) },
 @{ Id=23; Nivel=2; Nome='Relatório de erros do Windows desligado'
    Desc='O Windows deixa de coletar e preparar relatórios de travamento.'
    Ganho='muito pequeno'; Risco='baixo (diagnóstico de travamentos fica mais difícil)'
    Muda=@(
      @{P='HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting';N='Disabled';V=1}) },
 @{ Id=24; Nivel=2; Nome='Input lag: prioridade ao programa em primeiro plano'
    Desc='Ajusta o agendador de CPU para favorecer a janela ativa (o jogo) com fatias de tempo curtas e fixas.'
    Ganho='pequeno e incerto (vale medir)'; Risco='baixo'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl';N='Win32PrioritySeparation';V=38}) },
 @{ Id=25; Nivel=2; Nome='Disco: não gravar "último acesso" em cada arquivo'
    Desc='Menos escritas pequenas no disco. O Windows moderno já faz isso em parte; aqui fica explícito.'
    Ganho='muito pequeno'; Risco='baixo (alguns programas de backup antigos usam esse dado)'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem';N='NtfsDisableLastAccessUpdate';V=-2147483647}) },
 @{ Id=26; Nivel=3; Nome='Desligar power throttling'
    Desc='Impede o Windows de limitar a CPU de processos em segundo plano para economizar energia. Útil em notebook ligado na tomada.'
    Ganho='pequeno (só notebook)'; Risco='em notebook gasta mais bateria'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling';N='PowerThrottlingOff';V=1}) },
 @{ Id=27; Nivel=3; Nome='Resolução global do timer do Windows'
    Desc='Restaura o comportamento global de timer de alta resolução do Windows 10 antigo. Alguns jogos e medições de input lag mudam; muitos não.'
    Ganho='incerto (pode ser nenhum)'; Risco='em notebook pode gastar mais bateria'
    Muda=@(
      @{P='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel';N='GlobalTimerResolutionRequests';V=1}) },
 @{ Id=28; Nivel=3; Nome='Explorer: mostrar extensões e abrir em "Este Computador"'
    Desc='Conforto, não desempenho: extensões de arquivo visíveis (ajuda a notar .exe falsos) e Explorer abrindo em Este Computador.'
    Ganho='nenhum em FPS'; Risco='nenhum'
    Muda=@(
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';N='HideFileExt';V=0},
      @{P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';N='LaunchTo';V=1}) }
)

function Apply-Tweak($t) {
    Ui ("     › {0}" -f $t.Nome) $C.Accent
    if ($t.Confirma -and -not $script:Simular) {
        Ui-Warn $t.Confirma
        if (-not (Ask 'Aplicar este ajuste')) { Ui '       pulado.' $C.Dim; return }
    }
    if ($t.Especial -eq 'Power') { Apply-Power; return }
    foreach ($c in $t.Muda) {
        if ($c.SoExiste -and -not (Test-Path $c.P)) {
            Write-Host ("   (não existe neste PC: {0})" -f (Split-Path $c.P -Leaf)) -ForegroundColor DarkGray
            continue
        }
        Set-Reg $c.P $c.N $c.V $c.T
    }
    foreach ($k in $t.Tarefas) { Set-TaskOff $k.P $k.N }
    # serviços já em execução continuam até reiniciar; não forçamos a parada
}

function New-Restore {
    if ($script:Simular) { Ui-Warn '(simulação) criaria um ponto de restauração'; return }
    Ui-Info 'Criando ponto de restauração do Windows...'
    try {
        Checkpoint-Computer -Description 'Zynx Optimizer' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Ui-Ok 'Ponto de restauração criado.'
    } catch {
        Ui-Warn 'Não foi possível criar o ponto de restauração (proteção desligada ou já existe um nas últimas 24h).'
        Ui-Warn 'Sem problema: o "Desfazer" do próprio script continua funcionando.'
    }
}

function Apply-Pack($nivelMax, $titulo, $extras) {
    $sel = @($Tweaks | Where-Object { $_.Nivel -le $nivelMax -or ($extras -and ($extras -contains $_.Id)) })
    Ui-Header $titulo ("{0} ajustes selecionados" -f $sel.Count)
    foreach ($t in $sel) { Ui-MenuItem ([string]$t.Id) $t.Nome $t.Ganho }
    if (-not (Ask 'Aplicar')) { return }
    New-Restore
    $i = 0
    foreach ($t in $sel) { $i++; Ui-Progress $i $sel.Count $t.Nome; Apply-Tweak $t }
    Ui ''
    if ($script:Simular) { Ui-Warn 'Simulação concluída: nada foi alterado.' }
    else { Ui-Ok 'Pronto. Reinicie o PC para tudo entrar em vigor.' }
}

function Choose-Tweaks {
    $nomes = @{ 1 = 'NÍVEL 1 - seguro'; 2 = 'NÍVEL 2 - avançado'; 3 = 'NÍVEL 3 - opcional / varia por PC' }
    foreach ($n in 1..3) {
        Ui-Header $nomes[$n] 'Digite os números dos ajustes que quer aplicar'
        foreach ($t in ($Tweaks | Where-Object { $_.Nivel -eq $n })) {
            Ui-MenuItem ([string]$t.Id) $t.Nome ''
            Ui ("       {0}" -f $t.Desc) $C.Muted
            Ui ("       ganho: {0}   |   risco: {1}" -f $t.Ganho, $t.Risco) $C.Dim
        }
    }
    Ui ''
    $r = Ui-Prompt 'Números separados por vírgula (ex: 1,2,15) ou Enter para cancelar'
    if ([string]::IsNullOrWhiteSpace($r)) { return }
    $ids = $r -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }
    $sel = @($Tweaks | Where-Object { $ids -contains $_.Id })
    if (-not $sel) { Ui-Err 'Nenhum número válido.'; return }
    New-Restore
    $i = 0
    foreach ($t in $sel) { $i++; Ui-Progress $i $sel.Count $t.Nome; Apply-Tweak $t }
    Ui ''
    if ($script:Simular) { Ui-Warn 'Simulação concluída: nada foi alterado.' }
    else { Ui-Ok 'Pronto. Alguns ajustes só valem após reiniciar ou sair e entrar no Windows.' }
}

# ---------------------------------------------------------------- Limpeza
function Clear-Folder($pasta, $filtro) {
    $total = [long]0
    if (-not (Test-Path $pasta)) { return [long]0 }
    if ($filtro) { $itens = Get-ChildItem $pasta -Force -Filter $filtro -ErrorAction SilentlyContinue }
    else { $itens = Get-ChildItem $pasta -Force -ErrorAction SilentlyContinue }
    foreach ($item in $itens) {
        if ($item.PSIsContainer) {
            $tam = (Get-ChildItem $item.FullName -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        } else { $tam = $item.Length }
        if (-not $tam) { $tam = 0 }
        if ($script:Simular) { $total += [long]$tam; continue }
        try { Remove-Item $item.FullName -Recurse -Force -ErrorAction Stop; $total += [long]$tam } catch { }
    }
    return [long]$total
}

function Show-Freed($bytes) {
    $mb = [math]::Round($bytes / 1MB, 1)
    if ($script:Simular) { Write-Host "   (simulação) seriam liberados cerca de $mb MB." -ForegroundColor Yellow }
    else { Write-Host "   liberados cerca de $mb MB." -ForegroundColor Green; Log "LIMPEZA $mb MB" }
}

function Clean-All {
    Ui-Header 'LIMPEZA' 'nada aqui é desfazível; só caches e temporários'
    Ui '  Arquivos em uso são ignorados.' $C.Muted
    Ui-Section 'TEMPORÁRIOS DO USUÁRIO E DO WINDOWS'
    $t = [long]0
    $t += Clear-Folder $env:TEMP
    $t += Clear-Folder "$env:SystemRoot\Temp"
    Show-Freed $t
    if (-not $script:Simular) { ipconfig /flushdns | Out-Null; Write-Host '   cache de DNS limpo.' -ForegroundColor Green }

    if (Ask 'Limpar relatórios de erro do Windows') {
        $t = [long]0
        $t += Clear-Folder "$env:ProgramData\Microsoft\Windows\WER\ReportArchive"
        $t += Clear-Folder "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"
        Show-Freed $t
    }
    if (Ask 'Limpar cache de miniaturas do Explorer') {
        Show-Freed (Clear-Folder "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" 'thumbcache_*.db')
    }
    if (Ask 'Limpar atualizações do Windows já baixadas (SoftwareDistribution\Download)') {
        if ($script:Simular) { Show-Freed (Clear-Folder "$env:SystemRoot\SoftwareDistribution\Download") }
        else {
            Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
            Stop-Service bits -Force -ErrorAction SilentlyContinue
            $b = Clear-Folder "$env:SystemRoot\SoftwareDistribution\Download"
            Start-Service bits -ErrorAction SilentlyContinue
            Start-Service wuauserv -ErrorAction SilentlyContinue
            Show-Freed $b
        }
    }
    if (Ask 'Esvaziar a Lixeira') {
        if (-not $script:Simular) { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; Write-Host '   lixeira esvaziada.' -ForegroundColor Green }
        else { Write-Host '   (simulação) esvaziaria a lixeira.' -ForegroundColor Yellow }
    }
    Write-Host ''
    Write-Host 'Cache de shaders do DirectX: apagar pode causar mais travadas na PRIMEIRA vez que você abrir cada jogo' -ForegroundColor Yellow
    Write-Host '(os shaders são recompilados). Só faça se estiver com bug gráfico ou trocou de driver.' -ForegroundColor Yellow
    if (Ask 'Limpar cache de shaders do DirectX') {
        Show-Freed (Clear-Folder "$env:LOCALAPPDATA\D3DSCache")
    }
}

# ---------------------------------------------------------------- Programas de inicialização
function Disable-Startup {
    $fontes = @(
        @{ Run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run';
           Apr = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'; Origem = 'usuário' },
        @{ Run = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run';
           Apr = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'; Origem = 'todos os usuários' },
        @{ Run = 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run';
           Apr = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'; Origem = 'todos (32 bits)' }
    )
    $lista = @()
    foreach ($f in $fontes) {
        if (-not (Test-Path $f.Run)) { continue }
        $k = Get-Item $f.Run
        foreach ($n in $k.GetValueNames()) {
            if (-not $n) { continue }
            $desligado = $false
            if (Test-Path $f.Apr) {
                $v = (Get-Item $f.Apr).GetValue($n)
                if ($v -is [byte[]] -and $v.Length -gt 0 -and (($v[0] -band 1) -eq 1)) { $desligado = $true }
            }
            $lista += [pscustomobject]@{ Nome = $n; Cmd = [string]$k.GetValue($n); Apr = $f.Apr; Origem = $f.Origem; Desligado = $desligado }
        }
    }
    if ($lista.Count -eq 0) { Write-Host 'Nenhum programa encontrado nas chaves Run.'; return }

    Ui-Header 'INICIALIZAÇÃO' 'programas que abrem com o Windows (chaves Run)'
    for ($i = 0; $i -lt $lista.Count; $i++) {
        $e = $lista[$i]
        $st = if ($e.Desligado) { 'JÁ DESLIGADO' } else { 'ligado' }
        Write-Host ('[{0}] {1}  ({2}, {3})' -f ($i + 1), $e.Nome, $e.Origem, $st)
        Write-Host ('      {0}' -f $e.Cmd) -ForegroundColor Gray
    }
    Write-Host ''
    Write-Host 'Não desligue drivers de áudio/vídeo/touchpad, antivírus ou software de periféricos que você usa.' -ForegroundColor Yellow
    Write-Host 'Também há itens na pasta Inicializar e apps da Loja: veja em Ctrl+Shift+Esc > Aplicativos de inicialização.' -ForegroundColor Gray
    $r = Ui-Prompt 'Números para DESLIGAR (ex: 1,3) ou Enter para cancelar'
    if ([string]::IsNullOrWhiteSpace($r)) { return }
    $idx = $r -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ - 1 } |
           Where-Object { $_ -ge 0 -and $_ -lt $lista.Count }
    $bytes = [byte[]](3,0,0,0,0,0,0,0,0,0,0,0)
    foreach ($i in $idx) {
        Write-Host ('-> {0}' -f $lista[$i].Nome) -ForegroundColor Cyan
        Set-Reg $lista[$i].Apr $lista[$i].Nome $bytes 'Binary'
    }
    if (-not $script:Simular) { Write-Host 'Pronto. Vale no próximo boot. O "Desfazer" religa tudo.' -ForegroundColor Green }
}

# ---------------------------------------------------------------- Remover apps pré-instalados
$AppsLixo = @(
    @{ N = 'Microsoft.BingNews';                     D = 'Notícias';                        Av = $false },
    @{ N = 'Microsoft.BingWeather';                  D = 'Clima';                           Av = $false },
    @{ N = 'Microsoft.GetHelp';                      D = 'Obter Ajuda';                     Av = $false },
    @{ N = 'Microsoft.Getstarted';                   D = 'Dicas';                           Av = $false },
    @{ N = 'Microsoft.MicrosoftSolitaireCollection'; D = 'Paciência (Solitaire)';           Av = $false },
    @{ N = 'Microsoft.WindowsFeedbackHub';           D = 'Central de Comentários';          Av = $false },
    @{ N = 'Microsoft.People';                       D = 'Pessoas';                         Av = $false },
    @{ N = 'Microsoft.SkypeApp';                     D = 'Skype';                           Av = $false },
    @{ N = 'Clipchamp.Clipchamp';                    D = 'Clipchamp';                       Av = $false },
    @{ N = 'Microsoft.MixedReality.Portal';          D = 'Portal de Realidade Misturada';   Av = $false },
    @{ N = 'Microsoft.MicrosoftOfficeHub';           D = 'Office (hub de anúncios)';        Av = $false },
    @{ N = 'MicrosoftTeams';                         D = 'Teams (versão pessoal)';          Av = $false },
    @{ N = 'Microsoft.ZuneVideo';                    D = 'Filmes e TV';                     Av = $false },
    @{ N = 'Microsoft.549981C3F5F10';                D = 'Cortana';                         Av = $false },
    @{ N = 'Microsoft.Todos';                        D = 'Microsoft To Do';                 Av = $true },
    @{ N = 'Microsoft.PowerAutomateDesktop';         D = 'Power Automate';                  Av = $true },
    @{ N = 'Microsoft.WindowsMaps';                  D = 'Mapas';                           Av = $true },
    @{ N = 'Microsoft.YourPhone';                    D = 'Phone Link (Seu Telefone)';       Av = $true },
    @{ N = 'microsoft.windowscommunicationsapps';    D = 'Email e Calendário';              Av = $true },
    @{ N = 'Microsoft.Office.OneNote';               D = 'OneNote (Store)';                 Av = $true },
    @{ N = 'Microsoft.OutlookForWindows';            D = 'Novo Outlook';                    Av = $true }
)
function Remove-Apps {
    Ui-Header 'DEBLOAT' 'apps pré-instalados que costumam ser lixo'
    Ui-Warn 'Remover NÃO é desfazível pelo script (dá para reinstalar pela Microsoft Store).'
    $incluirAv = Ask 'Incluir também apps de uso comum (Email, Mapas, Phone Link, To Do, OneNote, Novo Outlook...)'
    $achados = @()
    foreach ($a in $AppsLixo) {
        if ($a.Av -and -not $incluirAv) { continue }
        $p = Get-AppxPackage -Name $a.N -ErrorAction SilentlyContinue
        if ($p) { $achados += [pscustomobject]@{ D = $a.D; Pacote = $p } }
    }
    if ($achados.Count -eq 0) { Write-Host 'Nenhum deles está instalado.'; return }
    for ($i = 0; $i -lt $achados.Count; $i++) { Write-Host ('[{0}] {1}' -f ($i + 1), $achados[$i].D) }
    Write-Host 'Não listamos Loja, Calculadora, Fotos, Xbox, Edge nem nada que seja usado por jogos.' -ForegroundColor Gray
    $r = Ui-Prompt 'Números para REMOVER (ex: 1,2), T para todos ou Enter para cancelar'
    if ([string]::IsNullOrWhiteSpace($r)) { return }
    if ($r -match '^[tT]$') { $idx = 0..($achados.Count - 1) }
    else {
        $idx = $r -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ - 1 } |
               Where-Object { $_ -ge 0 -and $_ -lt $achados.Count }
    }
    foreach ($i in $idx) {
        $a = $achados[$i]
        if ($script:Simular) { Write-Host ("   (simulação) removeria: {0}" -f $a.D) -ForegroundColor Yellow; continue }
        try {
            foreach ($p in @($a.Pacote)) { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
            Write-Host ("   removido: {0}" -f $a.D) -ForegroundColor Green
            Log "APP removido: $($a.D)"
        } catch { Write-Host ("   ! não consegui remover {0}: {1}" -f $a.D, $_.Exception.Message) -ForegroundColor Red }
    }
}

# ---------------------------------------------------------------- Informações
function Show-Report {
    Ui-Header 'SEU PC' 'Inventário rápido'
    try {
        $os  = Get-CimInstance Win32_OperatingSystem
        $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
        $mods = @(Get-CimInstance Win32_PhysicalMemory)
        $ram = [math]::Round(($mods | Measure-Object Capacity -Sum).Sum / 1GB)
        Ui-Status 'Windows' ("{0} (build {1})" -f $os.Caption, $os.BuildNumber)
        Ui-Status 'CPU' $cpu.Name.Trim()
        Ui-Status 'RAM' ("{0} GB em {1} pente(s)" -f $ram, $mods.Count)
        foreach ($g in (Get-CimInstance Win32_VideoController)) {
            Ui-Status 'GPU' ("{0} (driver {1}) - tela a {2} Hz" -f $g.Name, $g.DriverVersion, $g.CurrentRefreshRate)
        }
        try { foreach ($d in (Get-PhysicalDisk)) { Ui-Status 'Disco' ("{0} - {1}" -f $d.FriendlyName, $d.MediaType) } } catch { }
        $notebook = [bool](Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
        Ui-Status 'Tipo' $(if ($notebook) { 'notebook (bateria detectada)' } else { 'desktop' })

        Write-Host ''
        Ui-Header 'ALERTAS' 'o que vale mais que qualquer script'
        $alertas = 0
        $nominal = ($mods | Measure-Object Speed -Maximum).Maximum
        $atual   = ($mods | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
        if ($nominal -and $atual -and ($atual -lt $nominal)) {
            Ui-Warn ("Sua RAM roda a {0} MHz, mas o pente suporta {1} MHz. XMP/EXPO provavelmente está DESLIGADO na BIOS." -f $atual, $nominal)
            $alertas++
        }
        foreach ($g in (Get-CimInstance Win32_VideoController)) {
            if ($g.CurrentRefreshRate -and $g.CurrentRefreshRate -le 60) {
                Ui-Warn ("Tela de {0} está a {1} Hz. Se o monitor é de 120/144/165 Hz, ajuste em Configurações > Tela > Tela avançada." -f $g.Name, $g.CurrentRefreshRate)
                $alertas++
            }
        }
        if ($notebook) {
            Ui-Warn 'Notebook: jogue na tomada e use o modo de desempenho do fabricante.'
            $alertas++
        }
        if ($alertas -eq 0) { Write-Host 'Nenhum alerta óbvio.' }
    } catch { Write-Host "Não consegui ler tudo: $($_.Exception.Message)" -ForegroundColor Yellow }

    Write-Host ''
    Ui-Header 'ESTADO ATUAL' 'ajustes monitorados'
    $gm = (Get-ItemProperty 'HKCU:\Software\Microsoft\GameBar' -ErrorAction SilentlyContinue).AutoGameModeEnabled
    $dv = (Get-ItemProperty 'HKCU:\System\GameConfigStore' -ErrorAction SilentlyContinue).GameDVR_Enabled
    $bg = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -ErrorAction SilentlyContinue).GlobalUserDisabled
    $hw = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -ErrorAction SilentlyContinue).HwSchMode
    Ui-Status 'Modo de Jogo'           $(if ($gm -eq 1) { 'ligado' } elseif ($null -eq $gm) { 'padrão do Windows' } else { 'desligado' })
    Ui-Status 'Gravação Game DVR'      $(if ($dv -eq 0) { 'desligada' } elseif ($null -eq $dv) { 'padrão do Windows' } else { 'ligada' })
    Ui-Status 'Apps em segundo plano'  $(if ($bg -eq 1) { 'desligados' } else { 'permitidos' })
    Ui-Status 'HAGS (GPU scheduling)'  $(if ($hw -eq 2) { 'ligado' } elseif ($hw -eq 1) { 'desligado' } else { 'não informado' })
    Ui-Status 'Plano de energia ativo' ((powercfg /getactivescheme) -replace '^.*:\s*', '')
}

function Show-ManualTips {
    Ui-Header 'MAIORES GANHOS' 'o que realmente muda o jogo — fora do Windows'
    Write-Host @'

1. XMP / EXPO na BIOS. Muita gente tem RAM de 3200+ MHz rodando a 2133. Em jogos
   com CPU limitada o ganho pode ser grande. A opção 1 do menu avisa se isso acontece.
2. Taxa de atualização do monitor. Monitor de 144 Hz rodando a 60 Hz é comum.
3. Driver de vídeo atualizado, baixado direto do site da NVIDIA/AMD/Intel
   (não pelo Windows Update).
4. Resizable BAR / Smart Access Memory (BIOS + GPU compatível). Ganho varia por jogo.
5. Temperatura: poeira e pasta térmica velha causam throttling. Meça com HWiNFO.
6. Notebook: na tomada, modo desempenho do fabricante, base com ventilação.
7. No jogo: o que mais pesa costuma ser sombras, reflexos e distância de visão.
   DLSS/FSR/XeSS dão mais FPS do que qualquer ajuste do Windows.
8. Fechar navegador, launchers e overlays que você não usa durante o jogo.
9. Deixe pelo menos 15% do SSD livre.
10. NÃO desligue o antivírus nem o Windows Defender. Ganho é mínimo e o risco é alto.

'@
}

function Show-HowToMeasure {
    Ui-Header 'COMO MEDIR' 'sem achismo: antes, depois e 1% low'
    Write-Host @'

1. Baixe o CapFrameX ou o PresentMon (ambos gratuitos).
2. Escolha uma cena fixa e repetível do jogo (benchmark interno ou a mesma volta no mapa).
3. ANTES de aplicar qualquer ajuste: grave 3 passagens de 60 segundos. Anote FPS médio e 1% low.
4. Aplique os ajustes e REINICIE o PC.
5. DEPOIS: grave mais 3 passagens, na mesma cena e com as mesmas configurações gráficas.
6. Compare as médias das 3 passagens de cada lado.

Regras de bolso:
 - Diferença menor que uns 3% está dentro do ruído de medição. Não conta como ganho.
 - Olhe o 1% low (travadas), não só a média.
 - Se algum ajuste piorar, use "Desfazer" e conte isso também. Resultado ruim também é resultado.
'@
}

# ---------------------------------------------------------------- Desfazer tudo
function Undo-All {
    Ui-Header 'DESFAZER' 'restaura registro, serviços, tarefas, DNS e plano de energia'
    $undo = @(Load-Undo)
    $temPower = Test-Path $PowerFile
    if ($undo.Count -eq 0 -and -not $temPower) { Ui-Warn 'Não há nada para desfazer.'; return }
    if ($script:Simular) {
        Ui-Warn ("(simulação) restauraria $($undo.Count) item(ns) e o plano de energia original.")
        return
    }
    for ($i = $undo.Count - 1; $i -ge 0; $i--) {
        $u = $undo[$i]
        try {
            if ((Get-Kind $u) -eq 'dns') {
                $ad = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceGuid -eq $u.Path } | Select-Object -First 1
                if ($ad) {
                    $velho = @($u.OldValue)
                    if ($u.Existed -and $velho.Count) { Set-DnsClientServerAddress -InterfaceIndex $ad.ifIndex -ServerAddresses $velho -ErrorAction Stop }
                    else { Set-DnsClientServerAddress -InterfaceIndex $ad.ifIndex -ResetServerAddresses -ErrorAction Stop }
                    Write-Host ("   DNS restaurado: {0}" -f $u.Name) -ForegroundColor Gray
                }
            }
            elseif ((Get-Kind $u) -eq 'task') {
                if ($u.Existed) { Enable-ScheduledTask -TaskPath $u.Path -TaskName $u.Name -ErrorAction Stop | Out-Null }
                Write-Host ("   restaurada tarefa: {0}{1}" -f $u.Path, $u.Name) -ForegroundColor Gray
            }
            elseif ($u.Existed) {
                if (-not (Test-Path $u.Path)) { New-Item -Path $u.Path -Force -ErrorAction Stop | Out-Null }
                $val = $u.OldValue
                if ($u.OldType -eq 'Binary') { $val = [byte[]]$val }
                New-ItemProperty -Path $u.Path -Name $u.Name -Value $val -PropertyType $u.OldType -Force -ErrorAction Stop | Out-Null
                Write-Host ("   restaurado: {0} | {1}" -f $u.Path, $u.Name) -ForegroundColor Gray
            }
            elseif (Test-Path $u.Path) {
                Remove-ItemProperty -Path $u.Path -Name $u.Name -ErrorAction SilentlyContinue
                if ($u.Path -like '*Image File Execution Options*\PerfOptions') {
                    $k = Get-Item $u.Path -ErrorAction SilentlyContinue
                    if ($k -and $k.ValueCount -eq 0 -and $k.SubKeyCount -eq 0) {
                        Remove-Item $u.Path -Force -ErrorAction SilentlyContinue
                        $pai = Split-Path $u.Path -Parent
                        $kp = Get-Item $pai -ErrorAction SilentlyContinue
                        if ($kp -and $kp.ValueCount -eq 0 -and $kp.SubKeyCount -eq 0) { Remove-Item $pai -Force -ErrorAction SilentlyContinue }
                    }
                }
                Write-Host ("   removido (não existia antes): {0} | {1}" -f $u.Path, $u.Name) -ForegroundColor Gray
            }
            Log "UNDO $($u.Path) | $($u.Name)"
        } catch {
            Write-Host ("   ! falhou: {0} | {1}: {2}" -f $u.Path, $u.Name, $_.Exception.Message) -ForegroundColor Red
        }
    }
    if ($temPower) {
        $orig = (Get-Content $PowerFile -Raw).Trim()
        powercfg /setactive $orig
        if ($LASTEXITCODE -eq 0) { Write-Host '   plano de energia original restaurado.' -ForegroundColor Gray }
        Remove-Item $PowerFile -Force -ErrorAction SilentlyContinue
    }
    Remove-Item $UndoFile -Force -ErrorAction SilentlyContinue
    Ui ''
    Ui-Ok 'Tudo que o script mudou foi restaurado. Reinicie o PC.'
    Ui '  (Limpezas e apps removidos não voltam sozinhos.)' $C.Dim
}

# ---------------------------------------------------------------- Perfis por jogo
function Get-SteamGames {
    $jogos = @()
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (-not $steam) { return $jogos }
    $steam = $steam -replace '/', '\'
    $libs = @($steam)
    $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
            $libs += ($m.Groups[1].Value -replace '\\\\', '\')
        }
    }
    foreach ($lib in ($libs | Select-Object -Unique)) {
        $apps = Join-Path $lib 'steamapps'
        foreach ($f in (Get-ChildItem $apps -Filter 'appmanifest_*.acf' -ErrorAction SilentlyContinue)) {
            $txt  = Get-Content $f.FullName -Raw
            $nome = [regex]::Match($txt, '"name"\s+"([^"]+)"').Groups[1].Value
            $dir  = [regex]::Match($txt, '"installdir"\s+"([^"]+)"').Groups[1].Value
            if (-not $nome -or -not $dir) { continue }
            if ($nome -match 'Steamworks|Redistributable|Steam Linux Runtime|Proton') { continue }
            $pasta = Join-Path (Join-Path $apps 'common') $dir
            if (Test-Path $pasta) { $jogos += [pscustomobject]@{ Nome = $nome; Pasta = $pasta } }
        }
    }
    return @($jogos | Sort-Object Nome)
}

function Find-GameExes($pasta) {
    $ignora = 'unins|crash|redist|vcredist|vc_redist|dxsetup|dotnet|setup|installer|easyanticheat|beservice|bootstrap|cefsubprocess|updater'
    $exes = Get-ChildItem $pasta -Filter *.exe -Recurse -Depth 3 -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch $ignora } | Sort-Object Length -Descending | Select-Object -First 8
    return @($exes)
}

function Add-CompatFlag($exe, $flag) {
    $p = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
    $atual = ''
    if (Test-Path $p) { $v = (Get-Item $p).GetValue($exe); if ($v) { $atual = [string]$v } }
    if ($atual -match [regex]::Escape($flag)) { Write-Host '   (já estava aplicado)' -ForegroundColor DarkGray; return }
    if ($atual -and $atual -notmatch '^~') { $atual = '~ ' + $atual }
    if ($atual) { $novo = $atual.TrimEnd() + ' ' + $flag } else { $novo = '~ ' + $flag }
    Set-Reg $p $exe $novo 'String'
}

function Apply-GameProfile($exePath) {
    $nome = Split-Path $exePath -Leaf
    Write-Host ("Perfil para: {0}" -f $exePath) -ForegroundColor Cyan
    if (Ask 'GPU de alto desempenho para este jogo (importa em notebook com 2 placas de vídeo)') {
        Set-Reg 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' $exePath 'GpuPreference=2;' 'String'
    }
    if (Ask 'Desativar otimizações de tela cheia só para este jogo') {
        Add-CompatFlag $exePath 'DISABLEDXMAXIMIZEDWINDOWEDMODE'
    }
    Write-Host ''
    Write-Host 'Prioridade ALTA de CPU usa um mecanismo do Windows (Image File Execution Options).' -ForegroundColor Yellow
    Write-Host 'Jogos com anti-cheat de kernel (Valorant/Vanguard, FACEIT) podem reclamar. Nesses, responda "n".' -ForegroundColor Yellow
    if (Ask 'Aplicar prioridade ALTA de CPU a este executável') {
        $k = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$nome\PerfOptions"
        Set-Reg $k 'CpuPriorityClass' 3
    }
    if (-not $script:Simular) { Write-Host 'Perfil aplicado. O "Desfazer" remove tudo.' -ForegroundColor Green }
}

function Show-GameTips {
    Ui-Header 'DICAS POR JOGO' 'o que muda de verdade'
    Write-Host @'

CS2
 - Opções de inicialização no Steam: -novid (pula a intro) e -high (prioridade alta de CPU).
 - Se tiver NVIDIA, ative o NVIDIA Reflex nas opções de vídeo.
 - Teste FPS limitado vs. sem limite: sem limite costuma dar menos input lag, com mais calor.

Valorant
 - Usa anti-cheat de kernel (Vanguard): aplique só "GPU de alto desempenho". NÃO use prioridade de CPU por IFEO.
 - Ative o Reflex se disponível e deixe Qualidade de Material, Detalhe e Texturas em Baixo.

Fortnite
 - Teste o Modo de Desempenho nas opções de vídeo (menos qualidade, mais FPS).
 - DX11 vs DX12: DX12 pode travar na primeira vez por compilação de shaders. Meça os dois.
 - Resolução 3D menor + DLSS/FSR/TSR rende mais que qualquer ajuste do Windows.

GTA V
 - Opções avançadas: desligue MSAA e reduza Distância de Desenho, Densidade de População e Sombras Avançadas.
 - Use DX11. VSync só se você tiver tearing.

Qualquer jogo
 - Feche navegador, launchers e overlays que você não usa.
 - Resolução e escala de renderização, sombras e reflexos pesam mais que o Windows.

'@
}

function Menu-Games {
    Ui-Header 'PERFIS POR JOGO' 'GPU, tela cheia e prioridade de CPU por executável'
    $jogos = @(Get-SteamGames)
    Ui-Section 'JOGOS DA STEAM'
    for ($i = 0; $i -lt $jogos.Count; $i++) { Ui-MenuItem ([string]($i + 1)) $jogos[$i].Nome '' }
    if ($jogos.Count -eq 0) { Ui '(nenhum jogo da Steam encontrado)' $C.Muted }
    Ui-Section 'OUTRAS OPÇÕES'
    Ui-MenuItem ' M' 'Informar o caminho do .exe manualmente'
    Ui-MenuItem ' E' 'Escolher um programa que está aberto agora'
    Ui-MenuItem ' T' 'Dicas por jogo (CS2, Valorant, Fortnite, GTA V)'
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    if (-not $r) { return }
    switch -Regex ($r) {
        '^[tT]$' { Show-GameTips; return }
        '^[mM]$' {
            $c = (Ui-Prompt 'Caminho completo do .exe').Trim('"', ' ')
            if (-not (Test-Path $c -PathType Leaf)) { Write-Host 'Arquivo não encontrado.' -ForegroundColor Red; return }
            Apply-GameProfile $c; return
        }
        '^[eE]$' {
            $ps = @(Get-Process | Where-Object { $_.MainWindowTitle } | ForEach-Object {
                $path = $null; try { $path = $_.Path } catch { }
                if ($path) { [pscustomobject]@{ Nome = $_.ProcessName; Titulo = $_.MainWindowTitle; Path = $path } }
            })
            if ($ps.Count -eq 0) { Write-Host 'Nenhum programa com janela encontrado.'; return }
            for ($i = 0; $i -lt $ps.Count; $i++) { Write-Host ('[{0}] {1}  -  {2}' -f ($i + 1), $ps[$i].Nome, $ps[$i].Titulo) }
            $n = Ui-Prompt 'Número'
            if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $ps.Count) { Apply-GameProfile $ps[[int]$n - 1].Path }
            return
        }
        '^\d+$' {
            $n = [int]$r
            if ($n -lt 1 -or $n -gt $jogos.Count) { Write-Host 'Número inválido.'; return }
            $exes = @(Find-GameExes $jogos[$n - 1].Pasta)
            if ($exes.Count -eq 0) { Write-Host 'Nenhum .exe encontrado na pasta do jogo.'; return }
            Write-Host 'Executáveis encontrados (o jogo costuma ser o maior):' -ForegroundColor Cyan
            for ($i = 0; $i -lt $exes.Count; $i++) {
                Write-Host ('[{0}] {1}  ({2} MB)' -f ($i + 1), $exes[$i].FullName.Substring($jogos[$n - 1].Pasta.Length + 1), [math]::Round($exes[$i].Length / 1MB))
            }
            $e = Ui-Prompt 'Número do executável do jogo'
            if ($e -match '^\d+$' -and [int]$e -ge 1 -and [int]$e -le $exes.Count) { Apply-GameProfile $exes[[int]$e - 1].FullName }
            return
        }
    }
}

# ---------------------------------------------------------------- Rede
$DnsOpcoes = @(
    @{ Nome = 'Cloudflare (1.1.1.1)';          V4 = @('1.1.1.1', '1.0.0.1') },
    @{ Nome = 'Google (8.8.8.8)';              V4 = @('8.8.8.8', '8.8.4.4') },
    @{ Nome = 'Quad9 (9.9.9.9)';               V4 = @('9.9.9.9', '149.112.112.112') },
    @{ Nome = 'OpenDNS (208.67.222.222)';      V4 = @('208.67.222.222', '208.67.220.220') }
)

function Set-DnsAll($servidores) {
    $adapters = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
    if ($adapters.Count -eq 0) { Write-Host 'Nenhum adaptador de rede ativo encontrado.' -ForegroundColor Yellow; return }
    foreach ($a in $adapters) {
        $atual = @((Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses)
        $de   = if ($atual.Count) { $atual -join ', ' } else { 'automático (DHCP)' }
        $para = if ($servidores.Count) { $servidores -join ', ' } else { 'automático (DHCP)' }
        Write-Host ("   {0}: {1} -> {2}" -f $a.Name, $de, $para) -ForegroundColor Gray
        if ($script:Simular) { continue }
        try {
            Remember ([pscustomobject]@{ Kind = 'dns'; Path = $a.InterfaceGuid; Name = $a.Name; Existed = ($atual.Count -gt 0); OldValue = $atual; OldType = $null })
            if ($servidores.Count) { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses $servidores -ErrorAction Stop }
            else { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses -ErrorAction Stop }
            Log "DNS $($a.Name): $de -> $para"
        } catch { Write-Host "   ! Falhou: $($_.Exception.Message)" -ForegroundColor Red }
    }
    if (-not $script:Simular) { Clear-DnsClientCache }
}

function Test-DnsSpeed {
    Ui-Info 'Testando a velocidade de cada DNS (usa a internet, leva uns segundos)...'
    $dominios = 'google.com', 'youtube.com', 'steampowered.com', 'cloudflare.com', 'microsoft.com', 'discord.com'
    $res = @()
    foreach ($o in $DnsOpcoes) {
        $tempos = @()
        foreach ($rodada in 1..2) {
            foreach ($d in $dominios) {
                $ok = $false
                $sw = [Diagnostics.Stopwatch]::StartNew()
                try { Resolve-DnsName $d -Server $o.V4[0] -Type A -DnsOnly -NoHostsFile -ErrorAction Stop | Out-Null; $ok = $true } catch { }
                $sw.Stop()
                if ($rodada -eq 2 -and $ok) { $tempos += $sw.Elapsed.TotalMilliseconds }
            }
        }
        if ($tempos.Count -gt 0) {
            $res += [pscustomobject]@{ Nome = $o.Nome; Ms = [math]::Round(($tempos | Measure-Object -Average).Average, 1) }
        } else { $res += [pscustomobject]@{ Nome = $o.Nome; Ms = $null } }
    }
    foreach ($r in ($res | Sort-Object { if ($null -eq $_.Ms) { 9999 } else { $_.Ms } })) {
        if ($null -eq $r.Ms) { Write-Host ("  {0,-28} sem resposta" -f $r.Nome) -ForegroundColor Red }
        else { Write-Host ("  {0,-28} {1} ms em média" -f $r.Nome, $r.Ms) }
    }
    Write-Host 'Quanto menor, melhor. A diferença costuma ser de poucos ms e só afeta abrir sites e conectar a servidores, não o FPS.' -ForegroundColor Gray
}

function Test-Latency {
    Ui-Info 'Teste de latência (10 pacotes cada, usa a internet)...'
    $alvos = @()
    $gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1).NextHop
    if ($gw -and $gw -ne '0.0.0.0') { $alvos += @{ Nome = "Seu roteador ($gw)"; Ip = $gw } }
    $alvos += @{ Nome = 'Cloudflare (1.1.1.1)'; Ip = '1.1.1.1' }
    $alvos += @{ Nome = 'Google (8.8.8.8)'; Ip = '8.8.8.8' }
    foreach ($a in $alvos) {
        $r = @(Test-Connection -ComputerName $a.Ip -Count 10 -ErrorAction SilentlyContinue)
        if ($r.Count -eq 0) { Write-Host ("  {0,-28} sem resposta" -f $a.Nome) -ForegroundColor Red; continue }
        $t = $r | ForEach-Object { $_.ResponseTime }
        $m = $t | Measure-Object -Average -Minimum -Maximum
        Write-Host ("  {0,-28} média {1} ms | jitter ~{2} ms | perda {3}%" -f $a.Nome, [math]::Round($m.Average, 1), ($m.Maximum - $m.Minimum), ((10 - $r.Count) * 10))
    }
    Write-Host 'Ping alto até o ROTEADOR = problema local (Wi-Fi, cabo). Alto só nos outros = problema do provedor.' -ForegroundColor Gray
}

function Menu-Rede {
    Ui-Header 'REDE' 'DNS, latência e reparo'
    Ui-MenuItem ' 1' 'Testar velocidade dos DNS públicos' 'usa a internet'
    Ui-MenuItem ' 2' 'Trocar o DNS' 'reversível pelo Desfazer'
    Ui-MenuItem ' 3' 'Voltar ao DNS automático' 'DHCP'
    Ui-MenuItem ' 4' 'Teste de latência' 'roteador, Cloudflare, Google'
    Ui-MenuItem ' 5' 'Reparo de rede' 'flush, renew, Winsock, IP'
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    switch ($r) {
        '1' { Test-DnsSpeed }
        '2' {
            for ($i = 0; $i -lt $DnsOpcoes.Count; $i++) { Write-Host ('[{0}] {1}' -f ($i + 1), $DnsOpcoes[$i].Nome) }
            $n = Ui-Prompt 'Número'
            if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $DnsOpcoes.Count) {
                New-Restore
                Write-Host 'Aplicando DNS:' -ForegroundColor Cyan
                Set-DnsAll $DnsOpcoes[[int]$n - 1].V4
            }
        }
        '3' { Write-Host 'Voltando para DNS automático:' -ForegroundColor Cyan; Set-DnsAll @() }
        '4' { Test-Latency }
        '5' {
            if ($script:Simular) { Write-Host '(simulação) executaria: ipconfig /flushdns, /release, /renew, netsh winsock reset, netsh int ip reset' -ForegroundColor Yellow; return }
            if (Ask 'Limpar cache de DNS') { ipconfig /flushdns | Out-Null; Write-Host '   ok' -ForegroundColor Green }
            if (Ask 'Renovar o IP (a internet cai por alguns segundos)') { ipconfig /release | Out-Null; ipconfig /renew | Out-Null; Write-Host '   ok' -ForegroundColor Green }
            if (Ask 'Resetar Winsock e pilha IP (resolve falhas de conexão; exige reiniciar o PC)') {
                netsh winsock reset | Out-Null; netsh int ip reset | Out-Null
                Write-Host '   ok. Reinicie o PC.' -ForegroundColor Green
            }
        }
    }
}

# ---------------------------------------------------------------- Memória RAM
$MemTypeCode = @'
using System;
using System.Runtime.InteropServices;
public static class ZynxMem {
    [DllImport("ntdll.dll")] static extern int NtSetSystemInformation(int infoClass, IntPtr info, int length);
    [DllImport("psapi.dll")] static extern int EmptyWorkingSet(IntPtr process);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr process, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValue(string system, string name, out long luid);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr token, bool disableAll, ref TokPriv newState, int length, IntPtr prev, IntPtr ret);
    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct TokPriv { public int Count; public long Luid; public int Attr; }

    public static bool PurgeStandby() {
        IntPtr token;
        if (!OpenProcessToken(GetCurrentProcess(), 0x28, out token)) return false;
        TokPriv tp = new TokPriv();
        tp.Count = 1; tp.Attr = 2;
        long luid;
        if (!LookupPrivilegeValue(null, "SeProfileSingleProcessPrivilege", out luid)) return false;
        tp.Luid = luid;
        if (!AdjustTokenPrivileges(token, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero)) return false;
        IntPtr cmd = Marshal.AllocHGlobal(4);
        Marshal.WriteInt32(cmd, 4);
        int r = NtSetSystemInformation(80, cmd, 4);
        Marshal.FreeHGlobal(cmd);
        return r == 0;
    }

    public static int TrimAll() {
        int n = 0;
        foreach (System.Diagnostics.Process p in System.Diagnostics.Process.GetProcesses()) {
            try { if (p.Id > 4 && EmptyWorkingSet(p.Handle) != 0) n++; } catch { } finally { p.Dispose(); }
        }
        return n;
    }
}
'@
function Ensure-MemType {
    if (-not ('ZynxMem' -as [type])) { Add-Type -TypeDefinition $MemTypeCode -ErrorAction Stop }
}
function Show-MemInfo {
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $pm = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
        $tot    = [double]$os.TotalVisibleMemorySize * 1KB
        $livre  = [double]$os.FreePhysicalMemory * 1KB
        $stand  = [double]$pm.StandbyCacheNormalPriorityBytes + [double]$pm.StandbyCacheReserveBytes + [double]$pm.StandbyCacheCoreBytes
        Write-Host ("   Total: {0} GB | Disponível: {1} GB | Em espera (cache): {2} GB" -f [math]::Round($tot / 1GB, 1), [math]::Round($livre / 1GB, 1), [math]::Round($stand / 1GB, 1))
    } catch { Write-Host "   Não consegui ler o estado da memória: $($_.Exception.Message)" -ForegroundColor Yellow }
}
function Menu-Memoria {
    Ui-Header 'MEMÓRIA RAM' 'standby e working set'
    Show-MemInfo
    Ui-Section 'AÇÕES'
    Ui-MenuItem ' 1' 'Limpar a lista de espera (standby)' 'mesma técnica do ISLC'
    Ui-MenuItem ' 2' 'Reduzir working set' 'todos os processos'
    Ui ''
    Ui '  Seja realista: RAM "em espera" é cache útil. Só ajuda quando há travadas' $C.Muted
    Ui '  com o cache muito cheio, e o efeito é temporário.' $C.Muted
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    if ($r -ne '1' -and $r -ne '2') { return }
    if ($script:Simular) { Write-Host '(simulação) nada foi alterado.' -ForegroundColor Yellow; return }
    try {
        Ensure-MemType
        if ($r -eq '1') {
            if ([ZynxMem]::PurgeStandby()) { Write-Host 'Lista de espera limpa.' -ForegroundColor Green } else { Write-Host 'O Windows recusou a operação.' -ForegroundColor Red }
        } else {
            $n = [ZynxMem]::TrimAll()
            Write-Host "Working set reduzido em $n processos. Pode haver pequenas travadas enquanto os apps recarregam páginas." -ForegroundColor Green
        }
        Log "MEMORIA opcao $r"
        Show-MemInfo
    } catch { Write-Host "Falhou: $($_.Exception.Message)" -ForegroundColor Red }
}

# ---------------------------------------------------------------- Serviços (gerenciador)
$ServicosLista = @(
    @{ S = 'DiagTrack';        D = 'Telemetria (Experiências do Usuário Conectado)' },
    @{ S = 'dmwappushservice'; D = 'Mensagens push de telemetria' },
    @{ S = 'MapsBroker';       D = 'Mapas offline baixados' },
    @{ S = 'RetailDemo';       D = 'Modo demonstração de loja' },
    @{ S = 'Fax';              D = 'Fax' },
    @{ S = 'WMPNetworkSvc';    D = 'Compartilhamento de mídia do Windows Media Player' },
    @{ S = 'SysMain';          D = 'Superfetch (ajuda em HD, quase inútil em SSD)' },
    @{ S = 'WSearch';          D = 'Indexação da pesquisa (se desativar, a busca fica lenta)' },
    @{ S = 'Spooler';          D = 'Impressão (desative só se você NÃO usa impressora)' },
    @{ S = 'lfsvc';            D = 'Serviço de localização' },
    @{ S = 'PhoneSvc';         D = 'Serviço de telefone (Phone Link)' },
    @{ S = 'icssvc';           D = 'Hotspot móvel do Windows' },
    @{ S = 'SCardSvr';         D = 'Cartão inteligente' },
    @{ S = 'WerSvc';           D = 'Relatório de erros do Windows' },
    @{ S = 'XblAuthManager';   D = 'Xbox Live: autenticação (NÃO desative se usa Game Pass, Xbox app ou jogos da Loja)'; Aviso = $true },
    @{ S = 'XblGameSave';      D = 'Xbox Live: saves na nuvem (NÃO desative se usa Game Pass)'; Aviso = $true },
    @{ S = 'XboxNetApiSvc';    D = 'Xbox Live: rede (NÃO desative se usa Game Pass)'; Aviso = $true },
    @{ S = 'XboxGipSvc';       D = 'Acessórios Xbox (controles)'; Aviso = $true }
)
function Get-StartText($svc) {
    $p = "$SvcBase\$svc"
    if (-not (Test-Path $p)) { return $null }
    $k = Get-Item $p
    $s = $k.GetValue('Start'); $d = $k.GetValue('DelayedAutostart')
    if ($s -eq 2) { if ($d -eq 1) { return 'Automático (atrasado)' } else { return 'Automático' } }
    if ($s -eq 3) { return 'Manual' }
    if ($s -eq 4) { return 'Desativado' }
    return "tipo $s"
}
function Menu-Servicos {
    Ui-Header 'SERVIÇOS DO WINDOWS' 'Manual = só quando precisa · Desativado = nunca inicia'
    $itens = @()
    foreach ($s in $ServicosLista) {
        $txt = Get-StartText $s.S
        if ($txt) { $itens += [pscustomobject]@{ S = $s.S; D = $s.D; Aviso = $s.Aviso; Atual = $txt } }
    }
    if ($itens.Count -eq 0) { Write-Host 'Nenhum dos serviços da lista existe neste PC.'; return }
    for ($i = 0; $i -lt $itens.Count; $i++) {
        $cor = if ($itens[$i].Aviso) { 'Yellow' } else { 'White' }
        Write-Host ('[{0}] {1}  ->  {2}' -f ($i + 1), $itens[$i].D, $itens[$i].Atual) -ForegroundColor $cor
    }
    Write-Host ''
    $r = Ui-Prompt 'Números dos serviços a alterar (ex: 1,3) ou Enter para cancelar'
    if ([string]::IsNullOrWhiteSpace($r)) { return }
    $idx = $r -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ - 1 } | Where-Object { $_ -ge 0 -and $_ -lt $itens.Count }
    if (-not $idx) { Write-Host 'Nenhum número válido.'; return }
    $m = (Ui-Prompt 'Mudar para: [M] Manual (mais seguro) ou [D] Desativado').Trim().ToUpper()
    if ($m -ne 'M' -and $m -ne 'D') { return }
    $alvo = if ($m -eq 'M') { 3 } else { 4 }
    New-Restore
    foreach ($i in $idx) {
        $it = $itens[$i]
        Write-Host ('-> {0}' -f $it.S) -ForegroundColor Cyan
        if ($it.Aviso -and -not $script:Simular) {
            Write-Host '   AVISO: serviço do Xbox. Desativar quebra Game Pass, login Xbox e alguns jogos da Loja.' -ForegroundColor Yellow
            if (-not (Ask '   Alterar mesmo assim')) { continue }
        }
        Set-Reg "$SvcBase\$($it.S)" 'Start' $alvo
    }
    if (-not $script:Simular) { Write-Host 'Pronto. Vale após reiniciar. O Desfazer restaura.' -ForegroundColor Green }
}

# ---------------------------------------------------------------- Drivers e programas (winget)
function Menu-Atualizacoes {
    Ui-Header 'DRIVERS E PROGRAMAS' 'opções 1 a 3 usam a internet (winget da Microsoft)'
    Ui-MenuItem ' 1' 'Listar programas com atualização disponível'
    Ui-MenuItem ' 2' 'Atualizar TODOS os programas'
    Ui-MenuItem ' 3' 'Instalar runtimes para jogos' 'VC++, DirectX, .NET Desktop'
    Ui-MenuItem ' 4' 'Páginas oficiais de driver' 'NVIDIA, AMD, Intel'
    Ui-MenuItem ' 5' 'Abrir o Windows Update'
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    $temWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
    if (@('1', '2', '3') -contains $r -and -not $temWinget) {
        Write-Host 'winget não encontrado. Instale "Instalador de Aplicativo" na Microsoft Store e tente de novo.' -ForegroundColor Red
        return
    }
    switch ($r) {
        '1' { winget upgrade --accept-source-agreements }
        '2' {
            if ($script:Simular) { Write-Host '(simulação) executaria: winget upgrade --all' -ForegroundColor Yellow; return }
            if (Ask 'Atualizar todos os programas agora') {
                winget upgrade --all --include-unknown --accept-source-agreements --accept-package-agreements
            }
        }
        '3' {
            $pacotes = @(
                @{ Id = 'Microsoft.VCRedist.2015+.x64';           Nome = 'Visual C++ 2015-2022 (64 bits)' },
                @{ Id = 'Microsoft.VCRedist.2015+.x86';           Nome = 'Visual C++ 2015-2022 (32 bits)' },
                @{ Id = 'Microsoft.DirectX';                      Nome = 'DirectX End-User Runtime' },
                @{ Id = 'Microsoft.DotNet.DesktopRuntime.8';      Nome = '.NET Desktop Runtime 8' }
            )
            foreach ($p in $pacotes) {
                if ($script:Simular) { Write-Host ("(simulação) instalaria {0}" -f $p.Nome) -ForegroundColor Yellow; continue }
                if (Ask ("Instalar {0}" -f $p.Nome)) {
                    winget install --id $p.Id -e --accept-source-agreements --accept-package-agreements
                }
            }
        }
        '4' {
            $gpus = (Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name }) -join ' | '
            Write-Host ("Placas detectadas: {0}" -f $gpus) -ForegroundColor Gray
            if ($gpus -match 'NVIDIA')        { Start-Process 'https://www.nvidia.com/Download/index.aspx' }
            if ($gpus -match 'AMD|Radeon')    { Start-Process 'https://www.amd.com/en/support' }
            if ($gpus -match 'Intel')         { Start-Process 'https://www.intel.com/content/www/us/en/download-center/home.html' }
            if ($gpus -notmatch 'NVIDIA|AMD|Radeon|Intel') { Write-Host 'Não reconheci a marca da placa. Procure o driver no site do fabricante.' }
        }
        '5' { Start-Process 'ms-settings:windowsupdate' }
    }
}

# ---------------------------------------------------------------- Manutenção
function Menu-Manutencao {
    Ui-Header 'MANUTENÇÃO' 'nada aqui apaga seus arquivos'
    Ui-MenuItem ' 1' 'Verificar arquivos do sistema' 'sfc /scannow'
    Ui-MenuItem ' 2' 'Reparar imagem do Windows' 'DISM RestoreHealth · usa internet'
    Ui-MenuItem ' 3' 'Limpar componentes antigos' 'DISM StartComponentCleanup'
    Ui-MenuItem ' 4' 'Verificar o disco' 'somente leitura'
    Ui-MenuItem ' 5' 'Otimizar unidades' 'TRIM em SSD / desfrag em HD'
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    if ($script:Simular -and $r -match '^[1-5]$') { Write-Host '(simulação) nada foi executado.' -ForegroundColor Yellow; return }
    switch ($r) {
        '1' { sfc /scannow }
        '2' { DISM /Online /Cleanup-Image /RestoreHealth }
        '3' { DISM /Online /Cleanup-Image /StartComponentCleanup }
        '4' {
            foreach ($v in (Get-Volume | Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter })) {
                Write-Host ("Verificando {0}: ..." -f $v.DriveLetter) -ForegroundColor Gray
                Repair-Volume -DriveLetter $v.DriveLetter -Scan
            }
        }
        '5' {
            foreach ($v in (Get-Volume | Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter })) {
                Write-Host ("Otimizando {0}: ..." -f $v.DriveLetter) -ForegroundColor Gray
                try { Optimize-Volume -DriveLetter $v.DriveLetter -Verbose -ErrorAction Stop } catch { Write-Host "   ! $($_.Exception.Message)" -ForegroundColor Yellow }
            }
        }
    }
}

# ---------------------------------------------------------------- Otimização rápida
function Quick-Optimize {
    $sel = @($Tweaks | Where-Object { $_.Nivel -eq 1 })
    Ui-Header 'OTIMIZAÇÃO RÁPIDA' 'Nível 1 (seguro) + temporários + cache de DNS'
    foreach ($t in $sel) { Ui-MenuItem ([string]$t.Id) $t.Nome $t.Ganho }
    if (-not (Ask 'Executar')) { return }
    New-Restore
    $i = 0
    foreach ($t in $sel) { $i++; Ui-Progress $i $sel.Count $t.Nome; Apply-Tweak $t }
    $b = [long]0
    $b += Clear-Folder $env:TEMP
    $b += Clear-Folder "$env:SystemRoot\Temp"
    Show-Freed $b
    if (-not $script:Simular) { ipconfig /flushdns | Out-Null }
    Ui ''
    if ($script:Simular) { Ui-Warn 'Simulação concluída: nada foi alterado.' }
    else { Ui-Ok 'Pronto. Reinicie o PC para tudo entrar em vigor.' }
}

function Menu-Pacotes {
    Ui-Header 'PACOTES PRONTOS' 'escolha um nível de agressividade'
    Ui-MenuItem ' 1' 'Seguro' 'nível 1'
    Ui-MenuItem ' 2' 'Completo' 'níveis 1 e 2'
    Ui-MenuItem ' 3' 'Competitivo' 'níveis 1 e 2 + mouse sem aceleração'
    $r = (Ui-Prompt 'Escolha (Enter cancela)').Trim()
    switch ($r) {
        '1' { Apply-Pack 1 'SEGURO (nível 1)' @() }
        '2' { Apply-Pack 2 'COMPLETO (níveis 1 e 2)' @() }
        '3' { Apply-Pack 2 'COMPETITIVO (níveis 1 e 2 + mouse sem aceleração)' @(14) }
    }
}

function Show-License {
    Ui ''
    Ui-Logo
    Ui ''
    Ui-Header 'LICENÇA' "Zynx Optimizer $Versao"
    Ui-Status 'Licença' 'GNU AGPL v3.0 (AGPL-3.0-only)' $C.Brand
    Ui ''
    Ui '  Você pode usar, estudar, modificar e redistribuir este programa.' $C.Text
    Ui '  Versões modificadas distribuídas também devem ser AGPLv3 com o código aberto.' $C.Muted
    Ui '  Sem garantia. O Desfazer e o modo Simular existem por isso.' $C.Muted
    Ui ''
    Ui-Status 'Código-fonte' $RepoUrl $C.Accent
    Ui-Status 'Texto completo' 'arquivo LICENSE ou gnu.org/licenses/agpl-3.0.html' $C.Muted
}

# ---------------------------------------------------------------- Menu
function Show-Menu {
    Clear-Host
    Ui ''
    Ui-Logo
    Ui ''
    Ui ('  ' + ('═' * ($UiW - 4))) $C.Line
    Ui '  WINDOWS 10/11  ·  100% GRATUITO  ·  CÓDIGO ABERTO  ·  SEM TELEMETRIA' $C.Muted
    if ($script:Simular) { Ui '  ● SIMULAÇÃO ATIVA — nenhuma alteração será aplicada' $C.Warn -Bold }
    Ui ''

    Ui-Header 'MENU PRINCIPAL' 'Comece em 1 para diagnosticar. Use S para simular antes de aplicar.'
    Ui-MenuItem ' 1' 'Informações do PC + alertas'        'XMP/EXPO, Hz do monitor, notebook'
    Ui-MenuItem ' 2' 'OTIMIZAÇÃO RÁPIDA'                 '1 clique: nível 1 + limpeza'
    Ui-MenuItem ' 3' 'Pacotes prontos'                    'seguro / completo / competitivo'
    Ui-MenuItem ' 4' 'Ajustes um a um'                    '28 opções, com ganho e risco'
    Ui-MenuItem ' 5' 'Perfis por jogo'                    'Steam, GPU, tela cheia, CPU'

    Ui-Header 'SISTEMA / MANUTENÇÃO'
    Ui-MenuItem ' 6' 'Rede: DNS, latência e reparo'        'teste e troca reversível'
    Ui-MenuItem ' 7' 'Memória RAM'                        'standby e working set'
    Ui-MenuItem ' 8' 'Serviços do Windows'                '18 serviços, Manual/Desativado'
    Ui-MenuItem ' 9' 'Programas da inicialização'         'desligar o que abre com o Windows'
    Ui-MenuItem '10' 'Limpeza de temporários'             'caches, DNS, lixeira, shaders'
    Ui-MenuItem '11' 'Remover apps pré-instalados'        'lista conservadora + avançada'
    Ui-MenuItem '12' 'Drivers e programas'                'winget, runtimes, sites oficiais'
    Ui-MenuItem '13' 'Manutenção do Windows'              'SFC, DISM, disco, TRIM'

    Ui-Header 'ATALHOS / INFO'
    Ui-MenuItem '14' 'Onde estão os maiores ganhos'       'fora do Windows'
    Ui-MenuItem '15' 'Como medir FPS antes e depois'      'CapFrameX / PresentMon'
    Ui-MenuItem ' D' 'DESFAZER tudo'                      'restaura registro, serviços e DNS'
    Ui-MenuItem ' S' ('Modo simular: ' + $(if ($script:Simular) { 'LIGADO' } else { 'desligado' })) 'alterne para testar sem mudar nada'
    Ui-MenuItem ' L' 'Licença e código-fonte'             'AGPL-3.0'
    Ui-MenuItem ' 0' 'Sair'
    Ui ''
    Ui-Rule
    Ui ("   Logs e backup: {0}" -f $Base) $C.Dim
}

while ($true) {
    Show-Menu
    $op = (Ui-Prompt 'Escolha').Trim()
    switch ($op.ToUpper()) {
        '1'  { Show-Report;       Wait-Enter }
        '2'  { Quick-Optimize;    Wait-Enter }
        '3'  { Menu-Pacotes;      Wait-Enter }
        '4'  { Choose-Tweaks;     Wait-Enter }
        '5'  { Menu-Games;        Wait-Enter }
        '6'  { Menu-Rede;         Wait-Enter }
        '7'  { Menu-Memoria;      Wait-Enter }
        '8'  { Menu-Servicos;     Wait-Enter }
        '9'  { Disable-Startup;   Wait-Enter }
        '10' { Clean-All;         Wait-Enter }
        '11' { Remove-Apps;       Wait-Enter }
        '12' { Menu-Atualizacoes; Wait-Enter }
        '13' { Menu-Manutencao;   Wait-Enter }
        '14' { Show-ManualTips;   Wait-Enter }
        '15' { Show-HowToMeasure; Wait-Enter }
        'D'  { Undo-All;          Wait-Enter }
        'S'  { $script:Simular = -not $script:Simular }
        'L'  { Show-License;      Wait-Enter }
        '0'  { exit }
    }
}
