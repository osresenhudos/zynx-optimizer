# Roteiro de leitura — Parte 2

Leia em voz alta, uma linha por vez. Os marcadores `[SLIDE n]` são só a sua deixa para avançar o slide — não precisam ser falados.

---

[SLIDE 1]

Na parte um a gente abriu um programa que promete deixar o Windows mais rápido e cobra trinta e seis reais e noventa centavos por isso.

A pergunta que ficou no ar foi muito simples: se os ajustes são coisas que o Windows já faz, por que pagar?

Nesta parte eu mostro o que eu fiz com essa resposta.

Um otimizador gratuito, de código aberto, sem login e sem telemetria.

Sem assinatura misteriosa, sem conta, sem número de FPS inventado.

É o Zynx Optimizer.

[SLIDE 2]

Antes de seguir, um resumo rápido pra quem não viu a primeira parte.

O arquivo analisado era o mesmo que o site entrega. O hash SHA-256 conferiu, então não havia dúvida sobre qual binário estava sendo examinado.

Era um executável .NET, sem assinatura digital, com identidade interna inconsistente: em um lugar aparecia como BetaInfo, em outro como OsukTune 1.21.

O site vendia onze categorias chamadas de Pro por trinta e seis reais e noventa centavos, com um desconto de sessenta por cento sobre noventa e dois reais e vinte e cinco centavos.

E os ganhos de FPS, no próprio site, apareciam marcados como exemplo ilustrativo e como simulação.

[SLIDE 3]

Aqui está o ponto que me incomodou.

O código daquele programa mexeria em registro, usaria WMI para ler hardware, alteraria DNS, mexeria em serviços e chamaria ferramentas que o Windows já tem, como o winget e o comando para limpar o cache de DNS.

Ou seja, a técnica não era nenhum segredo.

A diferença não estava no que ele fazia. Estava no preço, na transparência e na confiança.

Foi exatamente daí que nasceu o Zynx Optimizer.

[SLIDE 4]

O Zynx é um script PowerShell para Windows 10 e 11 com quatro ideias fixas.

Primeiro: é gratuito, e ponto final.

Segundo: o código é aberto sob a licença AGPL versão três.

Terceiro: ele funciona offline. Só as opções de DNS, ping e winget usam a internet, e só quando você escolhe.

Quarto: não tem login, não tem conta e não tem telemetria.

Tudo que ele faz está escrito em um único arquivo chamado ZynxOptimizer ponto ps1. Você abre no Bloco de Notas e lê. Não precisa confiar em mim.

[SLIDE 5]

Eu não quero só prometer transparência. Eu quero mostrar.

O repositório é público: github.com barra ZynxOptimizer barra zynx-optimizer.

Lá tem a licença AGPL inteira, sem corte.

Tem um arquivo chamado NOTICE, com a data, a autoria e o que foi modificado.

Tem o histórico de commits. Inclusive o commit em que eu corrigi um erro meu: o logo ASCII soletrava YUNX por engano, e eu registrei a correção na versão um ponto um ponto um em vez de esconder.

Se eu erro, o histórico mostra. Isso é código aberto de verdade.

[SLIDE 6]

Dentro do programa tem quinze entradas, organizadas em três blocos.

No bloco principal tem diagnóstico com alertas de XMP e EXPO e da taxa do monitor, otimização rápida, pacotes seguro, completo e competitivo, vinte e oito ajustes um a um com ganho e risco descritos, e perfis por jogo lendo a Steam.

No bloco de sistema tem rede com DNS reversível, teste de latência e jitter, memória RAM, serviços do Windows, inicialização, limpeza, remoção de apps, drivers e manutenção com SFC e DISM.

No bloco de informações tem os maiores ganhos, como medir FPS, o modo Simular, o Desfazer, a licença e a saída.

Nada é executado enquanto você não escolhe. O menu só mostra.

[SLIDE 7]

Duas ferramentas que eu considero obrigatórias em qualquer otimizador: Simular e Desfazer.

Com a tecla S, o modo Simular mostra o que mudaria sem alterar absolutamente nada.

Antes de mexer em registro, serviço ou tarefa agendada, o script guarda o valor original. Com a tecla D, o Desfazer restaura registro, serviços, tarefas, DNS e o plano de energia.

E eu deixo avisado: limpeza e apps removidos não voltam sozinhos. Isso está escrito no README, em letra legível.

