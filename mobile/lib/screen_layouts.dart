import 'package:flutter/material.dart';

class ScreenHeading extends StatelessWidget {
  const ScreenHeading(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BIONIC / HAND CONTROL',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

class SurfacePanel extends StatelessWidget {
  const SurfacePanel({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 16),
    color: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1B3038)
        : Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class ManualLayout extends StatefulWidget {
  const ManualLayout({super.key});
  @override
  State<ManualLayout> createState() => _ManualLayoutState();
}

class _ManualLayoutState extends State<ManualLayout> {
  bool prepare = false;
  final values = [0.0, 0.0, 0.0, 0.0, 0.0];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Em direto')),
          ButtonSegment(value: true, label: Text('Preparar e enviar')),
        ],
        selected: {prepare},
        onSelectionChanged: (v) => setState(() => prepare = v.first),
      ),
      const SizedBox(height: 16),
      SurfacePanel(
        children: [
          Text(
            prepare ? 'Pré-visualização da pose' : 'Ajuste dos dedos',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Ajustes apenas no ecrã. O envio manual individual será ligado na próxima fase.',
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < 5; i++) ...[
            DetailRow(
              ['Polegar', 'Indicador', 'Médio', 'Anelar', 'Mindinho'][i],
              '${values[i].round()}°',
            ),
            Slider(
              value: values[i],
              max: i == 0 ? 85 : 180,
              divisions: i == 0 ? 85 : 180,
              onChanged: (v) => setState(() => values[i] = v),
            ),
          ],
        ],
      ),
      FilledButton(
        onPressed: null,
        child: Text(prepare ? 'Enviar posição à mão' : 'Repor posição neutra'),
      ),
      const SizedBox(height: 8),
      if (prepare)
        const OutlinedButton(
          onPressed: null,
          child: Text('Guardar como perfil'),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.stop_circle_outlined),
        label: const Text('Paragem de emergência'),
      ),
      const SizedBox(height: 8),
      const Text(
        'Envio individual e paragem de emergência: integração pendente.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12),
      ),
    ],
  );
}

class ProfilesLayout extends StatelessWidget {
  const ProfilesLayout({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenHeading('Perfis', 'Configurações para cada experiência.'),
      SurfacePanel(
        children: [
          Text(
            'Perfil da sessão',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Os valores de calibração são recolhidos no ecrã Monitor. A gravação permanente ainda não está disponível.',
          ),
          const DetailRow('Ativação EMG', '60%'),
          const DetailRow('Relaxamento', '30%'),
          const DetailRow('Polegar', '0–85°'),
          const DetailRow('Restantes dedos', '0–180°'),
          const OutlinedButton(onPressed: null, child: Text('Editar perfil')),
        ],
      ),
      SurfacePanel(
        children: [
          Text('Acessibilidade', style: Theme.of(context).textTheme.titleLarge),
          const DetailRow('Aparência', 'Segue o sistema'),
          const DetailRow('Texto', 'Definições do dispositivo'),
          const DetailRow('Explicações para visitantes', 'Previsto'),
        ],
      ),
      const FilledButton(onPressed: null, child: Text('Criar perfil')),
    ],
  );
}

class DiagnosticsLayout extends StatelessWidget {
  const DiagnosticsLayout({
    super.key,
    required this.bridgeConnected,
    this.arduinoConnected,
    this.emg,
  });
  final bool bridgeConnected;
  final bool? arduinoConnected;
  final int? emg;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenHeading(
        'Diagnóstico',
        'Estado disponível das ligações e componentes.',
      ),
      SurfacePanel(
        children: [
          DetailRow(
            'Bridge desktop',
            bridgeConnected ? 'Disponível' : 'Sem ligação',
          ),
          DetailRow(
            'Arduino por USB',
            arduinoConnected == null
                ? 'Por verificar'
                : arduinoConnected!
                ? 'Porta aberta'
                : 'Desligado',
          ),
          DetailRow(
            'Sensor EMG',
            emg == null ? 'Sem amostra disponível' : 'Última amostra: $emg ADC',
          ),
          const DetailRow('Servomotores', 'Sem retorno de posição'),
          const DetailRow('Câmara', 'Verificar no ecrã Câmara'),
        ],
      ),
      SurfacePanel(
        children: [
          Text(
            'Interpretar os resultados',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'A porta aberta confirma a disponibilidade da comunicação. A posição física e a alimentação dos servos devem ser verificadas na montagem.',
          ),
        ],
      ),
      const FilledButton(
        onPressed: null,
        child: Text('Executar diagnóstico completo'),
      ),
      const SizedBox(height: 8),
      const OutlinedButton(onPressed: null, child: Text('Exportar relatório')),
    ],
  );
}

class DemonstrationLayout extends StatelessWidget {
  const DemonstrationLayout({
    super.key,
    required this.enabled,
    required this.onDemo,
  });
  final bool enabled;
  final Future<bool> Function(String) onDemo;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenHeading(
        'Demonstração',
        'Apresentação e teste de abrir e fechar.',
      ),
      SurfacePanel(
        children: [
          Icon(
            Icons.back_hand_outlined,
            size: 86,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text('Abrir e fechar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Use os comandos com a zona de movimento livre.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: enabled ? () => onDemo('open') : null,
            icon: const Icon(Icons.pan_tool_alt_outlined),
            label: const Text('Abrir mão'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: enabled ? () => onDemo('close') : null,
            icon: const Icon(Icons.back_hand_outlined),
            label: const Text('Fechar mão'),
          ),
        ],
      ),
      const SurfacePanel(
        children: [
          DetailRow('Controlo muscular', 'Disponível no Monitor'),
          DetailRow('Imitação por câmara', 'Disponível em Câmara'),
          DetailRow('Simulação guiada', 'Integração pendente'),
        ],
      ),
    ],
  );
}
