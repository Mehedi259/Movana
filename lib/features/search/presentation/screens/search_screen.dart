import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../core/utils/shared_prefs_helper.dart';
import '../../../../shared/widgets/custom_bottom_nav_bar.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../favorites/services/favorites_service.dart';
import '../../../home/services/home_service.dart';
import '../../services/search_service.dart';

class SearchScreen extends StatefulWidget {
  final Map<String, dynamic>? initialArgs;
  const SearchScreen({super.key, this.initialArgs});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  final PageController _carouselController = PageController(viewportFraction: 0.9);
  Timer? _debounce;

  bool _isLoading = true;
  bool _mapMode = false;
  String? _error;

  MovanaCity _selectedCity = ecuadorCities.first;
  Map<String, dynamic> _creditStatus = {};
  List<dynamic> _allStudios = [];
  List<dynamic> _allClasses = [];

  // Discovery & ClassPass Filters
  String _selectedCategory = 'All';
  int _selectedDayOffset = 0; // 0..6 Bookable, 7..13 Preview
  String _sortBy = 'Recommended'; // Recommended, Time, Distance, Rating
  bool _savedOnly = false;
  RangeValues _timeRange = const RangeValues(4, 23); // 04:00 - 23:00
  RangeValues _creditRange = const RangeValues(0, 20);
  double? _maxDistanceKm; // null = Auto
  int _minSpots = 1; // 1 = Just me, 2 = 2+, 3 = 3+
  final Set<String> _selectedAmenities = {};

  int _activeStudioCarouselIndex = 0;
  bool _showMapCarousel = true;
  bool _usingCustomArea = false;
  LatLng? _areaSearchCenter;
  LatLngBounds? _visibleBounds;
  static const Distance _geoCalc = Distance();

  static const List<Map<String, String>> _amenityOptions = [
    {'key': 'Lockers', 'label': 'Casilleros (Lockers)', 'alt': 'casillero'},
    {'key': 'Showers', 'label': 'Duchas', 'alt': 'ducha'},
    {'key': 'Parking', 'label': 'Estacionamiento', 'alt': 'parque'},
    {'key': 'Towel Service', 'label': 'Toallas incluidas', 'alt': 'toalla'},
    {'key': 'Changing Room', 'label': 'Vestidores', 'alt': 'vestidor'},
    {'key': 'Mats Provided', 'label': 'Mats incluidos', 'alt': 'mat'},
  ];

  static const Map<String, String> _sortLabels = {
    'Recommended': 'Recomendados',
    'Time': 'Horario',
    'Distance': 'Distancia',
    'Rating': 'Calificación',
  };