[SLIDE 8]

Vamos comparar o que está documentado de cada lado.

Preço: trinta e seis reais e noventa centavos de um lado, zero do outro.

Código: fechado de um lado, AGPL aberto do outro.

Assinatura digital: ausente no binário analisado. Do meu lado é um script que você lê, e o Windows avisa que não é assinado — justamente por isso o código é aberto.

Login: Google e Discord para ativar localmente de um lado, nenhum login do outro.

E ganhos de FPS: marcados como simulação de um lado. Do outro, a frase que eu mais repito: não prometemos FPS.

É uma comparação de fatos documentados, não uma acusação.

[SLIDE 9]

Importante também falar do que a gente não faz.

Não desligo antivírus. Não mexo em mitigação de segurança da CPU. Não limpo registro. Não mexo naquela história de Nagle nem no mito dos vinte por cento de banda. Não desativo serviço essencial sem aviso.

E não prometo FPS nenhum. O ganho depende do seu PC. Meça antes e depois.

Se qualquer programa promete milagre em um clique, desconfie. Inclusive do meu.

[SLIDE 10]

O canal e o servidor também ganharam identidade própria.

Tem avatar, banner do YouTube, ícone do Discord e banner do servidor, todos com a mesma paleta lilás e ciano.

Foram gerados localmente, sem imagem de terceiro e sem fonte redistribuída.

Os PNG e o gerador estão na pasta assets do repositório. Se quiser usar, pode usar.

[SLIDE 11]

Pra testar são três passos.

Primeiro, abre o link do repositório e baixa o pacote.

Segundo, extrai a pasta e roda o arquivo Iniciar ponto bat. Vai aparecer o pedido de administrador, porque alguns ajustes precisam disso.

Terceiro, comece pela opção um, que só mostra informações, e ligue o modo Simular antes de qualquer coisa.

O SmartScreen pode avisar que o script não é assinado. É exatamente por isso que o código está aberto: confira antes de rodar.

[SLIDE 12]

Antes de fechar, deixa eu explicar como essa análise foi feita.

O hash SHA-256 do download confere com o arquivo examinado.

As capturas são dos sites e do binário, com data da análise.

Eu li metadados e strings sem executar o executável de terceiro.

Nenhum número foi inventado. A fonte primária é o próprio site e o próprio binário.

E deixa claro: o Zynx é um projeto independente, sem afiliação nem parceria com a marca analisada.

É análise de produto e opinião, não acusação de crime.

[SLIDE 13]

Também vou falar o que não digo.

Não falo que é vírus, não falo que é golpe, não falo que é ladrão, e não cito nome de pessoa física. Uso o produto, o binário, o site.

Escondo e-mail, usuário, ID de Discord e AnyDesk que aparecem no material. Não precisa mostrar nada disso.

Não executo o executável dele no vídeo, porque ele pede administrador e não tem assinatura. Mostro só print e metadados, como a análise fez.

Se mostrar uma captura, eu falo captura do site X em dezoito de dezembro de dois mil e vinte e seis. E não uso logo nem arte dele como se fossem meus.

Não prometo FPS, nem número que eu não medi.

Crítica ao produto, nunca à pessoa.

[SLIDE 14]

Se alguém discordar, a resposta é evidência.

Hash, captura com data, resposta da API, o texto dos sites.

Se eu errei algum fato, eu corrijo e mostro a fonte. Não apago o vídeo e não ataco ninguém.

Isso é boa prática de conteúdo. Não sou advogado e não estou dando consultoria jurídica.

[SLIDE 15]

Pra fechar.

Eu não estou dizendo que o outro produto é vírus. A análise não provou isso.

Eu estou dizendo que, com as mesmas operações nativas do Windows, dá para fazer de graça, com código aberto e sem pedir login.

Se você testar, me conta qual ajuste mudou alguma coisa no seu PC.

Deixa um star no repositório e compartilha o vídeo com quem paga por otimizador.

Na próxima parte eu vou medir FPS antes e depois, com captura de quadros e PresentMon, sem número simulado.

Valeu. Até a próxima.

---

**Duração aproximada:** 10 a 12 minutos em ritmo tranquilo.
**Dica:** se alguma frase ficar comprida, respire no ponto final e mantenha o tom calmo — é análise, não briga.
