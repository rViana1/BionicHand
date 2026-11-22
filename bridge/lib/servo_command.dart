class ServoCommand {
  factory ServoCommand({
    required int thumb,
    required int index,
    required int middle,
    required int ring,
    required int little,
  }) {
    if (thumb < 0 || thumb > 85) {
      throw ArgumentError.value(thumb, 'thumb', 'must be between 0 and 85');
    }
    if ([
      index,
      middle,
      ring,
      little,
    ].any((angle) => angle < 0 || angle > 180)) {
      throw ArgumentError('Finger angles must be between 0 and 180');
    }
    return ServoCommand._(thumb, index, middle, ring, little);
  }

  const ServoCommand._(
    this.thumb,
    this.index,
    this.middle,
    this.ring,
    this.little,
  );

  final int thumb;
  final int index;
  final int middle;
  final int ring;
  final int little;

  String encode() => '$thumb,$index,$middle,$ring,$little\n';

  static List<ServoCommand> demonstrationCloseSequence() => [
    ServoCommand(thumb: 0, index: 180, middle: 180, ring: 180, little: 180),
    ServoCommand(thumb: 85, index: 180, middle: 180, ring: 180, little: 180),
  ];
}