  @override
  void initState() {
    super.initState();
    final args = widget.initialArgs ?? {};
    if (args['category'] != null && args['category'].toString().isNotEmpty) {
      _selectedCategory = args['category'].toString();
    }
    if (args['openMap'] == true) {
      _mapMode = true;
      _showMapCarousel = true;
    }
    _initSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _carouselController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _initSearch() async {
    await HomeService.getCities().catchError((_) => ecuadorCities);
    final locPrefs = await SharedPrefsHelper.getLocationPrefs();
    final argCity = widget.initialArgs?['city']?.toString();
    _selectedCity = matchEcuadorCity(argCity ?? locPrefs['city']?.toString());
    _areaSearchCenter = LatLng(_selectedCity.lat, _selectedCity.lng);
    await _loadData();
    if (widget.initialArgs?['openFilters'] == true && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openFilterSheet(_buildFilteredGroups().length);
      });
    }
  }

  Future<void> _loadData({bool searchFromApi = false}) async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final centerLat = _areaSearchCenter?.latitude ?? _selectedCity.lat;
      final centerLng = _areaSearchCenter?.longitude ?? _selectedCity.lng;
      final q = _searchController.text.trim();

      final results = await Future.wait([
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
        HomeService.getStudios(
          lat: centerLat,
          lng: centerLng,
          city: _usingCustomArea ? null : _selectedCity.name,
          radiusKm: _maxDistanceKm,
          swLat: _usingCustomArea ? _visibleBounds?.southWest.latitude : null,
          swLng: _usingCustomArea ? _visibleBounds?.southWest.longitude : null,
          neLat: _usingCustomArea ? _visibleBounds?.northEast.latitude : null,
          neLng: _usingCustomArea ? _visibleBounds?.northEast.longitude : null,
        ).catchError((_) => <dynamic>[]),
        (q.isNotEmpty && searchFromApi)
            ? SearchService.searchClasses(q).catchError((_) => <dynamic>[])
            : HomeService.getClasses(
                city: _usingCustomArea ? null : _selectedCity.name,
              ).catchError((_) => <dynamic>[]),
        HomeService.getCategories().catchError((_) => <dynamic>[]),
      ]);

      if (!mounted) return;
      final rawCats = results[3] as List<dynamic>;
      final dynamicCats = <String>['All'];
      for (final c in rawCats) {
        if (c is Map && c['name'] != null && c['is_active'] != false) {
          final n = c['name'].toString().trim();
          if (n.isNotEmpty && !dynamicCats.contains(n)) dynamicCats.add(n);
        }
      }
      setState(() {
        _creditStatus = results[0] as Map<String, dynamic>;
        _allStudios = List<dynamic>.from(results[1] as List<dynamic>);
        _allClasses = List<dynamic>.from(results[2] as List<dynamic>);
        if (dynamicCats.length > 1) {
          _categories = dynamicCats;
        }
        _activeStudioCarouselIndex = 0;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  int _totalCredits() {
    final total = int.tryParse('${_creditStatus['total_available'] ?? ''}');
    if (total != null) return total;
    final p = int.tryParse('${_creditStatus['plan_credits'] ?? 0}') ?? 0;
    final r = int.tryParse('${_creditStatus['rollover_credits'] ?? 0}') ?? 0;
    final t = int.tryParse('${_creditStatus['topup_credits'] ?? 0}') ?? 0;
    return p + r + t;
  }

  int _activeFilterCount() {
    int count = 0;
    if (_savedOnly) count++;
    if (_timeRange.start > 4 || _timeRange.end < 23) count++;
    if (_creditRange.start > 0 || _creditRange.end < 20) count++;
    if (_maxDistanceKm != null) count++;
    if (_minSpots > 1) count++;
    if (_selectedAmenities.isNotEmpty) count += _selectedAmenities.length;
    return count;
  }

  double _parseStartHour(dynamic rawTime) {
    final s = (rawTime ?? '').toString();
    final parts = s.split(':');
    if (parts.length < 2) return 9.0;
    final h = double.tryParse(parts[0]) ?? 9.0;
    final m = double.tryParse(parts[1]) ?? 0.0;
    return h + (m / 60.0);
  }

  String _formatTime(dynamic rawTime) => MovanaDates.formatTime24(rawTime);

  static const List<String> _defaultCategories = [
    'All',
    'Pilates',
    'Yoga',
    'Fisioterapia',
    'HIIT',
    'Spinning',
    'Boxeo',
    'Spa & Recuperación',
    'CrossFit',
  ];
  List<String> _categories = List<String>.from(_defaultCategories);

  bool _classMatchesSelectedDay(Map<String, dynamic> cls) {
    final recurrence = (cls['recurrence'] ?? '').toString().toLowerCase();
    if (recurrence == 'weekly') return true;
    final dateStr = (cls['date'] ?? '').toString();
    if (dateStr.isEmpty) return true;
    final targetDate = DateTime.now().add(Duration(days: _selectedDayOffset));
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return true;
    // Show exact day match or recurring/upcoming schedule items if same weekday or today window
    if (parsed.year == targetDate.year &&
        parsed.month == targetDate.month &&
        parsed.day == targetDate.day) {
      return true;
    }
    return false;
  }

  List<_StudioSearchGroup> _buildFilteredGroups() {
    final query = _searchController.text.trim().toLowerCase();
    final catLower = _selectedCategory.toLowerCase();

    final studioMap = <int, Map<String, dynamic>>{};
    for (final s in _allStudios) {
      if (s is Map<String, dynamic>) {
        final sid = int.tryParse('${s['id'] ?? 0}') ?? 0;
        if (sid > 0) studioMap[sid] = s;
      }
    }

    final groupedClasses = <int, List<Map<String, dynamic>>>{};
    for (final c in _allClasses) {
      if (c is! Map<String, dynamic>) continue;
      final sid = int.tryParse('${c['studio'] ?? 0}') ?? 0;
      if (sid == 0) continue;

      final studio = studioMap[sid];
      final studioName = (c['studio_name'] ?? studio?['name'] ?? '').toString().toLowerCase();
      final studioAddr = (c['studio_address'] ?? studio?['full_address'] ?? c['location'] ?? '').toString().toLowerCase();
      final className = (c['name'] ?? '').toString().toLowerCase();
      final classCat = (c['category'] ?? studio?['primary_category'] ?? '').toString().toLowerCase();
      final instructor = (c['instructor_name'] ?? '').toString().toLowerCase();

      if (query.isNotEmpty) {
        final hay = '$className $studioName $studioAddr $classCat $instructor';
        if (!hay.contains(query)) continue;
      }

      if (catLower != 'all') {
        if (!classCat.contains(catLower) && !className.contains(catLower)) {
          final studioCat = (studio?['primary_category'] ?? '').toString().toLowerCase();
          if (!studioCat.contains(catLower)) continue;
        }
      }

      final price = double.tryParse('${c['price'] ?? 0}') ?? 0.0;
      if (price < _creditRange.start || (_creditRange.end < 20 && price > _creditRange.end)) continue;

      final startHr = _parseStartHour(c['start_time']);
      if (startHr < _timeRange.start || startHr > _timeRange.end) continue;

      final spots = int.tryParse('${c['available_spots'] ?? c['capacity'] ?? 1}') ?? 1;
      if (spots < _minSpots) continue;

      if (_selectedAmenities.isNotEmpty) {
        final rawAm = (c['amenities'] as List? ?? []).map((e) => e.toString().toLowerCase()).toList();
        final matchesAll = _selectedAmenities.every((req) {
          final opt = _amenityOptions.firstWhere(
            (o) => o['key'] == req,
            orElse: () => {'key': req, 'alt': req},
          );
          final k = opt['key']!.toLowerCase();
          final alt = (opt['alt'] ?? k).toLowerCase();
          return rawAm.any((a) => a.contains(k) || a.contains(alt));
        });
        if (!matchesAll) continue;
      }

      if (!_classMatchesSelectedDay(c)) {
        // Keep recurring/upcoming classes visible if strict day yields nothing? Wait: if user picks Today vs another date, only include matching day OR recurring weekly, OR if date is empty.
        // Wait: if backend stores classes with specific dates or today's date, check date!
        // We already returned true for 'weekly'.
        continue;
      }

      groupedClasses.putIfAbsent(sid, () => []).add(c);
    }

    // Build studio list including studios that match query/category even when today's specific date has no scheduled class (fallback to show studio's schedule!)
    final groups = <_StudioSearchGroup>[];
    final candidateStudioIds = <int>{...studioMap.keys, ...groupedClasses.keys};

    for (final sid in candidateStudioIds) {
      final studio = studioMap[sid];
      if (studio == null) continue;

      if (_savedOnly && studio['is_favorite'] != true) continue;

      final sLat = double.tryParse('${studio['latitude'] ?? ''}');
      final sLng = double.tryParse('${studio['longitude'] ?? ''}');
      final hasCoords = sLat != null && sLng != null && sLat != 0 && sLng != 0;

      // Filter strictly by visible map area when `"Buscar en esta zona"` is active,
      // otherwise strictly by selected city!
      if (_usingCustomArea) {
        if (!hasCoords) continue;
        if (_visibleBounds != null) {
          if (!_visibleBounds!.contains(LatLng(sLat, sLng))) continue;
        } else if (_areaSearchCenter != null) {
          final km = _geoCalc.as(
            LengthUnit.Kilometer,
            _areaSearchCenter!,
            LatLng(sLat, sLng),
          );
          if (km > (_maxDistanceKm ?? 15.0)) continue;
        }
      } else {
        if (!studioMatchesCity(studio, _selectedCity)) continue;
      }

      final dist = double.tryParse('${studio['distance'] ?? ''}');
      if (_maxDistanceKm != null && dist != null && dist > _maxDistanceKm!) continue;

      final classes = List<Map<String, dynamic>>.from(groupedClasses[sid] ?? []);

      // Check studio-level fallback matches when date/category yield no direct class rows
      if (classes.isEmpty) {
        final anyDateMatches = _allClasses.whereType<Map<String, dynamic>>().where((c) {
          if (int.tryParse('${c['studio'] ?? 0}') != sid) return false;
          final price = double.tryParse('${c['price'] ?? 0}') ?? 0.0;
          if (price < _creditRange.start || (_creditRange.end < 20 && price > _creditRange.end)) return false;
          if (catLower != 'all') {
            final cc = (c['category'] ?? studio['primary_category'] ?? '').toString().toLowerCase();
            final cn = (c['name'] ?? '').toString().toLowerCase();
            if (!cc.contains(catLower) && !cn.contains(catLower)) return false;
          }
          if (query.isNotEmpty) {
            final hay = '${c['name']} ${studio['name']} ${studio['full_address']} ${c['category']}'.toLowerCase();
            if (!hay.contains(query)) return false;
          }
          return true;
        }).toList();

        if (anyDateMatches.isNotEmpty && _selectedDayOffset == 0) {
          classes.addAll(anyDateMatches);
        } else {
          final studioName = (studio['name'] ?? '').toString().toLowerCase();
          final studioAddr = (studio['full_address'] ?? '').toString().toLowerCase();
          final studioCats = MovanaHelpers.resolvePartnerCategories(studio).join(' ').toLowerCase();
          final queryOk = query.isEmpty || '$studioName $studioAddr $studioCats'.contains(query);
          final catOk = catLower == 'all' || studioCats.contains(catLower);
          if (!queryOk || !catOk) continue;
          if (classes.isEmpty && (_creditRange.start > 0 || _creditRange.end < 20 || _selectedAmenities.isNotEmpty || _minSpots > 1)) {
            continue;
          }
        }
      }

      classes.sort((a, b) => _parseStartHour(a['start_time']).compareTo(_parseStartHour(b['start_time'])));
      groups.add(_StudioSearchGroup(studio: studio, classes: classes));
    }

    groups.sort((a, b) {
      switch (_sortBy) {
        case 'Distance':
          final ad = double.tryParse('${a.studio['distance'] ?? 999}') ?? 999;
          final bd = double.tryParse('${b.studio['distance'] ?? 999}') ?? 999;
          return ad.compareTo(bd);
        case 'Rating':
          final ar = double.tryParse('${a.studio['average_rating'] ?? 0}') ?? 0;
          final br = double.tryParse('${b.studio['average_rating'] ?? 0}') ?? 0;
          return br.compareTo(ar);
        case 'Time':
          final at = a.classes.isNotEmpty ? _parseStartHour(a.classes.first['start_time']) : 24.0;
          final bt = b.classes.isNotEmpty ? _parseStartHour(b.classes.first['start_time']) : 24.0;
          return at.compareTo(bt);
        default: // Recommended
          final ar = double.tryParse('${a.studio['average_rating'] ?? 0}') ?? 0;
          final br = double.tryParse('${b.studio['average_rating'] ?? 0}') ?? 0;
          if (br != ar) return br.compareTo(ar);
          return b.classes.length.compareTo(a.classes.length);
      }
    });

    return groups;
  }

  Future<void> _toggleFavoriteStudio(Map<String, dynamic> studio) async {
    final id = int.tryParse('${studio['id'] ?? 0}');
    if (id == null || id == 0) return;
    final prev = studio['is_favorite'] == true;
    setState(() => studio['is_favorite'] = !prev);
    try {
      final updated = await FavoritesService.toggleFavoriteStudio(id);
      if (mounted) setState(() => studio['is_favorite'] = updated);
    } catch (_) {
      if (mounted) setState(() => studio['is_favorite'] = prev);
    }
  }

  void _openFilterSheet(int currentCount) {
    bool saved = _savedOnly;
    RangeValues timeR = _timeRange;
    RangeValues credR = _creditRange;
    double? maxDist = _maxDistanceKm;
    int minSpots = _minSpots;
    final amenities = Set<String>.from(_selectedAmenities);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return SafeArea(
              top: false,
              child: Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, color: AppColors.primary),
                          ),
                          const Expanded(
                            child: Text(
                              'Filtros',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheet(() {
                                saved = false;
                                timeR = const RangeValues(4, 23);
                                credR = const RangeValues(0, 20);
                                maxDist = null;
                                minSpots = 1;
                                amenities.clear();
                              });
                            },
                            child: const Text('Limpiar'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Solo Favoritos',
                                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.primary),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Mostrar aliados que guardaste',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: saved,
                                  activeThumbColor: AppColors.primary,
                                  onChanged: (v) => setSheet(() => saved = v),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 24),
                          Builder(
                            builder: (_) {
                              final timeIsAny = timeR.start <= 4 && timeR.end >= 23;
                              final timeLabel = timeIsAny
                                  ? 'Cualquiera'
                                  : '${timeR.start.round().toString().padLeft(2, '0')}:00 – ${timeR.end.round().toString().padLeft(2, '0')}:00';
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Hora de inicio', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                                  Text(
                                    timeLabel,
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.forestMid),
                                  ),
                                ],
                              );
                            },
                          ),
                          RangeSlider(
                            values: timeR,
                            min: 4,
                            max: 23,
                            divisions: 19,
                            activeColor: AppColors.primary,
                            onChanged: (v) => setSheet(() => timeR = v),
                          ),
                          const Divider(height: 24),
                          Builder(
                            builder: (_) {
                              final credIsAny = credR.start <= 0 && credR.end >= 20;
                              final maxLbl = credR.end >= 20 ? '20+ cr' : '${credR.end.round()} cr';
                              final credLabel = credIsAny ? 'Cualquiera' : '${credR.start.round()} – $maxLbl';
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Créditos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                                  Text(
                                    credLabel,
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.forestMid),
                                  ),
                                ],
                              );
                            },
                          ),
                          RangeSlider(
                            values: credR,
                            min: 0,
                            max: 20,
                            divisions: 20,
                            activeColor: AppColors.primary,
                            onChanged: (v) => setSheet(() => credR = v),
                          ),
                          const Divider(height: 24),
                          const Text('Distancia', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [null, 1.0, 2.0, 5.0, 10.0, 20.0].map((km) {
                              final selected = maxDist == km;
                              return ChoiceChip(
                                label: Text(km == null ? 'Auto' : '${km.toInt()} km'),
                                selected: selected,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                                onSelected: (_) => setSheet(() => maxDist = km),
                              );
                            }).toList(),
                          ),
                          const Divider(height: 24),
                          const Text('Cupos disponibles', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: [1, 2, 3].map((s) {
                              final selected = minSpots == s;
                              return ChoiceChip(
                                label: Text(s == 1 ? 'Solo yo (1+)' : '$s+ cupos'),
                                selected: selected,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                                onSelected: (_) => setSheet(() => minSpots = s),
                              );
                            }).toList(),
                          ),
                          const Divider(height: 24),
                          const Text('Comodidades', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                          const SizedBox(height: 8),
                          ..._amenityOptions.map((am) {
                            final key = am['key']!;
                            final label = am['label']!;
                            final checked = amenities.contains(key);
                            return CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              value: checked,
                              activeColor: AppColors.primary,
                              title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
                              onChanged: (v) {
                                setSheet(() {
                                  if (v == true) {
                                    amenities.add(key);
                                  } else {
                                    amenities.remove(key);
                                  }
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        border: Border(top: BorderSide(color: AppColors.borderLight)),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _savedOnly = saved;
                              _timeRange = timeR;
                              _creditRange = credR;
                              _maxDistanceKm = maxDist;
                              _minSpots = minSpots;
                              _selectedAmenities
                                ..clear()
                                ..addAll(amenities);
                            });
                            Navigator.pop(ctx);
                          },
                          child: Text('Aplicar filtros ($currentCount aliados)'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openSortSheet() {
    const options = ['Recommended', 'Time', 'Distance', 'Rating'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ordenar por', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(height: 10),
              ...options.map((opt) {
                final selected = _sortBy == opt;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_sortLabels[opt] ?? opt, style: TextStyle(fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: AppColors.primary)),
                  trailing: Icon(
                    selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  onTap: () {
                    setState(() => _sortBy = opt);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _buildFilteredGroups();
    final filterCount = _activeFilterCount();
    final isPreviewDay = _selectedDayOffset >= 7;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 1),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                _buildTopBar(filterCount, groups.length),
                _buildQuickChipsRow(),
                _build14DayStrip(),
                if (isPreviewDay) _buildPreviewWindowBanner(),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      : _error != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(_error!, textAlign: TextAlign.center),
                                    const SizedBox(height: 12),
                                    ElevatedButton(onPressed: _loadData, child: const Text('Reintentar')),
                                  ],
                                ),
                              ),
                            )
                          : _mapMode
                              ? _buildMapDiscovery(groups, isPreviewDay)
                              : _buildListDiscovery(groups, isPreviewDay),
                ),
              ],
            ),
            if (!_isLoading)
              Positioned(
                bottom: 92,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_mapMode && !_showMapCarousel && groups.any((g) => g.studio['latitude'] != null && g.studio['longitude'] != null)) ...[
                      GestureDetector(
                        onTap: () => setState(() => _showMapCarousel = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.layers_outlined, color: AppColors.primary, size: 17),
                              SizedBox(width: 6),
                              Text(
                                'Ver tarjetas',
                                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    GestureDetector(
                      onTap: () => setState(() {
                        _mapMode = !_mapMode;
                        if (_mapMode) _showMapCarousel = true;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_mapMode ? Icons.view_list_rounded : Icons.map_rounded, color: Colors.white, size: 18),
                            const SizedBox(width: 7),
                            Text(
                              _mapMode ? 'Lista' : 'Mapa',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(int filterCount, int shownCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 350), () {
                          if (mounted) setState(() {});
                        });
                      },
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Buscar aliados o experiencias...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                    ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => showEcuadorCityPicker(
                      context,
                      currentCity: _selectedCity.fullLabel,
                      onSelected: (city) async {
                        setState(() {
                          _selectedCity = city;
                          _usingCustomArea = false;
                          _visibleBounds = null;
                          _areaSearchCenter = LatLng(city.lat, city.lng);
                        });
                        await _loadData();
                        if (_mapMode) {
                          _mapController.move(LatLng(city.lat, city.lng), 12.6);
                        }
                      },
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.forestSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCity.name,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _openFilterSheet(shownCount),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: filterCount > 0 ? AppColors.primary : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: filterCount > 0 ? AppColors.primary : AppColors.border),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: filterCount > 0 ? Colors.white : AppColors.primary,
                  ),
                ),
                if (filterCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(color: AppColors.accentGold, shape: BoxShape.circle),
                      child: Text(
                        '$filterCount',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChipsRow() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _pillControl(
            label: 'Orden: ${_sortLabels[_sortBy] ?? _sortBy}',
            icon: Icons.swap_vert_rounded,
            active: _sortBy != 'Recommended',
            onTap: _openSortSheet,
          ),
          const SizedBox(width: 8),
          _pillControl(
            label: '${_totalCredits()} cr',
            icon: Icons.bolt_rounded,
            active: false,
            onTap: () => showRolloverWalletSheet(
              context,
              creditStatus: _creditStatus,
              onAddCredits: () => showAddCreditsSheet(
                context,
                isActiveSubscription: _creditStatus['is_active'] == true,
                onSuccess: _loadData,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ..._categories.map((cat) {
            final selected = _selectedCategory.toLowerCase() == cat.toLowerCase();
            final displayCat = cat == 'All' ? 'Todas' : cat;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(
                    displayCat,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _pillControl({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.forestSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, height: 1.0, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _build14DayStrip() {
    final now = DateTime.now();
    return Container(
      height: 68,
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: 14,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final dt = now.add(Duration(days: index));
          final isSelected = _selectedDayOffset == index;
          final isPreview = index >= 7;
          final dayName = MovanaDates.shortStripDayName(dt, index);
          final dayNum = '${dt.day}';

          return GestureDetector(
            onTap: () => setState(() => _selectedDayOffset = index),
            child: Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : isPreview
                        ? AppColors.creamDark
                        : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : isPreview
                          ? AppColors.border
                          : AppColors.borderLight,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? AppColors.cream
                          : isPreview
                              ? AppColors.textMuted
                              : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayNum,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : isPreview
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                        ),
                      ),
                      if (isPreview) ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 11,
                          color: isSelected ? AppColors.cream : AppColors.textMuted,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPreviewWindowBanner() {
    final dt = DateTime.now().add(Duration(days: _selectedDayOffset));
    final label = MovanaDates.formatShortEs(dt, includeTodayTomorrow: false);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.accentGoldLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, size: 17, color: AppColors.accentGold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Vista de 14 días ($label): puedes ver los horarios con anticipación; la reserva abre 7 días antes.',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListDiscovery(List<_StudioSearchGroup> groups, bool isPreviewDay) {
    if (groups.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 120),
        children: [
          const Icon(Icons.search_off_rounded, size: 52, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            'Sin resultados en ${_selectedCity.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Prueba ampliando el horario, los créditos o cambia de categoría para ver todas las experiencias.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _selectedCategory = 'All';
                _searchController.clear();
                _savedOnly = false;
                _timeRange = const RangeValues(4, 23);
                _creditRange = const RangeValues(0, 20);
                _maxDistanceKm = null;
                _minSpots = 1;
                _selectedAmenities.clear();
              });
            },
            child: const Text('Restablecer filtros'),
          ),
        ],
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        itemCount: groups.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) => _buildStudioGroupCard(groups[index], isPreviewDay),
      ),
    );
  }

  Widget _buildStudioGroupCard(_StudioSearchGroup group, bool isPreviewDay) {
    final studio = group.studio;
    final studioId = int.tryParse('${studio['id'] ?? 0}') ?? 0;
    final cover = ApiConstants.resolveMediaUrl(studio['cover_photo']?.toString());
    final rating = double.tryParse('${studio['average_rating'] ?? 0}') ?? 0.0;
    final reviews = int.tryParse('${studio['review_count'] ?? 0}') ?? 0;
    final dist = double.tryParse('${studio['distance'] ?? ''}');
    final isFav = studio['is_favorite'] == true;
    final targetDate = DateTime.now().add(Duration(days: _selectedDayOffset));
    final selectedDateLabel = MovanaDates.formatShortEs(targetDate);
    final isActiveSub = _creditStatus['is_active'] == true;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Studio header image + summary (tappable -> StudioDetailsScreen)
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.studioDetails, arguments: studioId),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                      child: SizedBox(
                        height: 138,
                        width: double.infinity,
                        child: cover.isNotEmpty
                            ? Image.network(cover, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder())
                            : _placeholder(),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 12,
                      right: 54,
                      child: MovanaHelpers.buildCategoryBadges(
                        MovanaHelpers.resolvePartnerCategories(studio, group.classes),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 12,
                      child: GestureDetector(
                        onTap: () => _toggleFavoriteStudio(studio),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            size: 18,
                            color: isFav ? AppColors.error : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              studio['name']?.toString() ?? 'Aliado Movana',
                              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 15, color: AppColors.accentGold),
                          const SizedBox(width: 3),
                          Text(
                            rating > 0 ? '${rating.toStringAsFixed(1)} ($reviews)' : 'Nuevo',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                          if (dist != null)
                            Text(' • ${dist.toStringAsFixed(1)} km', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '• ${studio['full_address'] ?? _selectedCity.fullLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (group.classes.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: group.classes.take(4).map((cls) {
                  final credits = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
                  final timeStr = _formatTime(cls['start_time']);
                  final spots = int.tryParse('${cls['available_spots'] ?? cls['capacity'] ?? 0}') ?? 0;
                  final duration = cls['duration_minutes'] ?? 50;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.classDetails,
                        arguments: {
                          'classId': cls['id'],
                          'selectedDate': _selectedDayOffset == 0
                              ? MovanaDates.resolveEffectiveDate(cls)
                              : targetDate,
                        },
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cls['name']?.toString() ?? 'Experiencia',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${cls['instructor_name'] ?? 'Especialista'} • $duration min • $spots cupos disp.',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: isPreviewDay
                                ? () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Vista previa: reservas disponibles 7 días antes.')),
                                    );
                                  }
                                : () => showInstantBookConfirmSheet(
                                      context,
                                      cls: cls,
                                      studioName: studio['name']?.toString() ?? 'Aliado Movana',
                                      studioAddress: studio['full_address']?.toString() ?? _selectedCity.fullLabel,
                                      totalCredits: _totalCredits(),
                                      isActiveSubscription: isActiveSub,
                                      dateLabel: selectedDateLabel,
                                      sessionDate: _selectedDayOffset == 0
                                          ? MovanaDates.resolveEffectiveDate(cls)
                                          : targetDate,
                                      timeStr: timeStr,
                                      onBooked: _loadData,
                                      onSubscribeFirst: () => showUpgradePlanSheet(
                                        context,
                                        creditStatus: _creditStatus,
                                        onSuccess: _loadData,
                                      ),
                                      onNeedCredits: () => showAddCreditsSheet(
                                        context,
                                        isActiveSubscription: isActiveSub,
                                        onSuccess: _loadData,
                                      ),
                                    ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: isPreviewDay ? AppColors.creamDark : AppColors.forestSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: isPreviewDay ? AppColors.border : AppColors.primary.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isPreviewDay) ...[
                                    const Icon(Icons.lock_outline_rounded, size: 12, color: AppColors.textMuted),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    '$timeStr • $credits cr',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: isPreviewDay ? AppColors.textMuted : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: TextButton.icon(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.studioDetails, arguments: studioId),
                icon: const Icon(Icons.calendar_today_rounded, size: 15),
                label: const Text('Ver horario completo del aliado'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapDiscovery(List<_StudioSearchGroup> groups, bool isPreviewDay) {
    final pinGroups = groups.where((g) {
      final lat = double.tryParse('${g.studio['latitude'] ?? ''}');
      final lng = double.tryParse('${g.studio['longitude'] ?? ''}');
      return lat != null && lng != null && lat != 0 && lng != 0;
    }).toList();

    final initialCenter = _areaSearchCenter ??
        (pinGroups.isNotEmpty
            ? LatLng(
                double.parse('${pinGroups.first.studio['latitude']}'),
                double.parse('${pinGroups.first.studio['longitude']}'),
              )
            : LatLng(_selectedCity.lat, _selectedCity.lng));

    return ClipRect(
      child: SizedBox.expand(
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 12.6,
                onPositionChanged: (pos, hasGesture) {
                  _visibleBounds = pos.visibleBounds;
                  if (hasGesture) {
                    _areaSearchCenter = pos.center;
                  }
                },
                onTap: (_, _) {
                  if (_showMapCarousel) {
                    setState(() => _showMapCarousel = false);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ec.movana.app',
                ),
                MarkerLayer(
                  markers: List.generate(pinGroups.length, (idx) {
                    final studio = pinGroups[idx].studio;
                    final lat = double.parse('${studio['latitude']}');
                    final lng = double.parse('${studio['longitude']}');
                    final selected = _showMapCarousel && _activeStudioCarouselIndex == idx;

                    return Marker(
                      point: LatLng(lat, lng),
                      width: selected ? 52 : 42,
                      height: selected ? 52 : 42,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _activeStudioCarouselIndex = idx;
                            _showMapCarousel = true;
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (_carouselController.hasClients) {
                              _carouselController.animateToPage(
                                idx,
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOut,
                              );
                            }
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected ? AppColors.accentGold : AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '${studio['start_credit'] ?? 2}c',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final camera = _mapController.camera;
                        setState(() {
                          _usingCustomArea = true;
                          _areaSearchCenter = camera.center;
                          _visibleBounds = camera.visibleBounds;
                          _activeStudioCarouselIndex = 0;
                        });
                        await _loadData();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 10, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.refresh_rounded, color: Colors.white, size: 15),
                            SizedBox(width: 6),
                            Text(
                              'Buscar en esta zona',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_usingCustomArea)
                      GestureDetector(
                        onTap: () async {
                          setState(() {
                            _usingCustomArea = false;
                            _visibleBounds = null;
                            _areaSearchCenter = LatLng(_selectedCity.lat, _selectedCity.lng);
                            _activeStudioCarouselIndex = 0;
                          });
                          _mapController.move(LatLng(_selectedCity.lat, _selectedCity.lng), 12.6);
                          await _loadData();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'Volver a ${_selectedCity.name}',
                            style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (pinGroups.isNotEmpty && _showMapCarousel)
              Positioned(
                bottom: 146,
                left: 0,
                right: 0,
                height: 136,
                child: PageView.builder(
                  controller: _carouselController,
                  itemCount: pinGroups.length,
                  onPageChanged: (idx) {
                    setState(() => _activeStudioCarouselIndex = idx);
                    final st = pinGroups[idx].studio;
                    final lat = double.tryParse('${st['latitude']}');
                    final lng = double.tryParse('${st['longitude']}');
                    if (lat != null && lng != null) {
                      _mapController.move(LatLng(lat, lng), 13.5);
                    }
                  },
                  itemBuilder: (context, idx) {
                    final group = pinGroups[idx];
                    final st = group.studio;
                    final cover = ApiConstants.resolveMediaUrl(st['cover_photo']?.toString());
                    final rating = double.tryParse('${st['average_rating'] ?? 0}') ?? 0.0;
                    final dist = double.tryParse('${st['distance'] ?? ''}');
                    final studioId = int.tryParse('${st['id'] ?? 0}') ?? 0;

                    return GestureDetector(
                      onTap: () => Navigator.pushNamed(context, AppRoutes.studioDetails, arguments: studioId),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: SizedBox(
                                width: 92,
                                height: double.infinity,
                                child: cover.isNotEmpty
                                    ? Image.network(cover, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder())
                                    : _placeholder(),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          st['name']?.toString() ?? 'Aliado Movana',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(() => _showMapCarousel = false),
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: const BoxDecoration(
                                            color: AppColors.creamDark,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close_rounded, size: 15, color: AppColors.primary),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    st['full_address']?.toString() ?? _selectedCity.fullLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, size: 14, color: AppColors.accentGold),
                                      const SizedBox(width: 3),
                                      Text(
                                        rating > 0 ? rating.toStringAsFixed(1) : 'Nuevo',
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                                      ),
                                      if (dist != null)
                                        Text(' • ${dist.toStringAsFixed(1)} km', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.forestSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Ver horarios (${group.classes.length}) ›',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.forestSoft, AppColors.creamDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(child: Icon(Icons.spa_rounded, color: AppColors.primary, size: 28)),
    );
  }
}

class _StudioSearchGroup {
  final Map<String, dynamic> studio;
  final List<Map<String, dynamic>> classes;

  _StudioSearchGroup({required this.studio, required this.classes});
}
