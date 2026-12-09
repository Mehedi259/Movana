import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/movana_cities.dart';
import '../../../../core/utils/shared_prefs_helper.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../home/services/home_service.dart';
import '../../services/profile_service.dart';

class LocationPreferencesScreen extends StatefulWidget {
  const LocationPreferencesScreen({super.key});

  @override
  State<LocationPreferencesScreen> createState() => _LocationPreferencesScreenState();
}

class _LocationPreferencesScreenState extends State<LocationPreferencesScreen> {
  final MapController _mapController = MapController();
  double _searchRadius = 25;
  bool _usePreciseLocation = true;
  bool _showNearbyCities = true;
  bool _isSaving = false;
  String _currentCity = 'Quito, Ecuador';
  double _lat = -0.180653;
  double _lng = -78.467838;

  List<MovanaCity> _ecuadorCities = List<MovanaCity>.from(ecuadorCities);

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final loadedCities = await HomeService.getCities().catchError((_) => ecuadorCities);
    final prefs = await SharedPrefsHelper.getLocationPrefs();
    try {
      final profile = await ProfileService.getProfile();
      if (profile['location'] != null && profile['location'].toString().isNotEmpty) {
        prefs['city'] = profile['location'].toString();
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _ecuadorCities = loadedCities;
        _currentCity = prefs['city'];
        _lat = prefs['lat'];
        _lng = prefs['lng'];
        _searchRadius = (prefs['radiusKm'] as double).clamp(1.0, 50.0);
        _usePreciseLocation = prefs['usePrecise'];
        _showNearbyCities = prefs['showNearby'];
      });
    }
  }

  Future<void> _useCurrentGps() async {
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _lat = pos.latitude;
          _lng = pos.longitude;
        });
        _mapController.move(LatLng(_lat, _lng), 13.0);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ubicación GPS actualizada')),
        );
      }
    } catch (_) {}
  }

  Future<void> _savePreferences() async {
    setState(() => _isSaving = true);
    await SharedPrefsHelper.saveLocationPrefs(
      city: _currentCity,
      lat: _lat,
      lng: _lng,
      radiusKm: _searchRadius,
      usePrecise: _usePreciseLocation,
      showNearby: _showNearbyCities,
    );
    try {
      await ProfileService.updateProfile({'location': _currentCity});
    } catch (_) {}
    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preferencias de ubicación guardadas'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Preferencias de Ubicación'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CIUDAD ACTUAL',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.location_on, color: AppColors.primary, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          _currentCity,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
                OutlinedButton(
                  onPressed: _useCurrentGps,
                  child: const Text('Usar GPS'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: _ecuadorCities.map((c) {
                final selected = _currentCity.toLowerCase().contains(c.name.toLowerCase());
                return ChoiceChip(
                  label: Text(c.name),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                  onSelected: (_) {
                    setState(() {
                      _currentCity = c.fullLabel;
                      _lat = c.lat;
                      _lng = c.lng;
                    });
                    _mapController.move(LatLng(_lat, _lng), 12.5);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(_lat, _lng),
                    initialZoom: 12.5,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.movana.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(_lat, _lng),
                          width: 36,
                          height: 36,
                          child: Icon(Icons.location_pin, color: AppColors.primary, size: 36),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Radio de búsqueda',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_searchRadius.toInt()} km',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const Text('1 km'),
                Expanded(
                  child: Slider(
                    value: _searchRadius,
                    min: 1,
                    max: 50,
                    divisions: 49,
                    activeColor: AppColors.primary,
                    onChanged: (value) => setState(() => _searchRadius = value),
                  ),
                ),
                const Text('50 km'),
              ],
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Usar ubicación precisa', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Permitir que la app use tu ubicación GPS'),
              activeThumbColor: AppColors.primary,
              value: _usePreciseLocation,
              onChanged: (v) => setState(() => _usePreciseLocation = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar ciudades cercanas', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Incluir estudios cercanos fuera del radio'),
              activeThumbColor: AppColors.primary,
              value: _showNearbyCities,
              onChanged: (v) => setState(() => _showNearbyCities = v),
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Guardar Preferencias',
              onPressed: _savePreferences,
              isLoading: _isSaving,
            ),
          ],
        ),
      ),
    );
  }
}
