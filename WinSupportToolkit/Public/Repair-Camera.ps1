function Repair-Camera {
    <#
    .SYNOPSIS
        Diagnostica e tenta corrigir a câmera que não abre.

    .DESCRIPTION
        Sem -Fix: apenas diagnóstico (dispositivos, status, privacidade, driver, apps que podem estar usando a câmera).
        Com -Fix (requer admin): fecha apps que prendem a câmera, reinicia o serviço Frame Server,
        reinicia o dispositivo, refaz a varredura de hardware e desativa a economia de energia USB da câmera.

    .EXAMPLE
        Repair-Camera

    .EXAMPLE
        Repair-Camera -Fix
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [switch]$Fix
    )

    Write-Step 'Procurando câmeras...' Info
    $cams = @(Get-PnpDevice -ErrorAction SilentlyContinue |
        Where-Object { ($_.Class -in 'Camera', 'Image' -or $_.FriendlyName -match 'cam') -and
                       $_.FriendlyName -notmatch 'DFU' })

    if (-not $cams) {
        Write-Step 'Nenhuma câmera encontrada. Verifique a tecla/chave física de privacidade ou o BIOS.' Erro
    }

    $diag = foreach ($c in $cams) {
        $drv = Get-CimInstance Win32_PnPSignedDriver -Filter "DeviceID='$($c.InstanceId.Replace('\','\\'))'" -ErrorAction SilentlyContinue
        [pscustomobject]@{
            Nome       = $c.FriendlyName
            Status     = $c.Status
            Presente   = $c.Present
            Driver     = $drv.DriverVersion
            DataDriver = if ($drv.DriverDate) { $drv.DriverDate.ToString('yyyy-MM-dd') } else { $null }
            InstanceId = $c.InstanceId
        }
    }
    $diag | Format-Table Nome, Status, Presente, Driver, DataDriver -AutoSize | Out-Host

    # Privacidade
    $consent = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam'
    $priv = (Get-ItemProperty $consent -ErrorAction SilentlyContinue).Value
    if ($priv -eq 'Deny') {
        Write-Step 'Acesso à câmera NEGADO nas configurações de privacidade do usuário.' Warn
    } else {
        Write-Step "Privacidade da câmera (usuário): $(if ($priv) { $priv } else { 'padrão' })" Info
    }
    $policy = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -ErrorAction SilentlyContinue).LetAppsAccessCamera
    if ($policy -eq 2) { Write-Step 'Política de grupo está BLOQUEANDO o acesso à câmera (LetAppsAccessCamera=2).' Warn }

    # Apps que costumam prender a câmera
    $suspeitos = 'ms-teams', 'Teams', 'WindowsCamera', 'Zoom', 'obs64', 'Skype', 'Discord'
    $abertos = Get-Process -Name $suspeitos -ErrorAction SilentlyContinue
    if ($abertos) { Write-Step "Apps que podem estar usando a câmera: $(($abertos.Name | Sort-Object -Unique) -join ', ')" Warn }

    if (-not $Fix) {
        Write-Step 'Somente diagnóstico. Rode "Repair-Camera -Fix" como admin para tentar corrigir.' Info
        return $diag
    }

    Assert-Admin 'corrigir a câmera'

    if ($abertos -and $PSCmdlet.ShouldProcess(($abertos.Name -join ', '), 'Fechar processos')) {
        $abertos | Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Step 'Apps fechados.' Ok
    }

    if ($PSCmdlet.ShouldProcess('FrameServer', 'Reiniciar serviço')) {
        foreach ($s in 'FrameServerMonitor', 'FrameServer') {
            Restart-Service $s -Force -ErrorAction SilentlyContinue
        }
        Write-Step 'Serviço Windows Camera Frame Server reiniciado.' Ok
    }

    foreach ($c in $cams | Where-Object Present) {
        if ($PSCmdlet.ShouldProcess($c.FriendlyName, 'Reiniciar dispositivo')) {
            Disable-PnpDevice -InstanceId $c.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            Enable-PnpDevice  -InstanceId $c.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
            Write-Step "Dispositivo reiniciado: $($c.FriendlyName)" Ok
        }

        # Desativa economia de energia USB no hub pai
        $pwr = Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue |
            Where-Object { $_.InstanceName -like "*$($c.InstanceId.Split('\')[1])*" }
        foreach ($p in $pwr) {
            if ($p.Enable -and $PSCmdlet.ShouldProcess($c.FriendlyName, 'Desativar economia de energia USB')) {
                Set-CimInstance -InputObject $p -Property @{ Enable = $false } -ErrorAction SilentlyContinue
                Write-Step 'Economia de energia USB desativada.' Ok
            }
        }
    }

    if ($PSCmdlet.ShouldProcess('Hardware', 'Verificar alterações')) {
        pnputil /scan-devices | Out-Null
        Write-Step 'Varredura de hardware concluída.' Ok
    }

    Write-Step 'Teste a câmera no app Câmera. Se ainda falhar, reinicie a máquina ou reinstale o driver do fabricante.' Info
}
