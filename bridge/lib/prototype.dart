import 'package:flutter/material.dart';

const prototypeScreens = [
  'Ligação confirmada',
  'Sem ligação',
  'Início',
  'Calibração EMG',
  'Controlo em direto',
  'Preparar e enviar',
  'Câmara',
  'Diagnóstico',
  'Demonstração',
  'Perfis',
  'Bridge desktop',
];
void main() => runApp(const PrototypeApp());

class PrototypeApp extends StatelessWidget {
  const PrototypeApp({
    super.key,
    this.screen = 0,
    this.dark = const bool.fromEnvironment('PROTOTYPE_DARK'),
  });
  final int screen;
  final bool dark;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Arial',
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF087F8C),
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: dark
          ? const Color(0xFF101B20)
          : const Color(0xFFF3F7F7),
    ),
    home: PrototypeShell(initial: screen),
  );
}

class PrototypeShell extends StatefulWidget {
  const PrototypeShell({super.key, required this.initial});
  final int initial;
  @override
  State<PrototypeShell> createState() => _PrototypeShellState();
}

class _PrototypeShellState extends State<PrototypeShell> {
  late int selected = widget.initial;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('B/H  Laboratório'),
      actions: [
        PopupMenuButton<int>(
          tooltip: 'Todos os ecrãs',
          onSelected: (v) => setState(() => selected = v),
          itemBuilder: (_) => List.generate(
            prototypeScreens.length,
            (i) => PopupMenuItem(value: i, child: Text(prototypeScreens[i])),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: PrototypeScreen(index: selected),
      ),
    ),
    bottomNavigationBar: selected == 10
        ? null
        : NavigationBar(
            height: 64,
            selectedIndex: selected < 3
                ? 0
                : selected == 4 || selected == 5
                ? 1
                : selected == 3 || selected == 6
                ? 2
                : 3,
            onDestinationSelected: (i) =>
                setState(() => selected = [2, 4, 3, 7][i]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                label: 'Início',
              ),
              NavigationDestination(icon: Icon(Icons.tune), label: 'Controlo'),
              NavigationDestination(
                icon: Icon(Icons.monitor_heart_outlined),
                label: 'Monitor',
              ),
              NavigationDestination(icon: Icon(Icons.grid_view), label: 'Mais'),
            ],
          ),
  );
}

