# Sistema de Controlo e Demonstração de Mão Biónica

Projeto da unidade curricular de Sistemas de Interação Avançados.

O projeto consiste numa mão biónica controlada por sinal muscular EMG, com cinco servomotores e duas aplicações desenvolvidas em Flutter: uma aplicação para iPhone e uma aplicação para macOS.

## Funcionalidades previstas

- Calibração e monitorização do sensor EMG.
- Controlo individual dos servomotores e posições predefinidas.
- Estado da mão e confirmação de comandos.
- Diagnóstico das ligações e componentes.
- Visualização da câmara para apoio à demonstração.
- Modos de demonstração, perfis e opções de acessibilidade.

## Arquitetura

```text
iPhone app → computador-ponte → Arduino → sensor EMG e servomotores
```

O computador-ponte estabelece a comunicação entre a aplicação móvel e o hardware, validando comandos e devolvendo o estado do sistema.

## Estado do projeto

Em desenvolvimento.
