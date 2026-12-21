class HealthDto {
  final bool ok;
  final String service;
  final String version;

  const HealthDto({
    required this.ok,
    required this.service,
    required this.version,
  });

  factory HealthDto.fromJson(Map<String, dynamic> json) {
    return HealthDto(
      ok: json['ok'] as bool,
      service: json['service'] as String,
      version: json['version'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'ok': ok,
    'service': service,
    'version': version,
  };
}
