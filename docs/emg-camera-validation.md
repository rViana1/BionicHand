# Testar EMG e câmara

1. Fechar a bridge e o Monitor Série para libertar a porta USB.
2. Carregar `firmware/hand_controller/hand_controller.ino` para o Arduino Uno.
3. Executar a bridge atualizada no Mac, iniciar a ponte e ligar o Arduino a 9600 baud.
4. Em Sinal EMG, verificar que os valores ADC (0–1023) variam com a contração.
5. Executar a app iPhone atualizada pelo Xcode e ligar ao endereço do Mac.
6. Em Monitor, confirmar a mesma leitura. Os volts apresentados assumem uma referência ADC nominal de 5 V; não representam a tensão original do músculo.
7. Recolher repouso durante três segundos e, depois, contração confortável durante três segundos.
8. Ativar Controlar mão por EMG apenas numa das aplicações. Contração acima de 60% do intervalo calibrado envia fechar; abaixo de 30% envia abrir. Desativar o interruptor antes de usar os botões manuais.
9. Abrir a câmara no Monitor do iPhone e permitir acesso. Selecionar a câmara no menu.

A calibração é mantida apenas durante a sessão do ecrã. Amostras insuficientes, diferença inferior a 20 ADC ou saturação impedem a calibração. A falta de amostras durante dois segundos desativa o controlo EMG. A0 sem sensor também pode produzir números: a presença do sensor não é detetável apenas com esta ligação analógica.

## Controlar por câmara no iPhone e no Mac

Reexecutar ambas as aplicações pelo Xcode, pois esta atualização inclui código nativo. O firmware da integração EMG continua compatível e não precisa de ser alterado para as posições da câmara.

No Mac: ligar o Arduino em Visão geral e abrir Câmara. No iPhone: ligar à bridge e abrir Monitor → Abrir câmara. Permitir acesso à câmara, selecionar a origem no menu e mostrar uma mão completa. Ativar Enviar movimentos à mão numa única origem, com o controlo EMG desativado.

O ecrã apresenta os cinco ângulos. Dobrar individualmente cada dedo deve comandar o servo correspondente. Ao perder a deteção, envia abertura uma vez; ao interromper a captura, desativa o controlo. Para terminar, desligar o interruptor e sair do ecrã.

A lógica do ZIP foi portada: fator de suavização 0,35, mudança mínima de 3°, polegar limitado a 85° e restantes dedos a 180°. O detetor é Apple Vision, com articulações 2D; o original usa MediaPipe com coordenadas 3D. A perspetiva e a confiança da deteção podem produzir diferenças: manter a mão enquadrada e evitar dedos sobrepostos. O vídeo é local à aplicação, sem gravação nem transmissão entre dispositivos.

Os comandos confirmados pela bridge indicam envio pela porta série; não confirmam a posição física dos dedos. O firmware conserva o teste de movimento original no arranque.
