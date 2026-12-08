/// Coordenada geográfica independente do SDK de renderização.
class CoordenadaMapa {
  final double latitude;
  final double longitude;

  CoordenadaMapa(this.latitude, this.longitude) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw const FormatException('Coordenadas inválidas.');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CoordenadaMapa &&
      latitude == other.latitude &&
      longitude == other.longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}
