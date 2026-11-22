# Deteção da ligação do iPhone à ponte

## Intenção

Mostrar no painel macOS se a aplicação de controlo no iPhone está efetivamente
ligada, e não apenas se o servidor está em execução. O estado deve funcionar
através de Wi-Fi local ou de USB tethering, porque ambos fornecem uma ligação
de rede IP ao Mac.

## Objetivos

- A app móvel identifica-se ao abrir a ligação WebSocket.
- A ponte apresenta o iPhone como ligado, com o endereço de rede e a última
  atividade.
- Um sinal periódico mantém o estado ativo.
- Ao fechar a ligação ou deixar de existir atividade durante o tempo definido,
  o painel volta a indicar que o iPhone não está ligado.
- O painel regista os eventos de ligação e desligação.

## Não objetivos

- Não será feita comunicação USB direta entre iPhone e Mac.
- A primeira versão não tenta inferir automaticamente se a rede usada é Wi-Fi
  ou USB tethering; ambos são tratados como ligações de rede válidas.
- Não são enviados comandos aos servos nesta alteração.

## Abordagens consideradas

1. Aceitar qualquer WebSocket como um iPhone. Mais simples, mas permitiria que
   qualquer cliente alterasse o estado do painel.
2. **Escolhida:** exigir uma mensagem `hello` da app móvel e aceitar sinais
   `ping` posteriores. Distingue a app de controlo de ligações desconhecidas e
   dá à ponte dados para apresentar no painel.

## Contrato de mensagens

Depois de abrir o WebSocket, a app móvel envia:

```json
{"type":"hello","deviceName":"iPhone"}
```

A ponte responde:

```json
{"type":"hello_ack","transport":"network"}
```

Em seguida, a app envia `{"type":"ping"}` periodicamente. A ponte responde
com `{"type":"pong"}`. A ligação é considerada inativa após 3 segundos sem
mensagens ou imediatamente quando o socket é fechado.

## Alterações previstas

- `BridgeServer` expõe eventos de cliente identificado, atividade e desligação.
- O painel macOS consome esses eventos e atualiza o percurso, os eventos e a
  métrica de atividade.
- A app Flutter para iPhone passa a enviar `hello` e sinais periódicos, usando
  o endereço do Mac já configurado para a prova de ligação.

## Decisões assumidas

- O dispositivo apresentado inicialmente chama-se `iPhone`; mais tarde poderá
  ser substituído pelo nome configurado pelo utilizador.
- O tempo limite de 3 segundos privilegia feedback rápido durante a
  demonstração; o sinal periódico será enviado a cada segundo.
