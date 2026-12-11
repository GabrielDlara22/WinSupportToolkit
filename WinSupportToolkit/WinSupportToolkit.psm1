#Requires -Version 5.1

# Carrega todas as funções públicas e privadas
$Private = @(Get-ChildItem -Path "$PSScriptRoot\Private\*.ps1" -ErrorAction SilentlyContinue)
$Public  = @(Get-ChildItem -Path "$PSScriptRoot\Public\*.ps1"  -ErrorAction SilentlyContinue)

foreach ($file in @($Private + $Public)) {
    try {
        . $file.FullName
    } catch {
        Write-Error "Falha ao carregar $($file.FullName): $_"
    }
}

Export-ModuleMember -Function $Public.BaseName
