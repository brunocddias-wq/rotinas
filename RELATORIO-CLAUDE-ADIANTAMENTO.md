# Relatório de adiantamento — triagem (branch claude/adianto-triagem)

Data: 26/12/2026 (madrugada)
Ambiente: PC pessoal, edição externa pública do Rotinas, dados fictícios.
Ferramenta: Claude Code via Kilva (proxy de terceiro), com revisão e fechamento manual.
Nenhum dado pessoal, de colaborador ou da LG foi usado nesta branch.

## O que foi feito

### Correção 1 — Encerramento vinculado à entrega específica (Classificar.ps1)

Antes: a regra determinística classificava como `concluido` sempre que o texto
continha padrão de conclusão (`concluído`, `resolvido`, `finalizado` etc.),
sem verificar se a conclusão se referia àquela entrega. Um "resolvido"
genérico podia fechar demanda diferente na mesma conversa.

Depois (diff cirúrgico, +12/-1 e +4/-1):
- Nova função `PalavrasChaveAssunto`: extrai palavras-chave (4+ letras) do
  assunto da mensagem, removendo prefixos RE/ENC/FW/FWD.
- Nova função `ConclusaoVinculada`: verifica se a frase de conclusão contém
  alguma palavra-chave do assunto.
- A regra de conclusão só marca `concluido` quando a frase de evidência está
  vinculada ao assunto/entrega da própria mensagem. Conclusão genérica sem
  vínculo não fecha a demanda (mantém o tipo anterior, ex.: `revisar`).

Limitações conhecidas desta correção:
- Comparação de palavra-chave não normaliza acentos: assunto "relatório" e
  frase "relatorio concluido" (sem acento) não casam. Normalizar acentos dos
  dois lados é melhoria recomendada.
- Assunto genérico sem palavra-chave útil retorna vínculo verdadeiro
  (decisão permissiva consciente): nesse caminho, um "resolvido" genérico
  ainda pode fechar a demanda. Registrar e avaliar na calibração.
- Quando a conclusão não está vinculada, o código não força `revisar`
  explicitamente; mantém o tipo vindo da classificação anterior.

### Teste determinístico (TesteCorrecao1.ps1)

Mock de `Invoke-RestMethod` retornando tipo neutro fixo
(`{"tipo":"revisar","indice":0}` com `done_reason='stop'`), para quem decidir
ser a regra determinística do Classificar.ps1, sem espelhar a lógica nova.

Resultado executado no Windows PowerShell 5.1:
- Cenário A: corpo "O problema do acesso foi resolvido ontem.", título
  "Entrega do relatorio mensal" -> tipo=revisar (não fechou). PASSOU.
- Cenário B: corpo "O relatorio mensal foi finalizado e entregue.", título
  "Entrega do relatorio mensal" -> tipo=concluido (fechou). PASSOU.

Observação: o teste usa frases sem acento de propósito. Arquivo .ps1 com
acentos salvo/lido sem BOM no PowerShell 5.1 gera mojibake e quebra o
casamento dos padrões. Cuidar da codificação dos scripts do projeto.

## Achado importante — incompatibilidade com PowerShell 5.1

O Classificar.ps1 chama o Ollama local assim:

    Invoke-RestMethod http://127.0.0.1:11434/api/generate -NoProxy ...

`-NoProxy` não existe no Windows PowerShell 5.1 (é parâmetro do PowerShell 7).
Se o ambiente corporativo roda 5.1 sem pwsh, essa chamada quebra e a
classificação com Qwen3 não funciona nesse caminho. O mesmo vale para
`ConvertFrom-Json -Depth` e `ConvertTo-Json -Depth` em alguns contextos:
conferir cada uso contra a versão real do ambiente.

Decisão pendente para o Codex no notebook corporativo: confirmar a versão de
PowerShell do ambiente real e corrigir a chamada (remover -NoProxy no 5.1 ou
garantir pwsh), com teste no ambiente real. Não corrigido nesta branch para
não decidir sem validar o ambiente.

## Limitações desta sessão

- O Ollama/Qwen3 não está instalado neste PC pessoal (só no notebook
  corporativo). Todos os testes aqui são determinísticos/mockados e NÃO
  provam a qualidade da classificação com o modelo real.
- A ferramenta de gabarito já foi feita fora desta branch (HTML offline) e
  não foi recriada aqui.
- O serviço do Kilva caiu repetidamente por sobrecarga; parte do fechamento
  (teste e este relatório) foi feita manualmente com revisão.

## O que falta (para o Codex retomar)

1. Correção 2: identificador por demanda, não só por conversa (um mesmo
   e-mail pode gerar duas tarefas legítimas).
   - O `demandaId` passa a ser `HashId(conv + '|' + NormalizaTexto(resumo))`
     em varredura.ps1:85, calculado após Classify.
   - Duas obrigações distintas na mesma conversa geram demandaId diferentes
     (nenhuma descartada); a mesma obrigação repetida gera o mesmo demandaId
     ainda que mude acento/caixa/espaços (idempotência).
   - O `id` (por mensagem) continua intacto para compatibilidade com
     processedEvidence, revisaoLocal, Rascunhos.ps1, Estilo.ps1 e validador.
   - Arquivo alterado: varredura.ps1 (função NormalizaTexto + cálculo de demandaId
     na linha 85). Limpada: Classificar.ps1 sem alterações (indiceEvidencia removido).

2. Correção 3: contexto sem corte que elimine o pedido original ou a
   resposta que o encerrou.
3. Correção 4: identidade do usuário vinda da configuração, nunca nome fixo
   no código (ex.: responsavel 'A confirmar' fixo).
4. Correção 5: três resultados distintos e claros — Na sua vez, Aguardando
   terceiros, Revisar; nada ambíguo vira tarefa automaticamente.
5. Idempotência: rodar a triagem duas vezes sobre o mesmo material não
   duplica tarefa nem recria o que já foi decidido, incluindo decisão
   "Não é demanda" persistente/restaurável.
6. Gabarito assistido das 41 conversas usando a Central original como
   parâmetro, pré-preenchendo a ferramenta de gabarito existente; Bruno
   confere só as duvidosas.
7. Medição com Qwen3 real no notebook corporativo: precisão, recall, erros
   de inclusão/omissão, encerramento incorreto, duplicatas e Revisar, sem
   usar o próprio Qwen como juiz único.
8. Confirmar versão de PowerShell do ambiente corporativo e corrigir
   -NoProxy/-Depth conforme o caso, com teste real.
9. Aplicação/publicação somente após qualidade comprovada, backup e
   aprovação do Bruno. Nada foi publicado a partir desta branch.
