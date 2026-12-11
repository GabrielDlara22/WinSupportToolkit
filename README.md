# 🛠️ WinSupportToolkit

Kit de ferramentas em **PowerShell** para suporte técnico Windows: diagnóstico, otimização e correção dos problemas mais comuns do dia a dia de um help desk.

> Feito a partir de casos reais de atendimento: câmera que não abre, PC lento, Windows Update travado...

## ✨ Funções

| Comando | O que faz | Admin? |
|---|---|---|
| `Get-HealthReport` | Relatório de saúde: sistema, CPU, RAM, discos (SMART), top processos, inicialização, erros críticos dos últimos 7 dias e **alertas automáticos**. Exporta em HTML. | Não |
| `Optimize-PC` | Limpa temporários, esvazia a Lixeira, desativa apps da inicialização e ajusta o plano de energia. Suporta `-WhatIf`. | Parcial |
| `Repair-Camera` | Diagnostica a câmera (status, driver, privacidade, GPO, apps prendendo) e, com `-Fix`, reinicia serviço/dispositivo, refaz varredura e desativa economia de energia USB. | Só com `-Fix` |
| `Reset-WindowsUpdate` | Para os serviços, renomeia `SoftwareDistribution`/`catroot2` (com backup) e reinicia. | Sim |

## 🚀 Instalação

```powershell
git clone https://github.com/GabrielDlara22/WinSupportToolkit.git
Import-Module .\WinSupportToolkit\WinSupportToolkit\WinSupportToolkit.psd1
```

Se o PowerShell bloquear scripts:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

## 📖 Exemplos

```powershell
# Relatório de saúde na tela e em HTML
Get-HealthReport -HtmlPath "$env:USERPROFILE\Desktop\saude.html"

# Simula a otimização sem alterar nada
Optimize-PC -EmptyRecycleBin -DisableStartup 'MicrosoftEdgeAutoLaunch*' -WhatIf

# Otimização de verdade
Optimize-PC -EmptyRecycleBin -DisableStartup 'MicrosoftEdgeAutoLaunch*','Microsoft.Lists' -PowerPlan AltoDesempenho

# Câmera: só diagnóstico / tentar corrigir
Repair-Camera
Repair-Camera -Fix

# Windows Update travado
Reset-WindowsUpdate
```

Todas as funções têm ajuda embutida: `Get-Help Repair-Camera -Full`

## 🛡️ Segurança

- Nada é apagado de forma irreversível fora das pastas temporárias e da Lixeira.
- Itens de inicialização são **desativados**, não removidos (reative pelo Gerenciador de Tarefas).
- `Reset-WindowsUpdate` mantém backup das pastas renomeadas.
- Use `-WhatIf` para ver o que seria feito antes de executar.

## 🗺️ Roadmap

- [ ] `Repair-Printer` (spooler, fila travada)
- [ ] `Repair-Network` (DNS flush, reset Winsock/TCP-IP)
- [ ] `Get-Inventory` (exportar inventário em CSV/JSON)
- [ ] Execução remota em várias máquinas (`-ComputerName`)
- [ ] Testes com Pester + GitHub Actions

## 📄 Licença

[MIT](LICENSE)
