# AGENTS.md

Guia para agentes de IA (e humanos) que trabalham neste repositório.

## O que é este projeto

**Zynx Optimizer** — otimizador gratuito e open source para Windows 10/11.

- **CLI:** `ZynxOptimizer.ps1` (+ `Iniciar.bat`), PowerShell.
- **GUI:** `gui/src/Zynx.App/`, C# .NET 8 (WinForms).
- **Site:** `docs/index.html` (GitHub Pages em `https://osresenhudos.github.io/zynx-optimizer/`).
- **Licença:** AGPL-3.0-or-later. Todo código novo é distribuído sob a mesma licença.

## Estrutura

```
ZynxOptimizer.ps1        CLI (lógica, catálogo, menus)
Iniciar.bat              atalho da CLI (pede admin)
gui/src/Zynx.App/        GUI C#
gui/spec.md              especificação do MVP da GUI
docs/                    site estático (Pages)
.github/workflows/       CI de release
assets/                  identidade visual do canal/Discord
video/                   roteiro e slides
```

## Comandos

```bash
# GUI: build
dotnet build gui/src/Zynx.App/Zynx.App.csproj -c Release

# GUI: publish autocontido (single file)
dotnet publish gui/src/Zynx.App/Zynx.App.csproj -c Release -r win-x64 \
  --self-contained true -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:EnableCompressionInSingleFile=true -o dist

# CLI (em Windows)
powershell -ExecutionPolicy Bypass -File .\ZynxOptimizer.ps1

# Release (dispara o workflow)
git tag v1.2.1 && git push origin v1.2.1
```

## Princípios do produto (não negociáveis)

1. **Grátis e aberto.** Sem plano pago, sem paywall, sem conta.
2. **Transparente.** Cada ajuste mostra exatamente o que será alterado.
3. **Reversível.** Backup do valor original antes de qualquer mudança; o desfazer restaura (ou remove, se não existia).
4. **Sem telemetria.** Nada de coleta, login ou rastreio.
5. **Sem promessa de FPS.** Descrever ganho esperado *e* risco com honestidade.
6. **Segurança explícita.** Reduzir proteção (ex.: VBS/HVCI) só com aviso claro.

## Convenções de código

### PowerShell
- Compatível com Windows PowerShell 5.1 (não depender de recursos só do 7).
- Funções em `Verbo-Substantivo` (`Set-Reg`, `Apply-Tweak`).
- Preservar o bloco `CAMADA VISUAL`: cores e ícones vivem nele.

### C#
- `Nullable` habilitado; namespace `Zynx.App`.
- Toda ação de GUI herda `ZynxAction` e implementa `Preview()`, `Apply(stateDir)` e `Undo(stateDir)`.
- Ajustes de registro usam `RegistryTweak` com `RegSpec`; para serviços, `RequireExistingKey: true`.
- Estado local em `C:\ProgramData\Zynx\` (`logs/`, `backups/`).
- Texto da interface em pt-BR, com acentuação.

### Geral
- Não adicionar comentários dentro de arquivos JSON.
- Não commitar `bin/`, `obj/`, `dist/` nem executáveis.
- Manter descrições de ajustes em português, curtas e honestas.

## Testes

- A GUI deve ser testada em uma **VM Windows** com snapshot antes de qualquer release.
- Nunca rodar ajustes de registro/serviço no host de desenvolvimento.
- Para cada ação nova, validar: preview correto, apply grava backup e undo restaura o estado original.

## Git

- Branch principal: `master`.
- Commits descritivos (pt-BR ou inglês).
- Não criar tags nem publicar releases sem pedido explícito.

## O que NÃO fazer

- Adicionar telemetria, login, cobrança ou “plano Pro”.
- Prometer ganho de FPS ou exibir números simulados como medição.
- Baixar/instalar executáveis de terceiros silenciosamente.
- Desativar proteções de segurança sem um aviso visível ao usuário.
- Redistribuir binários de terceiros analisados.
