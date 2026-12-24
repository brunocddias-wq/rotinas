# Rotinas

Painel local para Windows e Microsoft 365 com classificação via Ollama e rascunhos de resposta no Outlook.

**Versão piloto 0.9.3** · Windows x64 · Microsoft 365 · Envio manual

[Baixar o instalador completo em ZIP](https://github.com/brunocddias-wq/rotinas/releases/download/v0.9.3/Rotinas-v0.9.3.zip) · [Instruções](https://github.com/brunocddias-wq/rotinas/releases/download/v0.9.3/Rotinas-v0.9.3.txt) · [Conferir SHA-256](SHA256SUMS.txt)

Use o ZIP da release para instalar. A primeira configuração exige que você conecte suas contas e importe dois fluxos no Power Automate. Confira os destinatários de cada rascunho antes de enviar. A validação em computadores novos e no Outlook de outras contas ainda está pendente.

## Instalação rápida
1. Extraia o ZIP completo. Abra Instalar.bat, pressione R e digite seu nome quando solicitado. O modo P permite personalizar os horários e prioridades.
2. Se necessário, entre no OneDrive corporativo. Se houver mais de uma conta, escolha a que usará nos fluxos.
3. No Power Automate, entre com a mesma conta. Em Meus fluxos, use Importar pacote (herdado) para Coleta.zip e depois Rascunhos.zip da pasta aberta pelo instalador. Para cada um, selecione Criar como novo na primeira instalação, associe as conexões solicitadas, importe, ative e execute uma vez. Não use os modelos ao lado do BAT.
O instalador verifica a sincronização automaticamente e abre o painel quando tudo estiver pronto. Se precisar interromper, pressione Ctrl+C e execute o BAT novamente. A instalação rápida usa duas horas de intervalo em dias úteis, das 8h às 18h, sem prioridades iniciais. Ajuste-as no atalho Rotinas - Prioridades.


Painel de acompanhamento de demandas para Windows e Microsoft 365. Reúne prévias de mensagens, organiza solicitações para revisão e prepara cobranças no Outlook. A decisão de cobrar e o envio são humanos.

**Versão 0.9.3 — piloto.** A instalação em um perfil novo e a importação dos dois pacotes personalizados precisam ser homologadas antes da distribuição ampla.

## Arquitetura

1. Power Automate usa os conectores oficiais do Outlook, Teams e OneDrive for Business, com a conta do usuário. Os scripts não chamam o Microsoft Graph diretamente.
2. O OneDrive sincroniza os lotes. O leitor local mantém lastScanAt por lote válido, sobreposição de 30 minutos e deduplicação pelos identificadores. Um lote vazio não avança o marcador.
3. Ollama com qwen3:4b em 127.0.0.1 seleciona evidências. Regras locais limitam inferências sobre responsáveis, datas e conclusões. A fila de revisão é separada das tarefas.
4. O painel em localhost:8771 grava a base local. Atualizar executa ou acompanha um ciclo local. Um bloqueio exclusivo evita concorrência.
5. Pedidos de cobrança explícitos passam pelo OneDrive. O fluxo verifica respostas, envios e rascunhos existentes. O conector prepara ReplyAll. Não existe ação de envio nos fluxos.

## Instalação

Use a release versionada do repositório autorizado, confira os hashes e extraia o ZIP. Siga [LEIA-ME.txt](LEIA-ME.txt) e execute Instalar.bat. O assistente gera os dois ZIP de fluxo personalizados no perfil instalado. Importe-os no Power Automate com as suas conexões. A confirmação depende de uma coleta válida e do recibo do fluxo de rascunhos. O sucesso inicial não comprova que a agenda permanecerá ativa.

Requisitos de plataforma incluem Windows x64 com Windows PowerShell 5.1, .NET Framework com compilador C#, Agendador de Tarefas, navegador e serviços do Microsoft 365 liberados. A instalação evita Arquivos de Programas usando pacotes portáteis no perfil local. Em máquinas restritas, regras de execução, assinatura, AppLocker, licenciamento ou restrições dos conectores podem impedir a instalação. O instalador não desativa nem contorna bloqueios.

## Dados e limites

O código usa inferência pelo endpoint local do Ollama. Não inclui telemetria de mensagens nem API externa de IA. As conexões Microsoft e a sincronização OneDrive são parte da arquitetura. A organização pode aplicar retenção e auditoria nesses serviços. A instalação acessa os fornecedores de software para download. O projeto não controla telemetria do sistema operacional ou de programas de terceiros. Não publique arquivos produzidos em execução. Proteja a sessão do Windows e os backups. Sugestões são opcionais e exigem revisão e envio manual.

A coleta é uma janela limitada, detalhada no guia. Não há garantia de cobertura integral. Ausência de resposta fora da janela não é prova de pendência. Uma prévia truncada pode não mostrar prazo, contexto ou conclusão. A revisão humana é indispensável. A frequência menor reduz a quantidade de ciclos, mas pode aumentar o volume acumulado. A memória máxima depende do modelo e do equipamento.

## Distribuição

O diretório fonte contém apenas modelos e scripts. Nunca empacote a instalação do usuário. Ajuste config.json antes da release. O campo repositorio recebe a URL HTTPS do repositório GitHub, sem barra final. Vazio desativa o espelho. Só hospede cópias idênticas e redistribuíveis dos ZIP oficiais em releases/download/dependencias-v1/ com os nomes de Preparar.ps1 e os mesmos SHA-256. O instalador verifica a integridade antes da extração. O modelo continua vindo do registro oficial do Ollama. Não use o espelho para contornar políticas corporativas.

Versões de referência
- [PowerShell 7.6.3](https://github.com/PowerShell/PowerShell/releases/tag/v7.6.3)
- [Ollama para Windows](https://docs.ollama.com/windows)
- [Importação de pacotes do Power Automate](https://learn.microsoft.com/power-automate/export-import-flow-non-solution)

## Próximas versões

- Validar em perfil limpo e ambiente corporativo adicional.
- Assinar scripts e binários das releases.
- Incluir pastas personalizadas, mais cobertura e paginação dos conectores.
- Avaliar precisão com amostra rotulada e tratamento de contexto por conversa.
- Implementar política configurável de retenção dos lotes e backups.

Perfil e abertura do painel
Na instalação, digite o nome que quer ver na saudação. Para corrigir, abra Configurações, edite o nome e clique em Salvar nome. O nome fica no arquivo nome.txt do perfil local, fora do OneDrive. A saudação muda às 12h e às 18h pelo relógio do computador.
O servidor inicia ao entrar no Windows. Cada varredura local tenta reabri-lo se necessário. Se o navegador recusar a conexão, abra Rotinas - Dashboard na área de trabalho. Um favorito do navegador sozinho não inicia o servidor. Se a porta 8771 estiver ocupada, feche a outra cópia do painel e tente novamente. Se o problema continuar, reinicie o Windows e confira erro-servidor.txt na pasta instalada. Para suspender também a abertura no login, remova o atalho Rotinas - Iniciar painel da pasta Inicializar e execute Parar servidor.bat após pausar as tarefas.

## Escrita das cobranças

O atalho Rotinas - Estilo de escrita abre %LOCALAPPDATA%\PainelRotinas\estilo.json no Bloco de Notas. Feche a varredura antes de editar. Preserve as aspas e a estrutura JSON. Em fixar, escreva a saudação, abertura e pedido que prefere. Use {horario} para a hora de preparação, um hífen para omitir saudação ou abertura e uma string vazia para voltar ao automático. Em espaco, use 1 para uma quebra de linha, 2 para duas ou 0 para automático. A despedida será sempre Att., sem assinatura. Confira a saudação antes de enviar.

Para pausar, troque "aprender": true por "aprender": false. Para apagar o aprendizado, remova apenas estilo.json com a varredura parada. O próximo ciclo cria um perfil vazio e passa a considerar envios novos. O arquivo local estilo-controle.json guarda identificadores resumidos, datas e variantes pendentes para comparação. Não copie esses arquivos para a pasta sincronizada. Em caso de JSON inválido, restaure a sintaxe ou remova o perfil para reiniciar.

O perfil usa até 60 lotes recentes da mesma instalação, com até 80 amostras de estilo. As regras identificam saudações, introduções, pedidos, formalidade e espaçamento. Frases reconhecidas em edições recebem mais peso que o histórico inicial. A comparação precisa de recibo de criação compatível e um único envio posterior na conversa, sem resposta intermediária conhecida. A associação é aproximada. Prévias podem omitir, achatar ou truncar o texto. Frases fora do vocabulário suportado não são copiadas. A análise de estilo é local e determinística. Não treina o modelo do Ollama.

O perfil fica no PC. Só o texto preparado para a cobrança e os dados operacionais do pedido seguem pelo OneDrive corporativo até o Power Automate e o Outlook da própria conta. Excluir um rascunho ativo permite nova criação em ciclo posterior. O fluxo verifica a conversa antes de criar. Confirme texto e destinatários e envie manualmente.

Use uma edição por perfil Windows. Ao atualizar de uma versão anterior, pause a tarefa e o fluxo de rascunhos antigos antes da troca. Atualize o fluxo de rascunhos com o ZIP personalizado da pasta instalada. Execute-o e aguarde o novo comprovante. Não mantenha dois fluxos de rascunhos ativos. Retome a tarefa quando o assistente confirmar. Para o piloto, priorize uma instalação nova.


## Recursos introduzidos na 0.9.2

Em Revisão local, abra Preparar resposta em uma mensagem do Outlook. Confira o tipo sugerido, escolha o modelo e revise a prévia. Você pode copiar o texto ou confirmar o pedido de rascunho. Se houver um rascunho na conversa, confira o conteúdo no Outlook. O fluxo não substitui um rascunho existente. Para interromper, use Parar acompanhamento e atualize a fila antes de apagar a cópia no Outlook. Um pedido já sincronizado pode ser processado até expirar.

A ação de resposta a todos precisa de conferência manual, especialmente em mensagens recebidas com vários destinatários, cópias e caixas compartilhadas. Confira Para, Cc, saudação, informações e assinatura. A sugestão de modelo não confirma que o trabalho foi executado. Nenhuma mensagem é enviada pelo fluxo.

O perfil de respostas separa a saudação, a abertura, o espaçamento e frases de apoio reconhecidas por tipo de mensagem. Requer recibo e envio identificável com despedida na prévia. O perfil geral continua valendo como padrão. O texto aprovado fica na fila local e no pedido sincronizado para o Outlook. A prévia usa voz.json, gerado localmente. Para remover as preferências, apague também voz.json ao redefinir o perfil com a leitura parada.

O instalador verifica conflitos antes de baixar programas. Se o Windows tiver curl e a origem permitir, a transferência parcial pode ser retomada. A extração exige o hash previsto. Na atualização, pare o servidor anterior e pause a tarefa antes de começar. O fluxo Rascunhos da 0.9.2 ou posterior é obrigatório. A coleta permanece compatível. O instalador espera os dois comprovantes em qualquer ordem. Se o ambiente bloquear pacotes herdados, interrompa a instalação. Não altere políticas de segurança.


## Versão e atualizações

Na barra lateral do painel, clique em **Versão 0.9.3 · Verificar** e depois em **Verificar atualização**. O painel consulta os números de versão publicados no GitHub e mostra o horário da última consulta bem-sucedida. A conexão externa ocorre apenas ao verificar. O GitHub recebe os dados normais da conexão, como o IP. O painel não transmite mensagens, perfil, arquivos ou credenciais.

Para instalar uma atualização, abra a release correspondente à sua edição. Leia as notas, confira o hash e extraia o ZIP em uma pasta nova. Feche o painel e execute Parar servidor.bat da instalação anterior antes de executar Instalar.bat. O instalador preserva a base local. 

Na passagem de 0.9.2 para 0.9.3 os fluxos permanecem iguais. Não os importe novamente se já estiverem configurados e validados. Ao migrar de 0.9.1 ou anterior, siga as orientações de atualização de Rascunhos.
