class UecfiPosition {
  const UecfiPosition({required this.level, required this.position});

  final String level;
  final String position;

  factory UecfiPosition.fromMap(Map<String, Object?> map) {
    return UecfiPosition(
      level: (map['uecfi_level'] as String? ?? '').trim(),
      position: (map['uecfi_position'] as String? ?? '').trim(),
    );
  }
}
