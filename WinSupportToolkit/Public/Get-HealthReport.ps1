function Get-HealthReport {
    <#
    .SYNOPSIS
        Gera um relatório de saúde da máquina (sistema, CPU, RAM, discos, processos, inicialização e eventos críticos).

    .PARAMETER HtmlPath
        Se informado, salva o relatório também em HTML nesse caminho.

    .EXAMPLE
        Get-HealthReport

    .EXAMPLE
        Get-HealthReport -HtmlPath "$env:USERPROFILE\Desktop\saude.html"
    #>
    [CmdletBinding()]
    param(
        [string]$HtmlPath
    )

    $os   = Get-CimInstance Win32_OperatingSystem
    $cs   = Get-CimInstance Win32_ComputerSystem
    $cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1
    $bios = Get-CimInstance Win32_BIOS

    $uptime = (Get-Date) - $os.LastBootUpTime
    $ramTotal = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    $ramLivre = [math]::Round($os.FreePhysicalMemory / 1MB, 1)

    $discos = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
        [pscustomobject]@{
            Unidade   = $_.DeviceID
            TamanhoGB = [math]::Round($_.Size / 1GB, 1)
            LivreGB   = [math]::Round($_.FreeSpace / 1GB, 1)
            LivrePct  = [math]::Round($_.FreeSpace / $_.Size * 100, 0)
        }
    }

    $fisicos = Get-PhysicalDisk -ErrorAction SilentlyContinue |
        Select-Object FriendlyName, MediaType, HealthStatus,
            @{ n = 'TamanhoGB'; e = { [math]::Round($_.Size / 1GB, 0) } }

    $processos = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name,
        @{ n = 'RAM_MB'; e = { [int]($_.WorkingSet64 / 1MB) } }

    $inicializacao = Get-CimInstance Win32_StartupCommand | Select-Object Name, Command

    $eventos = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1, 2; StartTime = (Get-Date).AddDays(-7) } `
        -MaxEvents 15 -ErrorAction SilentlyContinue |
        Select-Object TimeCreated, ProviderName, Id,
            @{ n = 'Mensagem'; e = { ($_.Message -split "`n")[0] } }

    $alertas = New-Object System.Collections.Generic.List[string]
    foreach ($d in $discos) { if ($d.LivrePct -lt 15) { $alertas.Add("Pouco espaço livre em $($d.Unidade) ($($d.LivrePct)%)") } }
    foreach ($f in $fisicos) { if ($f.HealthStatus -ne 'Healthy') { $alertas.Add("Disco '$($f.FriendlyName)' com status $($f.HealthStatus)") } }
    if ($ramLivre / $ramTotal -lt 0.15) { $alertas.Add("Pouca RAM livre ($ramLivre GB de $ramTotal GB)") }
    if ($uptime.TotalDays -gt 7) { $alertas.Add("Máquina ligada há $([int]$uptime.TotalDays) dias sem reiniciar") }

    $report = [pscustomobject]@{
        Computador    = $env:COMPUTERNAME
        Data          = Get-Date
        Sistema       = "$($os.Caption) (build $($os.BuildNumber))"
        Modelo        = "$($cs.Manufacturer) $($cs.Model)"
        Serial        = $bios.SerialNumber
        CPU           = $cpu.Name.Trim()
        RAM_TotalGB   = $ramTotal
        RAM_LivreGB   = $ramLivre
        Uptime        = '{0}d {1}h {2}m' -f $uptime.Days, $uptime.Hours, $uptime.Minutes
        Discos        = $discos
        DiscosFisicos = $fisicos
        TopProcessos  = $processos
        Inicializacao = $inicializacao
        EventosCriticos = $eventos
        Alertas       = $alertas.ToArray()
    }

    if ($HtmlPath) {
        $css = @'
<style>
body{font-family:Segoe UI,Arial,sans-serif;margin:24px;color:#222;background:#fafafa}
h1{margin-bottom:4px} h2{border-bottom:2px solid #0078d4;padding-bottom:4px;margin-top:28px}
table{border-collapse:collapse;width:100%;background:#fff}
th,td{border:1px solid #ddd;padding:6px 10px;text-align:left;font-size:14px}
th{background:#0078d4;color:#fff}
.alerta{background:#fff4ce;border-left:4px solid #f7a600;padding:8px 12px;margin:6px 0}
.ok{background:#dff6dd;border-left:4px solid #107c10;padding:8px 12px}
</style>
'@
        $resumo = $report | Select-Object Computador, Data, Sistema, Modelo, Serial, CPU, RAM_TotalGB, RAM_LivreGB, Uptime
        $alertasHtml = if ($report.Alertas.Count) {
            ($report.Alertas | ForEach-Object { "<div class='alerta'>$_</div>" }) -join ''
        } else { "<div class='ok'>Nenhum alerta encontrado.</div>" }

        $body = @(
            "<h1>Relatório de saúde - $($report.Computador)</h1>"
            "<p>Gerado em $($report.Data)</p>"
            '<h2>Alertas</h2>'; $alertasHtml
            '<h2>Resumo</h2>';            ($resumo   | ConvertTo-Html -Fragment -As List)
            '<h2>Discos</h2>';            ($discos   | ConvertTo-Html -Fragment)
            '<h2>Discos físicos</h2>';    ($fisicos  | ConvertTo-Html -Fragment)
            '<h2>Top 10 processos (RAM)</h2>'; ($processos | ConvertTo-Html -Fragment)
            '<h2>Inicialização</h2>';     ($inicializacao | ConvertTo-Html -Fragment)
            '<h2>Eventos críticos/erros (7 dias)</h2>'; ($eventos | ConvertTo-Html -Fragment)
        ) -join "`n"

        ConvertTo-Html -Head $css -Body $body -Title "Saúde - $($report.Computador)" |
            Out-File -FilePath $HtmlPath -Encoding utf8
        Write-Step "Relatório HTML salvo em $HtmlPath" Ok
    }

    $report
}
