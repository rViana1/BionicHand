# Firmware Arduino

Este diretório contém uma cópia sem alterações do firmware que controlava a mão por webcam.

## Hardware confirmado

- Arduino Uno
- Controlador PWM Adafruit PCA9685
- Porta de desenvolvimento observada: `/dev/cu.usbmodem214301`
- Comunicação série: `9600` baud

## Protocolo atual

O Arduino recebe uma linha terminada por mudança de linha com cinco ângulos inteiros, nesta ordem:

```text
polegar,indicador,medio,anelar,mindinho\n
```

Exemplo:

```text
0,90,90,90,90
```

O firmware limita o polegar a `0–85` graus e os restantes dedos a `0–180` graus. Não devolve ainda uma confirmação ao computador; essa será a próxima alteração, depois de validar a ligação série com a mão desligada.

## Mapeamento PCA9685

| Dedo | Canal PWM |
| --- | --- |
| Polegar | 1 |
| Indicador | 4 |
| Médio | 2 |
| Anelar | 0 |
| Mindinho | 3 |

O canal 5 é mantido na posição 0 pelo firmware atual.
