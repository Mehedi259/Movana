import 'package:latlong2/latlong.dart';

class MovanaCity {
  final String name;
  final String fullLabel;
  final double lat;
  final double lng;

  const MovanaCity({
    required this.name,
    required this.fullLabel,
    required this.lat,
    required this.lng,
  });

  factory MovanaCity.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? 'Quito').toString().trim();
    final fullLabel = (json['full_label'] ?? '').toString().trim();
    final lat = double.tryParse('${json['latitude'] ?? json['lat'] ?? -0.180653}') ?? -0.180653;
    final lng = double.tryParse('${json['longitude'] ?? json['lng'] ?? -78.467838}') ?? -78.467838;
    return MovanaCity(
      name: name,
      fullLabel: fullLabel.isNotEmpty ? fullLabel : '$name, Ecuador',
      lat: lat,
      lng: lng,
    );
  }
}

const List<MovanaCity> defaultEcuadorCities = [
  MovanaCity(name: 'Quito', fullLabel: 'Quito, Ecuador', lat: -0.180653, lng: -78.467838),
  MovanaCity(name: 'Guayaquil', fullLabel: 'Guayaquil, Ecuador', lat: -2.170998, lng: -79.922359),
  MovanaCity(name: 'Cuenca', fullLabel: 'Cuenca, Ecuador', lat: -2.900129, lng: -79.005896),
];

List<MovanaCity> ecuadorCities = List<MovanaCity>.from(defaultEcuadorCities);

MovanaCity matchEcuadorCity(String? raw) {
  final lower = (raw ?? '').toLowerCase();
  for (final c in ecuadorCities) {
    if (lower.contains(c.name.toLowerCase())) return c;
  }
  return ecuadorCities.first;
}

const Distance _cityDistanceCalc = Distance();

bool studioMatchesCity(Map<String, dynamic> studio, MovanaCity city) {
  final addr = (studio['full_address'] ?? studio['location'] ?? '').toString().toLowerCase();
  if (addr.contains(city.name.toLowerCase())) return true;
  final lat = double.tryParse('${studio['latitude'] ?? ''}');
  final lng = double.tryParse('${studio['longitude'] ?? ''}');
  if (lat != null && lng != null && lat != 0 && lng != 0) {
    final km = _cityDistanceCalc.as(
      LengthUnit.Kilometer,
      LatLng(city.lat, city.lng),
      LatLng(lat, lng),
    );
    return km <= 35.0;
  }
  return false;
}

bool classMatchesCity(
  Map<String, dynamic> cls,
  MovanaCity city, [
  Map<int, Map<String, dynamic>>? studioMap,
]) {
  final addr = (cls['studio_address'] ?? cls['location'] ?? '').toString().toLowerCase();
  if (addr.contains(city.name.toLowerCase())) return true;
  final lat = double.tryParse('${cls['latitude'] ?? ''}');
  final lng = double.tryParse('${cls['longitude'] ?? ''}');
  if (lat != null && lng != null && lat != 0 && lng != 0) {
    final km = _cityDistanceCalc.as(
      LengthUnit.Kilometer,
      LatLng(city.lat, city.lng),
      LatLng(lat, lng),
    );
    return km <= 35.0;
  }
  if (studioMap != null) {
    final sid = int.tryParse('${cls['studio'] ?? 0}') ?? 0;
    final st = studioMap[sid];
    if (st != null) return studioMatchesCity(st, city);
  }
  return false;
}

