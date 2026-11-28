# Testar EMG e câmara

1. Fechar a bridge e o Monitor Série para libertar a porta USB.
2. Carregar `firmware/hand_controller/hand_controller.ino` para o Arduino Uno.
3. Executar a bridge atualizada no Mac, iniciar a ponte e ligar o Arduino a 9600 baud.
4. Em Sinal EMG, verificar que os valores ADC (0–1023) variam com a contração.
5. Executar a app iPhone atualizada pelo Xcode e ligar ao endereço do Mac.
6. Em Monitor, confirmar a mesma leitura. Os volts apresentados assumem uma referência ADC nominal de 5 V; não representam a tensão original do músculo.
7. Recolher repouso durante três segundos e, depois, contração confortável durante três segundos.
8. Ativar Controlar mão por EMG apenas numa das aplicações. Contração acima de 60% do intervalo calibrado envia fechar; abaixo de 30% envia abrir. Desativar o interruptor antes de usar os botões manuais.
9. Abrir a câmara no Monitor do iPhone e permitir acesso. Usar o botão superior para alternar câmaras.

A calibração é mantida apenas durante a sessão do ecrã. Amostras insuficientes, diferença inferior a 20 ADC ou saturação impedem a calibração. A falta de amostras durante dois segundos desativa o controlo EMG. A0 sem sensor também pode produzir números: a presença do sensor não é detetável apenas com esta ligação analógica.

A câmara tem pré-visualização local no iPhone, sem gravação. Reconhecimento de gestos e transmissão de vídeo ao Mac ainda não estão implementados.

Os comandos confirmados pela bridge indicam envio pela porta série; não confirmam a posição física dos dedos. O firmware conserva o teste de movimento original no arranque.
