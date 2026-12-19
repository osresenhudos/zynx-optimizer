# Zynx Optimizer

[![Licença: AGPL v3](https://img.shields.io/badge/license-AGPL--3.0--only-7c3aed)](LICENSE)

Otimizador **gratuito, aberto e transparente** para Windows 10/11, escrito em PowerShell.

**Código-fonte:** <https://github.com/osresenhudos/zynx-optimizer>

Há também uma **interface gráfica** em C#/WinForms na pasta [`gui/`](gui/README.md), com os mesmos ajustes do CLI.

## Nossa posição

Não é sobre um aplicativo específico: é sobre a **categoria**. Otimizadores que prometem FPS mágico, exibem números simulados como se fossem medição, escondem o que alteram ou cobram por ajustes que o Windows já oferece de graça.

O Zynx existe para mostrar que dá para fazer diferente: **aberto, medido, reversível e sem cobrança**. Se um ajuste não traz ganho, nós dizemos isso. Se pode piorar, avisamos. E se pode ser feito de graça com as ferramentas do sistema, ensinamos em vez de vender.

- Sem login, sem conta e sem telemetria. **Funciona offline**: só as opções de DNS, ping e winget usam a internet, e só quando você escolhe.
- Tudo o que ele faz está escrito em `ZynxOptimizer.ps1`. Abra no Bloco de Notas e leia.
- Guarda o valor original de tudo que muda (registro, serviços, tarefas agendadas, DNS, inicialização): o **Desfazer** restaura como estava.
- Modo **Simular**: mostra o que mudaria sem alterar nada.
- **Não promete FPS.** O ganho depende do PC. Meça antes e depois (o menu explica como).

## Como usar

1. Baixe e **extraia** a pasta (não rode de dentro do zip).
2. Dê dois cliques em `Iniciar.bat` e aceite o pedido de administrador.
3. Comece pela opção 1 (informações e alertas) e pelo modo Simular (`S`).

O Windows pode mostrar um aviso do SmartScreen, porque o script não é assinado digitalmente.
Por isso o código é aberto: confira antes de rodar.

## Identidade visual

A interface do terminal foi redesenhada: tema **dark lilás/ciano**, logo ASCII, painéis com
título, badges de estado, indicadores de progresso e prompts padronizados. Tudo está no bloco
`CAMADA VISUAL` de `ZynxOptimizer.ps1`. Em terminais com ANSI (Windows Terminal, PowerShell 7
ou console Windows 10/11) você vê as cores exatas; nos demais, há fallback para as cores básicas.
A lógica dos ajustes não foi alterada.

Assets oficiais do canal/Discord em `assets/`:

| Arquivo | Uso |
|---------|-----|
| `avatar-800.png` | foto de perfil (YouTube / canais em geral) |
| `banner-youtube-2560x1440.png` | banner do canal (texto centralizado na área segura) |
| `discord-icon-1024.png` | ícone do servidor Discord |
| `discord-banner-960x540.png` | banner do servidor Discord |
| `banner-youtube-laranja-2560x1440.png` | versão laranja do banner, combinando com a PFP atual do canal |
| `discord-banner-laranja-960x540.png` | versão laranja do banner do Discord |
| `generate-assets.ps1` | regenera os PNGs lilás/ciano — rode com `powershell -ExecutionPolicy Bypass -File` |
| `generate-orange-banners.ps1` | regenera os banners laranja |

## Recursos

| Menu | O que faz |
|------|-----------|
| 1 Informações | CPU, GPU, RAM, discos, Hz do monitor, e alertas (XMP/EXPO desligado, monitor a 60 Hz, notebook) |
| 2 Otimização rápida | Nível 1 + limpeza de temporários e DNS, em um clique |
| 3 Pacotes | Seguro, Completo ou Competitivo |
| 4 Ajustes um a um | 28 ajustes em 3 níveis, cada um com descrição, ganho esperado e risco |
| 5 Perfis por jogo | Lê seus jogos da Steam (ou escolha um .exe): GPU de alto desempenho, tela cheia exclusiva e prioridade de CPU por jogo. Dicas para CS2, Valorant, Fortnite e GTA V |
| 6 Rede | Teste de velocidade de DNS, troca de DNS (reversível), teste de latência/jitter/perda, reparo de rede |
| 7 Memória RAM | Limpar a lista de espera (standby) e reduzir working sets |
| 8 Serviços | Gerenciar 18 serviços (Manual/Desativado), com aviso para os do Xbox |
| 9 Inicialização | Listar e desligar programas que abrem com o Windows |
| 10 Limpeza | Temporários, DNS, relatórios de erro, miniaturas, atualizações baixadas, lixeira, cache de shaders |
| 11 Debloat | Remove apps pré-instalados inúteis (lista conservadora + lista avançada opcional) |
| 12 Drivers e programas | winget (listar/atualizar tudo), runtimes para jogos, páginas oficiais de driver de vídeo |
| 13 Manutenção | SFC, DISM, verificação de disco (somente leitura), TRIM/desfragmentação |
| 14 Maiores ganhos | Lista do que rende mais, fora do Windows |

### Níveis dos ajustes

| Nível | Descrição |
|-------|-----------|
| 1 - seguro | Modo de Jogo, Game DVR off, plano Alto desempenho, apps em segundo plano off, Delivery Optimization sem upload, sem anúncios/sugestões, sem pop-up de Teclas de Aderência |
| 2 - avançado | Efeitos visuais reduzidos, telemetria mínima, sem Widgets/Copilot/busca web, MMCSS, tela cheia exclusiva, serviços inúteis off, sem recursos de consumidor/Cortana, sem reinício automático do Update, prioridade de primeiro plano, menos escritas no disco |
| 3 - opcional | Mouse sem aceleração, HAGS, transparência, SysMain, Integridade de memória (VBS/HVCI), drivers fora do Windows Update, Inicialização Rápida, power throttling, timer, conforto do Explorer |

## O que ele NÃO faz (de propósito)

- Não desliga o antivírus nem mitigações de segurança da CPU.
- Não "limpa registro".
- Não mexe em Nagle/TCP nem no "limite de 20% de banda" (mitos).
- Não desativa serviços essenciais sem aviso.

## Limites honestos

- Remoção de apps e limpezas **não** são desfazíveis pelo script.
- Os resultados variam por PC: em máquina forte e já bem configurada, o ganho pode ser pequeno.
- Foi escrito e verificado por análise de sintaxe e testes de lógica; teste numa VM antes de usar no seu PC principal.

## Aviso

Ajustes de sistema envolvem risco. O programa é fornecido **sem garantia**. Veja a licença.

## Licença

[GNU Affero General Public License v3.0](LICENSE) (`AGPL-3.0-only`).
Você pode usar, modificar e redistribuir. Versões modificadas distribuídas também precisam ser AGPLv3
com o código-fonte disponível, manter os avisos de autoria e indicar as alterações feitas — veja
[`NOTICE.md`](NOTICE.md). O texto integral da licença acompanha o repositório no arquivo `LICENSE`.
