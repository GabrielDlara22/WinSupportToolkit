function Reset-WindowsUpdate {
    <#
    .SYNOPSIS
        Reseta os componentes do Windows Update (resolve updates travados ou com erro).

    .DESCRIPTION
        Para os serviços do Windows Update, renomeia as pastas SoftwareDistribution e catroot2
        (mantendo backup .bak) e reinicia os serviços. Requer admin.

    .EXAMPLE
        Reset-WindowsUpdate -WhatIf

    .EXAMPLE
        Reset-WindowsUpdate
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param()

    Assert-Admin 'resetar o Windows Update'

    $servicos = 'wuauserv', 'bits', 'cryptsvc', 'msiserver'
    $pastas   = "$env:SystemRoot\SoftwareDistribution", "$env:SystemRoot\System32\catroot2"

    if (-not $PSCmdlet.ShouldProcess('Windows Update', 'Resetar componentes')) { return }

    Write-Step 'Parando serviços...' Info
    foreach ($s in $servicos) { Stop-Service $s -Force -ErrorAction SilentlyContinue }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    foreach ($p in $pastas) {
        if (Test-Path $p) {
            try {
                Rename-Item $p "$p.$stamp.bak" -ErrorAction Stop
                Write-Step "Renomeado: $p -> $p.$stamp.bak" Ok
            } catch {
                Write-Step "Não foi possível renomear $p : $_" Warn
            }
        }
    }

    Write-Step 'Iniciando serviços...' Info
    foreach ($s in $servicos) { Start-Service $s -ErrorAction SilentlyContinue }

    Write-Step 'Windows Update resetado. Procure atualizações novamente em Configurações > Windows Update.' Ok
}