class PrototypeScreen extends StatelessWidget {
  const PrototypeScreen({super.key, required this.index});
  final int index;
  Widget card(BuildContext c, List<Widget> items) => Card(
    elevation: 0,
    color: Theme.of(c).brightness == Brightness.dark
        ? const Color(0xFF1B3038)
        : Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    ),
  );
  Widget line(String a, String b) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(a)),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
  Widget button(String text, {bool secondary = false}) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: secondary
        ? OutlinedButton(onPressed: () {}, child: Text(text))
        : FilledButton(onPressed: () {}, child: Text(text)),
  );
  Widget label(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
    ),
  );
  Widget status(BuildContext c, String text, IconData icon) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(c).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(icon, size: 19),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
  Widget hand(BuildContext c) => Column(
    children: [
      Icon(
        Icons.back_hand_outlined,
        size: 86,
        color: Theme.of(c).colorScheme.primary,
      ),
      const SizedBox(height: 8),
      const Text(
        'Mão aberta',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      const Text('Posição ilustrativa do protótipo'),
    ],
  );
  List<Widget> servos() => List.generate(
    5,
    (i) => Column(
      children: [
        line(
          ['Polegar', 'Indicador', 'Médio', 'Anelar', 'Mindinho'][i],
          ['45°', '90°', '110°', '75°', '30°'][i],
        ),
        Slider(
          value: [45.0, 90.0, 110.0, 75.0, 30.0][i],
          max: i == 0 ? 85 : 180,
          onChanged: (_) {},
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = context;
    final primary = Theme.of(c).colorScheme.primary;
    final content = <Widget>[];
    if (index == 0 || index == 2) {
      content.addAll([
        status(
          c,
          'Ligação confirmada · dados de exemplo',
          Icons.check_circle_outline,
        ),
        card(c, [hand(c)]),
        card(c, [
          line('Bridge desktop', 'Ligada'),
          line('Arduino Uno · USB', 'Porta aberta'),
          line('Atualização ilustrativa', '1 s'),
        ]),
        if (index == 2)
          card(c, [
            label('Sinal muscular'),
            line('Intensidade', '42%'),
            LinearProgressIndicator(value: .42),
            button('Calibrar sensor'),
          ]),
        button('Abrir controlo em direto'),
        const SizedBox(height: 8),
        const Text(
          'Confirme que a zona de movimento está livre.',
          textAlign: TextAlign.center,
        ),
      ]);
    }
    if (index == 1) {
      content.addAll([
        status(c, 'Sem ligação · movimento indisponível', Icons.link_off),
        card(c, [
          label('Vamos ligar a mão'),
          const Text(
            '1. Abra a bridge no Mac.\n2. Ligue o Arduino por USB.\n3. Ligue o iPhone à rede local do Mac.',
          ),
          const SizedBox(height: 16),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Endereço do Mac',
              hintText: '192.168.1.20',
            ),
          ),
          button('Verificar ligação'),
        ]),
        card(c, [
          line('Controlo em direto', 'Bloqueado'),
          line('Envio de posições', 'Bloqueado'),
        ]),
        button('Explorar demonstração virtual', secondary: true),
      ]);
    }
    if (index == 3) {
      content.addAll([
        status(c, 'Etapa 2 de 3 · contração muscular', Icons.monitor_heart),
        card(c, [
          line('1. Repouso', 'Recolhido'),
          line('2. Contração', 'Em curso'),
          line('3. Validação', 'A aguardar'),
        ]),
        card(c, [
          label('Contraia o músculo'),
          const Text(
            'Faça uma contração confortável durante três segundos. Mantenha os elétrodos fixos.',
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              '03 s',
              style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: .6),
          line('Repouso médio', '82 ADC'),
          line('Sinal atual', '420 ADC'),
        ]),
        button('Recolher amostra'),
        button('Cancelar calibração', secondary: true),
      ]);
    }
    if (index == 4 || index == 5) {
      content.addAll([
        status(
          c,
          index == 4
              ? 'Controlo em direto · exemplo estático'
              : 'Preparação · sem envio automático',
          Icons.tune,
        ),
        card(c, [...servos()]),
        button(index == 4 ? 'Repor posição neutra' : 'Enviar posição à mão'),
        if (index == 5) button('Guardar como perfil', secondary: true),
        button('Paragem de emergência', secondary: true),
        const Text(
          'Layout estático: os controlos desta versão não enviam comandos.',
          textAlign: TextAlign.center,
        ),
      ]);
    }
    if (index == 6) {
      content.addAll([
        status(c, 'Câmara local · sem gravação', Icons.camera_alt_outlined),
        card(c, [
          Container(
            height: 235,
            decoration: BoxDecoration(
              color: const Color(0xFF173F49),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Icon(
                Icons.back_hand_outlined,
                size: 104,
                color: Color(0xFF80D6DC),
              ),
            ),
          ),
          const SizedBox(height: 12),
          line('Origem', 'Câmara traseira'),
          line('Estado ilustrativo', 'Mão detetada'),
        ]),
        card(c, [
          line('Polegar / Indicador', '45° / 90°'),
          line('Médio / Anelar / Mindinho', '110° / 75° / 30°'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: false,
            onChanged: (_) {},
            title: const Text('Enviar movimentos à mão'),
          ),
        ]),
        button('Alternar câmara', secondary: true),
      ]);
    }
    if (index == 7) {
      content.addAll([
        status(
          c,
          'Diagnóstico · cenário de exemplo',
          Icons.fact_check_outlined,
        ),
        card(c, [
          for (final r in [
            ['iPhone → Mac', 'Disponível'],
            ['Bridge desktop', 'Em execução'],
            ['Mac → Arduino', 'USB detetado'],
            ['Sensor EMG', 'Amostras recebidas'],
            ['Servos', 'Sem retorno de posição'],
            ['Câmara', 'Permissão por verificar'],
          ])
            line(r[0], r[1]),
        ]),
        card(c, [
          label('Interpretar os resultados'),
          const Text(
            'Uma porta série aberta não confirma o movimento físico dos dedos. Verifique a montagem antes da demonstração.',
          ),
        ]),
        button('Executar diagnóstico'),
        button('Exportar relatório', secondary: true),
      ]);
    }
    if (index == 8) {
      content.addAll([
        status(c, 'Simulação · não controla hardware', Icons.school_outlined),
        card(c, [
          hand(c),
          label('Abrir e fechar'),
          const Text(
            'Sequência curta para explicar a relação entre gesto, sinal e movimento.',
          ),
          button('Iniciar demonstração'),
        ]),
        card(c, [
          label('Modos disponíveis'),
          line('Virtual', 'Selecionado'),
          line('Controlo muscular', 'Requer calibração'),
          line('Imitação por câmara', 'Requer deteção'),
        ]),
        button('Terminar demonstração', secondary: true),
      ]);
    }
    if (index == 9) {
      content.addAll([
        status(c, 'Perfil ativo · exemplo', Icons.person_outline),
        card(c, [
          label('Laboratório'),
          line('Limiar de ativação', '60%'),
          line('Limiar de relaxamento', '30%'),
          line('Polegar', '0–85°'),
          line('Restantes dedos', '0–180°'),
          button('Editar perfil', secondary: true),
        ]),
        card(c, [
          label('Acessibilidade'),
          line('Aparência', 'Sistema'),
          line('Tamanho do texto', 'Definição do dispositivo'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: true,
            onChanged: (_) {},
            title: const Text('Explicações para visitantes'),
          ),
        ]),
        button('Criar perfil'),
      ]);
    }
    if (index == 10) {
      content.addAll([
        status(
          c,
          'Centro de ligação · cenário estático para avaliação',
          Icons.hub_outlined,
        ),
        card(c, [
          label('Percurso dos comandos'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final n in [
                (Icons.phone_iphone, 'iPhone'),
                (Icons.desktop_mac, 'Computador'),
                (Icons.memory, 'Arduino Uno'),
              ])
                Column(
                  children: [
                    Icon(n.$1, size: 40, color: primary),
                    Text(n.$2),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text('iPhone → rede local → Mac → USB 9600 baud → Arduino'),
          ),
        ]),
        Row(
          children: [
            for (final n in [
              ('Latência ilustrativa', '24 ms'),
              ('Comandos de exemplo', '1284'),
              ('Servos configurados', '5'),
              ('EMG ilustrativo', '420 ADC'),
            ])
              Expanded(child: card(c, [Text(n.$1), label(n.$2)])),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: card(c, [
                label('Eventos em tempo real'),
                line('11:42:08', 'Posição enviada pela bridge'),
                line('11:42:07', 'Pedido recebido do iPhone'),
                line('11:41:52', 'Calibração recolhida'),
                line('11:40:11', 'Porta Arduino aberta'),
              ]),
            ),
            Expanded(
              child: card(c, [
                label('Porta série'),
                line('Porta', 'usbmodem11401'),
                line('Velocidade', '9600 baud'),
                button('Reconectar Arduino'),
                button('Paragem de emergência', secondary: true),
              ]),
            ),
          ],
        ),
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'BIONIC / HAND CONTROL',
          style: TextStyle(
            color: primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          prototypeScreens[index],
          style: Theme.of(c).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Protótipo de interface · dados ilustrativos',
          style: TextStyle(fontSize: 11),
        ),
        const SizedBox(height: 14),
        for (final item in content) ...[item, const SizedBox(height: 8)],
      ],
    );
  }
}
