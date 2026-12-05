/// Configuração de cliente. Estes valores NÃO são segredos de servidor.
class MapsConfig {
  static const androidPackage = 'com.example.treino_em_dia';
  static const iosBundle = 'com.example.treinoEmDia';

  final bool demonstracao;
  final bool mapsConfigurado;
  final String androidServicesKey;
  final String androidCertSha1;
  final String iosServicesKey;

  const MapsConfig({
    this.demonstracao = false,
    this.mapsConfigurado = false,
    this.androidServicesKey = '',
    this.androidCertSha1 = '',
    this.iosServicesKey = '',
  });

  const MapsConfig.fromEnvironment()
      : demonstracao = const bool.fromEnvironment('MAPS_DEMO'),
        mapsConfigurado = const bool.fromEnvironment('MAPS_CONFIGURED'),
        androidServicesKey =
            const String.fromEnvironment('MAPS_ANDROID_SERVICES_KEY'),
        androidCertSha1 =
            const String.fromEnvironment('MAPS_ANDROID_CERT_SHA1'),
        iosServicesKey = const String.fromEnvironment('MAPS_IOS_SERVICES_KEY');

  /// O modo de demonstração prevalece sobre qualquer configuração real.
  bool get permitirConsultasReais => !demonstracao && mapsConfigurado;

  String get androidCertSha1Normalizado =>
      androidCertSha1.trim().replaceAll(':', '').toUpperCase();

  bool get androidConfigurado =>
      androidServicesKey.trim().isNotEmpty &&
      RegExp(r'^[0-9A-F]{40}$').hasMatch(androidCertSha1Normalizado);

  bool get iosConfigurado => iosServicesKey.trim().isNotEmpty;
}
