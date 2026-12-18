# NOTICE — Zynx Optimizer

Este projeto é distribuído sob a **GNU Affero General Public License v3.0**
(`AGPL-3.0-only`). O texto integral da licença está no arquivo `LICENSE`.

## Modificações (AGPLv3, seção 5)

Em **18/12/2026**, ZynxOptimizer modificou este código:

- interface do terminal redesenhada (tema dark lilás/ciano, logo ASCII, painéis,
  badges, barra de progresso e prompts padronizados) no bloco `CAMADA VISUAL`;
- padronização das mensagens das telas e dos prompts;
- versão elevada para `1.1.0`;
- criação dos assets visuais em `assets/` (`generate-assets.ps1` e os 4 PNGs);
- atualização do `README.md` e preenchimento dos dados de autoria/repositório;
- correção do logo ASCII na v1.1.1 (a arte anterior soletrava `YUNX` por engano);
- ajuste final na v1.1.2: traço do `Z` fechado com bloco cheio, sem pedaço faltando.

**A lógica dos ajustes de sistema não foi alterada.** A modificação é sinalizada
também no cabeçalho de `ZynxOptimizer.ps1`, conforme exige a licença.

## Código-fonte

O código-fonte completo e o histórico público estão em:

<https://github.com/ZynxOptimizer/zynx-optimizer>

Se você redistribuir uma versão modificada, mantenha este aviso, o cabeçalho do
script e o arquivo `LICENSE`, disponibilize o código-fonte correspondente sob
AGPLv3 e indique claramente as suas próprias alterações e a data.

## Isenção de garantia

Este programa é distribuído **sem nenhuma garantia**, nos termos das seções 15
e 16 da AGPLv3. Use o modo *Simular* e o *Desfazer* e teste antes de aplicar em
uma máquina de produção.

## Assets e fontes

Os PNGs em `assets/` são gerados localmente por `generate-assets.ps1` com GDI+
do próprio Windows; não incorporam imagens, logotipos ou fontes de terceiros.
A fonte usada é a `Segoe UI`, instalada no sistema — nenhum arquivo de fonte é
redistribuído.
