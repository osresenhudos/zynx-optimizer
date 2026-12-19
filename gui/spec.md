# WOT — Spec do MVP

## Objetivo

Entregar um conjunto pequeno de ações de otimização/diagnóstico para Windows, **auditáveis e reversíveis**, sem cobrança e sem coleta de dados.

## Não objetivos (v1)

- Ganhos de desempenho prometidos/simulados.
- Tweaks agressivos de registro, debloat de sistema, remoção de componentes do Windows.
- Download/instalação de drivers ou executáveis de terceiros.
- Conta online, licença, telemetria, anúncios.
- Otimização automática por jogo.

## Modelo de ação

Toda ação deve implementar:

- `id`, `name`, `description`, `risk` (`low|medium|high`)
- `supported_os` (Win10/11)
- `preview()` — mostra exatamente o que vai mudar
- `apply()` — executa após confirmação; cria backup quando aplicável
- `undo()` — reverte a partir do backup
- `status()` — estado atual

### Regras

1. Nenhuma ação `high` no MVP.
2. Alteração de registro/serviço/inicialização exige backup antes.
3. Log local em `%ProgramData%\WOT\logs\` (ou `~/.local/share/wot/` em dev).
4. Dry-run padrão em CLI.
5. Sem `Invoke-Expression` em entrada externa; sem baixar scripts remotos.

## Ações do MVP

| ID | Ação | Risco | Reversível | Como |
|---|---|---:|---:|---|
| diag.system | Diagnóstico do sistema | low | n/a | WMI/CIM: CPU, GPU, RAM, disco |
| diag.startup | Listar apps de inicialização | low | n/a | StartupApproved/Run + Task Manager locations |
| clean.temp | Limpar temporários do usuário | low | parcial | `%TEMP%` (arquivos em uso ignorados) |
| clean.dns | Limpar cache DNS | low | n/a | `ipconfig /flushdns` |
| tweak.gamemode | Ativar/desativar Game Mode | low | sim | `HKCU\Software\Microsoft\GameBar` |
| tweak.powerplan | Selecionar plano de energia | low | sim | `powercfg` (salvar plano anterior) |
| tweak.startup | Habilitar/desabilitar item de inicialização | medium | sim | backup do estado + alteração pontual |

## Estrutura prevista

```
wot/
  README.md
  LICENSE
  docs/spec.md
  src/            # código (PowerShell ou .NET)
  scripts/        # build/dev
  tests/
```

## Decisões pendentes

- Stack: PowerShell (CLI primeiro) vs C# .NET (GUI).
- Distribuição: script assinado, binário release, ou ambos.
- Nome de executável/comando: `wot`.
