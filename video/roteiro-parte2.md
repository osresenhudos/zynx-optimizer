# Roteiro — Parte 2: A resposta gratuita

**Vídeo:** continuação da análise do OsukTune beta 1.02
**Duração alvo:** 10 a 12 minutos
**Tom:** direto, técnico, sem ataque pessoal. Criticar o produto, nunca pessoas.
**Regra de ouro:** tudo que você disser sobre o OsukTune está no PDF da Parte 1; tudo que você disser sobre o Zynx está no código do repo. Nada de número inventado.

> Aviso para gravação: esta é uma análise de produto, não acusação de crime. O PDF diz explicitamente que **não há evidência de malware** e que não se pode afirmar golpe. Mantenha essa ponderação.

---

## 00:00 — Cold open / gancho (Slide 1)

**Fala:**
"Na parte 1 a gente viu um programa que cobra R$ 36,90 por coisas que o Windows já faz. A pergunta que ficou foi: se é nativo, por que pagar? Nesta parte eu mostro o que eu fiz com essa resposta: um otimizador gratuito, de código aberto e sem telemetria. Sem login, sem assinatura, sem 'simulação' de FPS."

**Cena:** tela do terminal com o logo ZYNX correto; corte rápido para o repo no GitHub.

---

## 00:35 — Recap da Parte 1 (Slide 2)

**Fala:**
"Resumo rápido pra quem não viu. O arquivo analisado foi o mesmo do site: hash SHA-256 idêntico. O binário é .NET, sem assinatura digital e com identidade interna inconsistente — `BetaInfo.exe` e `OsukTune-1.21.exe`. O site vende 11 categorias por R$ 36,90, com '60% off' de R$ 92,25. E os ganhos de FPS aparecem no próprio site como **exemplo ilustrativo** e **simulação**."

**Cena:** slides com os 4 pontos; destaque visual na palavra "simulação".

---

## 01:30 — A pergunta central (Slide 3)

**Fala:**
"O código mexe em registro, WMI, DNS, serviços e chama `winget` e `ipconfig /flushdns`. Ou seja: operações que o Windows já oferece. A diferença não é a técnica — é o preço, a transparência e a confiança. Foi daí que nasceu o Zynx Optimizer."

**Cena:** slide com a pergunta grande em centro.

---

## 02:00 — Apresentando o Zynx (Slide 4)

**Fala:**
"Zynx Optimizer é um script PowerShell para Windows 10 e 11. Quatro pontos: é gratuito, é código aberto sob AGPLv3, funciona offline — só DNS, ping e winget usam internet, e só quando você escolhe — e não tem telemetria nem login. Tudo que ele faz está escrito num único arquivo que você abre no Bloco de Notas e lê."

**Cena:** terminal rodando o menu; zoom no cabeçalho "100% GRATUITO · CÓDIGO ABERTO · SEM TELEMETRIA".

---

## 02:50 — Prova, não promessa (Slide 5)

**Fala:**
"Não é papo. O repositório é público: `github.com/ZynxOptimizer/zynx-optimizer`. Tem licença AGPL integral, um `NOTICE.md` com a data e o que foi modificado, e o histórico de commits. Eu corrigi um bug do logo ASCII — aparecia YUNX por engano — e registrei a correção na versão 1.1.1 em vez de esconder."

**Cena:** mostrar o repo, o `NOTICE.md` e o commit `5ad8c80`.

---

## 03:40 — O que o menu faz (Slide 6)

**Fala:**
"São 15 entradas organizadas em três blocos. Diagnóstico com alertas de XMP/EXPO e Hz do monitor. Otimização rápida, pacotes seguro/completo/competitivo, 28 ajustes um a um com ganho e risco descritos. Perfis por jogo lendo a Steam. Rede com DNS reversível, latência e jitter. Memória, serviços, inicialização, limpeza, debloat, drivers e manutenção com SFC e DISM."

**Cena:** percorrer o menu com o cursor; não executar nada.

---

## 04:40 — Segurança de uso (Slide 7)

**Fala:**
"Duas ferramentas que eu considero obrigatórias em qualquer otimizador: **Simular** e **Desfazer**. O modo Simular mostra o que mudaria sem alterar nada. Antes de mexer em registro, serviço ou tarefa agendada, o script guarda o valor original — e o Desfazer restaura. Limpeza e apps removidos não voltam sozinhos, e isso está escrito no README."

**Cena:** digitar `S` no menu; mostrar o status "Modo simular: ligado" e a tela de Desfazer.

---

## 05:30 — Comparação justa (Slide 8)

**Fala:**
"Comparando o que está documentado: preço — R$ 36,90 contra zero. Código — fechado contra AGPL aberto. Assinatura digital — ausente no binário analisado; o Zynx é um script legível, e o Windows avisa que não é assinado, por isso o código é aberto. Login Google/Discord para ativar localmente de um lado; nenhum login do outro. Ganhos de FPS marcados como simulação de um lado; do nosso lado, a frase que mais repito: **não prometemos FPS**."

**Cena:** tabela lado a lado; marcadores VERDE/AMARELO, sem "vitória" automática.

---

## 06:40 — O que a gente NÃO faz (Slide 9)

**Fala:**
"Importante: não desligo antivírus, não mexo em mitigação de CPU, não limpo registro, não mexo em Nagle nem no mito dos 20% de banda, e não desativo serviço essencial sem aviso. Se um programa promete milagre, desconfie — inclusive do meu."

