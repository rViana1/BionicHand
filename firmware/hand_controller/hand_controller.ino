#include <Adafruit_PWMServoDriver.h>

Adafruit_PWMServoDriver servo = Adafruit_PWMServoDriver();

#define LARG_MIN_PULSO 650
#define LARG_MAX_PULSO 2350
#define FREQUENCIA 50

int analog_angulo(int angulo) {
  angulo = constrain(angulo, 0, 180);
  int larg_pulso = map(angulo, 0, 180, LARG_MIN_PULSO, LARG_MAX_PULSO);
  return int(float(larg_pulso) / 1000000 * FREQUENCIA * 4095);
}

void definirServos(int polegar, int indicador, int medio, int anelar, int mindinho) {
  // Respeita o mapeamento do sketch original.
  servo.setPWM(1, 0, analog_angulo(constrain(polegar, 0, 85)));
  servo.setPWM(4, 0, analog_angulo(constrain(indicador, 0, 180)));
  servo.setPWM(2, 0, analog_angulo(constrain(medio, 0, 180)));
  servo.setPWM(0, 0, analog_angulo(constrain(anelar, 0, 180)));
  servo.setPWM(3, 0, analog_angulo(constrain(mindinho, 0, 180)));

  // Canal 5: mantém a mão aberta, como no sketch original.
  servo.setPWM(5, 0, analog_angulo(0));
}

char comando[32];
byte indice = 0;

void processarComando() {
  int polegar, indicador, medio, anelar, mindinho;

  // Formato recebido do computador: polegar,indicador,medio,anelar,mindinho\n
  if (sscanf(comando, "%d,%d,%d,%d,%d", &polegar, &indicador, &medio, &anelar, &mindinho) == 5) {
    definirServos(polegar, indicador, medio, anelar, mindinho);
  }
}

void setup() {
  Serial.begin(9600);
  servo.begin();
  servo.setPWMFreq(FREQUENCIA);
  definirServos(0, 180, 180, 180, 180);
  delay(1000);
  definirServos(85, 180, 180, 180, 180);
  delay(1000);
  definirServos(0, 0, 0, 0, 0);
  Serial.println("Pronto para controlo por webcam");
}

void loop() {
  static unsigned long ultimaLeituraEmg = 0;
  if (millis() - ultimaLeituraEmg >= 50) {
    ultimaLeituraEmg = millis();
    Serial.print("EMG:");
    Serial.println(analogRead(A0));
  }

  while (Serial.available()) {
    char c = Serial.read();

    if (c == '\n' || c == '\r') {
      if (indice > 0) {
        comando[indice] = '\0';
        processarComando();
        indice = 0;
      }
    } else if (indice < sizeof(comando) - 1) {
      comando[indice++] = c;
    } else {
      indice = 0; // descarta um comando demasiado longo
    }
  }
}
