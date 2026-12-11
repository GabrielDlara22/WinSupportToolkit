function Optimize-PC {
    <#
    .SYNOPSIS
        Faz uma limpeza e otimização segura da máquina.

    .DESCRIPTION
        - Limpa arquivos temporários do usuário (e do Windows, se admin)
        - Esvazia a Lixeira (opcional)
        - Desativa itens de inicialização indicados (sem apagar, igual ao Gerenciador de Tarefas)
        - Ajusta o plano de energia (opcional)
        Suporta -WhatIf para simular sem alterar nada.

    .PARAMETER EmptyRecycleBin
        Esvazia a Lixeira.

    .PARAMETER DisableStartup
        Nomes (aceita curinga) de itens de inicialização do usuário a desativar. Ex: 'MicrosoftEdgeAutoLaunch*'

    .PARAMETER PowerPlan
        Equilibrado | AltoDesempenho | Economia

    .EXAMPLE
        Optimize-PC -WhatIf

    .EXAMPLE
        Optimize-PC -EmptyRecycleBin -DisableStartup 'MicrosoftEdgeAutoLaunch*','Microsoft.Lists' -PowerPlan AltoDesempenho
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [switch]$EmptyRecycleBin,
        [string[]]$DisableStartup,
        [ValidateSet('Equilibrado', 'AltoDesempenho', 'Economia')]
        [string]$PowerPlan
    )

    $liberado = 0

    # 1. Temporários
    $pastas = @($env:TEMP)
    if (Test-IsAdmin) { $pastas += 'C:\Windows\Temp' }
    foreach ($p in $pastas) {
        if ($PSCmdlet.ShouldProcess($p, 'Limpar arquivos temporários')) {
            $antes = Get-FolderSize $p
            Get-ChildItem $p -Force -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            $diff = $antes - (Get-FolderSize $p)
            $liberado += $diff
            Write-Step ("{0}: {1:N2} GB liberados" -f $p, ($diff / 1GB)) Ok
        }
    }

    # 2. Lixeira
    if ($EmptyRecycleBin -and $PSCmdlet.ShouldProcess('Lixeira', 'Esvaziar')) {
        try { Clear-RecycleBin -Force -ErrorAction Stop; Write-Step 'Lixeira esvaziada' Ok }
        catch { Write-Step "Lixeira: $_" Warn }
    }

    # 3. Inicialização
    if ($DisableStartup) {
        $run  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
        $appr = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
        $itens = (Get-Item $run).Property
        foreach ($padrao in $DisableStartup) {
            $alvos = $itens | Where-Object { $_ -like $padrao }
            if (-not $alvos) { Write-Step "Item de inicialização não encontrado: $padrao" Warn; continue }
            foreach ($n in $alvos) {
                if ($PSCmdlet.ShouldProcess($n, 'Desativar na inicialização')) {
                    if (-not (Test-Path $appr)) { New-Item $appr -Force | Out-Null }
                    Set-ItemProperty $appr -Name $n -Type Binary -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0))
                    Write-Step "Desativado na inicialização: $n" Ok
                }
            }
        }
    }

    # 4. Plano de energia
    if ($PowerPlan) {
        $guids = @{
            Equilibrado    = '381b4222-f694-41f0-9685-ff5bb260df2e'
            AltoDesempenho = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
            Economia       = 'a1841308-3541-4fab-bc81-f71556f20b4a'
        }
        $g = $guids[$PowerPlan]
        if ($PSCmdlet.ShouldProcess($PowerPlan, 'Ativar plano de energia')) {
            powercfg /setactive $g 2>$null
            if ($LASTEXITCODE -ne 0) {
                powercfg -duplicatescheme $g $g | Out-Null
                powercfg /setactive $g
            }
            Write-Step "Plano de energia: $PowerPlan" Ok
        }
    }

    Write-Step ("Total liberado em temporários: {0:N2} GB" -f ($liberado / 1GB)) Info
}
