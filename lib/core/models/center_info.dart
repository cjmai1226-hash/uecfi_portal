class CenterInfo {
  const CenterInfo({
    required this.centerName,
    required this.centerAddress,
    required this.district,
    required this.area,
  });

  final String centerName;
  final String centerAddress;
  final String district;
  final String area;

  factory CenterInfo.fromMap(Map<String, Object?> map) {
    return CenterInfo(
      centerName: (map['centername'] as String? ?? '').trim(),
      centerAddress: (map['centeraddress'] as String? ?? '').trim(),
      district: (map['district'] as String? ?? '').trim(),
      area: (map['area'] as String? ?? '').trim(),
    );
  }
}
