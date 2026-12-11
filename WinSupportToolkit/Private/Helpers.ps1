function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Assert-Admin {
    param([string]$Acao = 'esta operação')
    if (-not (Test-IsAdmin)) {
        throw "É necessário executar o PowerShell como Administrador para $Acao."
    }
}

function Get-FolderSize {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    $sum = (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue |
            Measure-Object -Property Length -Sum).Sum
    if ($sum) { [int64]$sum } else { 0 }
}

function Write-Step {
    param([string]$Message, [ValidateSet('Info','Ok','Warn','Erro')][string]$Level = 'Info')
    $color = @{ Info = 'Cyan'; Ok = 'Green'; Warn = 'Yellow'; Erro = 'Red' }[$Level]
    $tag   = @{ Info = '[..]'; Ok = '[OK]'; Warn = '[!!]'; Erro = '[XX]' }[$Level]
    Write-Host "$tag $Message" -ForegroundColor $color
}