**Cena:** slide com lista de "não faz"; corte para o trecho do README.

---

## 07:20 — Identidade visual (Slide 10)

**Fala:**
"O canal e o servidor ganharam identidade própria: avatar, banner do YouTube, ícone e banner do Discord. Tudo gerado localmente, sem imagem de terceiro e sem fonte redistribuída. Se você quiser usar, os PNGs e o gerador estão na pasta `assets`."

**Cena:** mostrar os PNGs em tela cheia; logo ZYNX no terminal.

---

## 07:55 — Como testar (Slide 11)

**Fala:**
"Pra testar: abre o link, baixa o zip, extrai a pasta e roda `Iniciar.bat`. Aceita o pedido de administrador — alguns ajustes precisam. O SmartScreen pode avisar porque o script não é assinado; é exatamente por isso que o código está aberto. Comece pela opção 1, ligue o modo Simular e meça antes e depois."

**Cena:** mostrar o link na descrição; passar pela sequência de download/extração sem rodar ajustes reais.

---

## 08:20 — Transparência da análise (Slide 12)

**Fala:**
"Antes de fechar, deixa eu explicar como essa análise foi feita. O hash SHA-256 do download confere com o arquivo examinado. As capturas são dos sites e do binário, com data. Eu li metadados e strings sem executar o EXE de terceiro. Nenhum número foi inventado: a fonte é o próprio site e o próprio binário. E deixa claro: meu projeto é independente, sem afiliação nem parceria com a marca analisada. É análise de produto e opinião, não acusação de crime."

**Cena:** slide com os 5 pontos; mostrar o hash e a pasta de evidências do PDF.

---

## 08:45 — O que a gente NÃO afirma (Slide 13)

**Fala:**
"Regra número um: não falo 'vírus', não falo 'golpe', não falo 'ladrão' e não cito nome de pessoa física. Uso 'o produto', 'o binário', 'o site'. Segundo: escondo e-mail, usuário, ID de Discord e AnyDesk que aparecem no PDF — não precisa mostrar nada disso. Terceiro: não executo o EXE dele no vídeo, porque ele pede administrador e não tem assinatura; mostro só print e metadados, como o PDF fez. Quarto: se mostrar print, falo 'captura do site X em 18/12/2026' e não uso logo ou arte dele como se fossem meus. Quinto: não prometo FPS nem número que eu não medi. Crítica ao produto, nunca à pessoa."

**Cena:** slide com os quatro cartões; corte rápido para o README do Zynx na parte dos limites honestos.

---

## 09:10 — Se houver reclamação (Slide 14)

**Fala:**
"Se alguém discordar, a resposta é evidência: hash, captura com data, resposta da API, o texto dos sites. Se eu errei algum fato, corrijo e mostro a fonte — não apago o vídeo e não ataco ninguém. Isso é boa prática de conteúdo; não sou advogado e não estou dando consultoria jurídica."

**Cena:** slide final de transparência; encerrar com calma, sem música agressiva.

---

## 09:35 — Fechamento e CTA (Slide 15)

**Fala:**
"Não estou dizendo que o outro é vírus — a análise não provou isso. Estou dizendo que, com as mesmas operações nativas, dá pra fazer de graça, com código aberto e sem pedir login. Se você testar, me conta qual ajuste mudou alguma coisa no seu PC. Deixa um star no repo, compartilha o vídeo com quem paga por otimizador. Na próxima parte eu meço FPS antes e depois, com CaptFrame e PresentMon, sem número simulado."

**Cena:** logo ZYNX, link do repo, "Parte 3 — medição real".

---

## Notas de gravação

- Gravar em 1080p; terminal com fonte que tenha os caracteres de caixa (`╗ ╔ ╚ ╝ █ ░`). Windows Terminal ou PowerShell 7.
- Não executar ajustes durante a gravação; usar `S` (Simular) e o menu de informações.
- Evitar nome de empresa/pessoa física; falar "o produto", "o site", "o binário".
- Se citar o preço, citar também a API: `{"price":3690,"offerEnds":null,"enabled":true}` — sem data de fim de promoção.
- Manter a frase da Parte 1: "Não é malware confirmado. É um produto que eu não considero confiável."
- Cobrir ou croppar e-mails, usuários, IDs de Discord/AnyDesk que aparecerem nas capturas.
- Nunca rodar o EXE analisado durante a gravação; usar só prints e metadados.
- Usar "captura do site X em 18/12/2026" ao mostrar print; não reutilizar logo/arte do concorrente.
- Deixar claro que o Zynx é projeto independente, sem afiliação ou parceria.
- Não prometer FPS nem mostrar número não medido; "não prometemos FPS" é a frase segura.
- Em caso de reclamação: responder com hash, capturas datadas e fontes; corrigir erro factual sem apagar o vídeo nem atacar ninguém.

### Texto pronto para a descrição

Análise e opinião sobre o produto mostrado na Parte 1, com capturas e fontes datadas de 18/12/2026. Não afirmo que é malware nem que é golpe — a análise não provou isso e este vídeo não faz acusação contra pessoa física. Zynx Optimizer é um projeto independente, gratuito e de código aberto (AGPLv3), sem afiliação com a marca analisada: github.com/ZynxOptimizer/zynx-optimizer

Conteúdo informativo, não consultoria jurídica. Se algum fato estiver errado, me avise com a fonte que eu corrijo.
