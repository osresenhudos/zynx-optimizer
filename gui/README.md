# Zynx Optimizer — GUI

Interface gráfica do Zynx, em C# / .NET 8 (WinForms), para Windows 10/11.

Mesmos princípios do CLI:

- **Local**: sem conta, sem login e sem telemetria.
- **Transparente**: cada ação mostra o que vai executar.
- **Reversível**: backup dos valores originais antes de alterar; desfazer restaura.
- **Sem promessas de FPS**: as descrições dizem o ganho esperado e o risco.

## Requisitos

- .NET 8 SDK (para compilar)
- Windows 10/11 (para executar)

## Compilar

```bash
dotnet publish gui/src/Zynx.App/Zynx.App.csproj -c Release -r win-x64 \
  --self-contained true \
  -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:EnableCompressionInSingleFile=true \
  -o dist
```

O resultado é `dist/Zynx.exe`, autocontido (não exige .NET instalado no PC de destino).

## Estrutura

- `src/Zynx.App/MainForm.cs` — janela principal, navegação e tema.
- `src/Zynx.App/Actions.cs` — modelo de ação (`preview` / `apply` / `undo`), registro e serviços.
- `src/Zynx.App/ZynxPack.cs` — catálogo portado do CLI.
- `spec.md` — especificação do MVP.

## Licença

AGPL-3.0-or-later. Veja `../LICENSE`.
