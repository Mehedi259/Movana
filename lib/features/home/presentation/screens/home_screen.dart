import 'package:flutter/material.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../core/utils/shared_prefs_helper.dart';
import '../../../../shared/widgets/custom_bottom_nav_bar.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../favorites/services/favorites_service.dart';
import '../../../profile/services/profile_service.dart';
import '../../services/home_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String? _error;

  MovanaCity _selectedCity = ecuadorCities.first;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _creditStatus = {};
  List<dynamic> _classes = [];
  List<dynamic> _studios = [];

  final Set<int> _pendingFavClassIds = {};
  final Set<int> _pendingFavStudioIds = {};

  static const List<Map<String, dynamic>> _defaultCategories = [
    {'label': 'Pilates', 'icon': Icons.self_improvement_rounded},
    {'label': 'Yoga', 'icon': Icons.accessibility_new_rounded},
    {'label': 'Fisioterapia', 'icon': Icons.healing_rounded},
    {'label': 'HIIT', 'icon': Icons.flash_on_rounded},
    {'label': 'Spinning', 'icon': Icons.directions_bike_rounded},
    {'label': 'Boxeo', 'icon': Icons.sports_mma_rounded},
    {'label': 'Spa & Recuperación', 'icon': Icons.spa_rounded},
    {'label': 'CrossFit', 'icon': Icons.fitness_center_rounded},
  ];
  List<Map<String, dynamic>> _categories = List<Map<String, dynamic>>.from(_defaultCategories);

  IconData _iconForCategory(String name) {
    final l = name.toLowerCase();
    if (l.contains('pilates')) return Icons.self_improvement_rounded;
    if (l.contains('yoga')) return Icons.accessibility_new_rounded;
    if (l.contains('fisio') || l.contains('physio')) return Icons.healing_rounded;
    if (l.contains('hiit') || l.contains('bootcamp')) return Icons.flash_on_rounded;
    if (l.contains('spin') || l.contains('cycl')) return Icons.directions_bike_rounded;
    if (l.contains('box')) return Icons.sports_mma_rounded;
    if (l.contains('spa') || l.contains('recup')) return Icons.spa_rounded;
    if (l.contains('masaj')) return Icons.hot_tub_rounded;
    if (l.contains('cross') || l.contains('gym') || l.contains('strength')) return Icons.fitness_center_rounded;
    if (l.contains('dance') || l.contains('baile')) return Icons.music_note_rounded;
    if (l.contains('swim') || l.contains('nata')) return Icons.pool_rounded;
    return Icons.auto_awesome_rounded;
  }

  @override
  void initState() {
    super.initState();
    _initHome();
  }

  Future<void> _initHome() async {
    await HomeService.getCities().catchError((_) => ecuadorCities);
    final locPrefs = await SharedPrefsHelper.getLocationPrefs();
    _selectedCity = matchEcuadorCity(locPrefs['city']?.toString());
    await _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        ProfileService.getProfile().catchError((_) => <String, dynamic>{}),
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
        HomeService.getClasses(city: _selectedCity.name).catchError((_) => <dynamic>[]),
        HomeService.getStudios(
          lat: _selectedCity.lat,
          lng: _selectedCity.lng,
          city: _selectedCity.name,
        ).catchError((_) => <dynamic>[]),
        HomeService.getCategories().catchError((_) => <dynamic>[]),
      ]);

      if (!mounted) return;
      final rawCats = results[4] as List<dynamic>;
      final mergedCats = <Map<String, dynamic>>[];
      for (final c in rawCats) {
        if (c is Map && c['name'] != null && c['is_active'] != false) {
          final label = c['name'].toString().trim();
          if (label.isNotEmpty) {
            mergedCats.add({'label': label, 'icon': _iconForCategory(label)});
          }
        }
      }
      final rawStudios = List<dynamic>.from(results[3] as List<dynamic>);
      final cityStudios = rawStudios
          .whereType<Map>()
          .map((s) => Map<String, dynamic>.from(s))
          .where((s) => studioMatchesCity(s, _selectedCity))
          .toList();
      final studios = cityStudios.isNotEmpty || rawStudios.isEmpty
          ? cityStudios
          : <Map<String, dynamic>>[];

      final studioById = <int, Map<String, dynamic>>{
        for (final s in studios)
          if (int.tryParse('${s['id'] ?? 0}') != null) int.parse('${s['id']}'): s,
      };

      studios.sort((a, b) {
        final aNew = a['is_new'] == true ? 0 : 1;
        final bNew = b['is_new'] == true ? 0 : 1;
        if (aNew != bNew) return aNew.compareTo(bNew);
        final aDt = DateTime.tryParse('${a['first_experience_at'] ?? a['created_at'] ?? ''}') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDt = DateTime.tryParse('${b['first_experience_at'] ?? b['created_at'] ?? ''}') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final cmp = bDt.compareTo(aDt);
        if (cmp != 0) return cmp;
        final aId = int.tryParse('${a['id'] ?? 0}') ?? 0;
        final bId = int.tryParse('${b['id'] ?? 0}') ?? 0;
        return bId.compareTo(aId);
      });

      final classes = List<dynamic>.from(results[2] as List<dynamic>)
          .whereType<Map>()
          .map((c) => Map<String, dynamic>.from(c))
          .where((c) => classMatchesCity(c, _selectedCity, studioById))
          .toList();
      classes.sort((a, b) {
        final aRating = double.tryParse('${a['overall_rating'] ?? 0}') ?? 0;
        final bRating = double.tryParse('${b['overall_rating'] ?? 0}') ?? 0;
        final rCmp = bRating.compareTo(aRating);
        if (rCmp != 0) return rCmp;
        final aId = int.tryParse('${a['id'] ?? 0}') ?? 0;
        final bId = int.tryParse('${b['id'] ?? 0}') ?? 0;
        return bId.compareTo(aId);
      });

      setState(() {
        _profile = results[0] as Map<String, dynamic>;
        _creditStatus = results[1] as Map<String, dynamic>;
        _classes = classes;
        _studios = studios;
        if (mergedCats.isNotEmpty) {
          _categories = mergedCats;
        }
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

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'BUENOS DÍAS';
    if (hour < 19) return 'BUENAS TARDES';
    return 'BUENAS NOCHES';
  }

  String _firstName() {
    final full = (_profile['name'] ?? _profile['full_name'] ?? _profile['username'] ?? '')
        .toString()
        .trim();
    if (full.isEmpty) return 'Miembro';
    return full.split(RegExp(r'\s+')).first;
  }

  String _referralCode() {
    final rawCode = _profile['referral_code']?.toString().trim() ?? '';
    if (rawCode.isNotEmpty) return rawCode;
    final raw = _firstName().replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final prefix = raw.length >= 4 ? raw.substring(0, 4) : raw.padRight(4, 'M');
    return '${prefix}01';
  }

  int _totalCredits() {
    final total = int.tryParse('${_creditStatus['total_available'] ?? ''}');
    if (total != null) return total;
    final p = int.tryParse('${_creditStatus['plan_credits'] ?? 0}') ?? 0;
    final r = int.tryParse('${_creditStatus['rollover_credits'] ?? 0}') ?? 0;
    final t = int.tryParse('${_creditStatus['topup_credits'] ?? 0}') ?? 0;
    return p + r + t;
  }

  String _formatTime(dynamic rawTime) => MovanaDates.formatTime24(rawTime);

  Future<void> _toggleClassFav(Map<String, dynamic> cls) async {
    final id = int.tryParse('${cls['id'] ?? 0}');
    if (id == null || id == 0 || _pendingFavClassIds.contains(id)) return;
    final prev = cls['is_favorite'] == true;
    final next = !prev;
    _pendingFavClassIds.add(id);
    setState(() => cls['is_favorite'] = next);
    try {
      final updated = await FavoritesService.toggleFavoriteClass(id, desiredState: next);
      if (mounted) setState(() => cls['is_favorite'] = updated);
    } catch (_) {
      if (mounted) {
        setState(() => cls['is_favorite'] = prev);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar en favoritos')),
        );
      }
    } finally {
      _pendingFavClassIds.remove(id);
    }
  }

  List<dynamic> get _visiblePartners {
    final newOnly = _studios.where((s) => s['is_new'] == true).toList();
    if (newOnly.isNotEmpty) {
      return newOnly.take(10).toList();
    }
    return _studios.take(10).toList();
  }

  Future<void> _toggleStudioFav(Map<String, dynamic> studio) async {
    final id = int.tryParse('${studio['id'] ?? 0}');
    if (id == null || id == 0 || _pendingFavStudioIds.contains(id)) return;
    final prev = studio['is_favorite'] == true;
    final next = !prev;
    _pendingFavStudioIds.add(id);
    setState(() => studio['is_favorite'] = next);
    try {
      final updated = await FavoritesService.toggleFavoriteStudio(id, desiredState: next);
      if (mounted) setState(() => studio['is_favorite'] = updated);
    } catch (_) {
      if (mounted) {
        setState(() => studio['is_favorite'] = prev);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar en favoritos')),
        );
      }
    } finally {
      _pendingFavStudioIds.remove(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 0),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: _loadData,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _error != null
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 80),
                        Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _loadData, child: const Text('Reintentar')),
                      ],
                    )
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTopHeader(),
                                const SizedBox(height: 18),
                                _buildCreditWalletCard(),
                                const SizedBox(height: 14),
                                _buildSearchPill(),
                                const SizedBox(height: 18),
                                _buildReferralBanner(),
                                const SizedBox(height: 22),
                                _buildSectionHeader(
                                  title: 'Explorar Categorías',
                                  actionLabel: 'Ver todo',
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.search,
                                    arguments: {'city': _selectedCity.name},
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: _buildCategoriesStrip()),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                            child: _buildSectionHeader(
                              title: 'Tendencias en ${_selectedCity.name}',
                              actionLabel: 'Explorar todo',
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.search,
                                arguments: {'city': _selectedCity.name},
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: _buildTrendingClasses()),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                            child: _buildSectionHeader(
                              title: _studios.any((s) => s['is_new'] == true)
                                  ? 'Nuevos Aliados en ${_selectedCity.name}'
                                  : 'Aliados en ${_selectedCity.name}',
                              actionLabel: 'Ver mapa',
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.search,
                                arguments: {'city': _selectedCity.name, 'openMap': true},
                              ),
                            ),
                          ),
                        ),
                        _buildPartnersList(),
                        const SliverToBoxAdapter(child: SizedBox(height: 120)),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Hola, ${_firstName()}',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => showEcuadorCityPicker(
            context,
            currentCity: _selectedCity.fullLabel,
            onSelected: (city) async {
              setState(() => _selectedCity = city);
              await _loadData();
            },
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 5),
                Text(
                  _selectedCity.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreditWalletCard() {
    final total = _totalCredits();
    final planCr = int.tryParse('${_creditStatus['plan_credits'] ?? 0}') ?? 0;
    final rolloverCr = int.tryParse('${_creditStatus['rollover_credits'] ?? 0}') ?? 0;
    final topupCr = int.tryParse('${_creditStatus['topup_credits'] ?? 0}') ?? 0;
    final isActive = _creditStatus['is_active'] == true;
    final hasPrev = _creditStatus['has_previous_subscription'] == true;
    final planObj = isActive && _creditStatus['plan'] is Map ? _creditStatus['plan'] as Map : null;
    final planName = planObj?['name']?.toString();
    final periodLabel = MovanaHelpers.subscriptionPeriodLabel(_creditStatus);
    final primaryCtaLabel = planObj != null
        ? 'Mejorar Plan'
        : (hasPrev ? 'Reactivar' : 'Suscribirse');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.forestSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BILLETERA DE CRÉDITOS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$total',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'créditos disponibles',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              if (planName != null)
                GestureDetector(
                  onTap: () => showUpgradePlanSheet(
                    context,
                    creditStatus: _creditStatus,
                    onSuccess: _loadData,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.forestSoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.successLight),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              planName,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.primary),
                          ],
                        ),
                      ),
                      if (periodLabel != null && periodLabel.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          periodLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _walletLayer('Plan', '$planCr cr'),
                _walletDivider(),
                _walletLayer('Rollover (70%)', '$rolloverCr cr'),
                _walletDivider(),
                _walletLayer('Extra', '$topupCr cr'),
                GestureDetector(
                  onTap: () => showRolloverWalletSheet(
                    context,
                    creditStatus: _creditStatus,
                    onAddCredits: () => showAddCreditsSheet(
                      context,
                      isActiveSubscription: isActive,
                      onSuccess: _loadData,
                    ),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showAddCreditsSheet(
                    context,
                    isActiveSubscription: isActive,
                    onSuccess: _loadData,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                  label: const Text('Recargar', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => showUpgradePlanSheet(
                    context,
                    creditStatus: _creditStatus,
                    onSuccess: _loadData,
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.workspace_premium_outlined, size: 16),
                  label: Text(primaryCtaLabel, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _walletLayer(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletDivider() {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: AppColors.border,
    );
  }

  Widget _buildSearchPill() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.search,
        arguments: {'city': _selectedCity.name},
      ),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Busca Pilates, Spa, Yoga en ${_selectedCity.name}...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.search,
                arguments: {'city': _selectedCity.name, 'openFilters': true},
              ),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(Icons.tune_rounded, size: 17, color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReferralBanner() {
    return GestureDetector(
      onTap: () => showFoundingReferralSheet(context, profile: _profile),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.forestMid],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cream.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'BENEFICIO FUNDADOR • 90 DÍAS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.cream,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Refiere a un amigo, gana +10 créditos',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Comparte tu código ${_referralCode()} — aplicable a tu próxima renovación.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.82),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Column(
                children: [
                  Icon(Icons.card_giftcard_rounded, color: AppColors.primary, size: 22),
                  SizedBox(height: 4),
                  Text(
                    'Invitar',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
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

  Widget _buildSectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: AppColors.primary,
            ),
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Row(
            children: [
              Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forestMid,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.forestMid),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesStrip() {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          return GestureDetector(
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.search,
              arguments: {
                'category': cat['label'] as String,
                'city': _selectedCity.name,
              },
            ),
            child: Container(
              width: 82,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.forestSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(cat['icon'] as IconData, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat['label'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTrendingClasses() {
    if (_classes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: const Text(
            'Aún no hay experiencias publicadas. Vuelve pronto o explora otras ciudades.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final visible = _classes.take(8).toList();
    return SizedBox(
      height: 256,
      child: ListView.separated(
        key: const PageStorageKey('home_trending_carousel'),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        scrollDirection: Axis.horizontal,
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final cls = visible[index] as Map<String, dynamic>;
          final images = cls['images'] as List?;
          final imageUrl = images != null && images.isNotEmpty
              ? ApiConstants.resolveMediaUrl(images[0]['image']?.toString())
              : '';
          final credits = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
          final rating = double.tryParse('${cls['overall_rating'] ?? 0}') ?? 0.0;
          final spots = int.tryParse('${cls['available_spots'] ?? cls['capacity'] ?? 0}') ?? 0;
          final isFav = cls['is_favorite'] == true;
          final studioName = cls['studio_name']?.toString() ?? 'Aliado Movana';
          final studioAddr = cls['studio_address']?.toString() ?? _selectedCity.fullLabel;
          final startTime = _formatTime(cls['start_time']);
          final effectiveDate = MovanaDates.resolveEffectiveDate(cls);
          final dateLabel = MovanaDates.formatShortEs(effectiveDate);
          final isActiveSub = _creditStatus['is_active'] == true;

          return GestureDetector(
            key: ValueKey('trending_cls_${cls['id'] ?? index}'),
            onTap: () async {
              final res = await Navigator.pushNamed(
                context,
                AppRoutes.classDetails,
                arguments: {
                  'classId': cls['id'],
                  'selectedDate': effectiveDate,
                },
              );
              if (res is bool && mounted) {
                setState(() => cls['is_favorite'] = res);
              }
            },
            child: Container(
              width: 224,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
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
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                        child: SizedBox(
                          height: 112,
                          width: double.infinity,
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _mediaPlaceholder(),
                                )
                              : _mediaPlaceholder(),
                        ),
                      ),
                      Positioned(
                        top: 9,
                        left: 9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$credits cr',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _toggleClassFav(cls),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                size: 17,
                                color: isFav ? AppColors.error : AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.forestSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  cls['category']?.toString() ?? 'Bienestar',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.star_rounded, size: 14, color: AppColors.accentGold),
                                  const SizedBox(width: 2),
                                  Text(
                                    rating > 0 ? rating.toStringAsFixed(1) : 'Nuevo',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cls['name']?.toString() ?? 'Experiencia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            studioName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$startTime • $spots cupos',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => showInstantBookConfirmSheet(
                                  context,
                                  cls: Map<String, dynamic>.from(cls),
                                  studioName: studioName,
                                  studioAddress: studioAddr,
                                  totalCredits: _totalCredits(),
                                  isActiveSubscription: isActiveSub,
                                  dateLabel: dateLabel,
                                  sessionDate: effectiveDate,
                                  timeStr: startTime,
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
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'Reservar',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPartnersList() {
    final partners = _visiblePartners;
    if (partners.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'No hay aliados disponibles en ${_selectedCity.name} ahora mismo. Vuelve pronto o explora otras ciudades.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList.separated(
        itemCount: partners.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final studio = partners[index] as Map<String, dynamic>;
          final cover = ApiConstants.resolveMediaUrl(studio['cover_photo']?.toString());
          final rating = double.tryParse('${studio['average_rating'] ?? 0}') ?? 0.0;
          final reviews = int.tryParse('${studio['review_count'] ?? 0}') ?? 0;
          final distance = double.tryParse('${studio['distance'] ?? ''}');
          final isNew = studio['is_new'] == true;
          final isFav = studio['is_favorite'] == true;
          final startCr = studio['start_credit'] ?? 2;
          final endCr = studio['end_credit'] ?? 6;

          return GestureDetector(
            onTap: () async {
              await Navigator.pushNamed(
                context,
                AppRoutes.studioDetails,
                arguments: studio['id'],
              );
              if (mounted) _loadData();
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 92,
                      height: 92,
                      child: cover.isNotEmpty
                          ? Image.network(
                              cover,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _mediaPlaceholder(),
                            )
                          : _mediaPlaceholder(),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                children: [
                                  if (isNew)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.accentGoldLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'NUEVO',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.accentGold,
                                        ),
                                      ),
                                    ),
                                  ...MovanaHelpers.resolvePartnerCategories(studio).map(
                                    (cat) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.forestSoft,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        cat,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _toggleStudioFav(studio),
                              child: Icon(
                                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                size: 20,
                                color: isFav ? AppColors.error : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          studio['name']?.toString() ?? 'Aliado Movana',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          studio['full_address']?.toString() ?? _selectedCity.fullLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 15, color: AppColors.accentGold),
                            const SizedBox(width: 3),
                            Text(
                              rating > 0 ? '${rating.toStringAsFixed(1)} ($reviews)' : 'Nuevo Aliado',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '• $startCr–$endCr cr',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forestMid,
                              ),
                            ),
                            if (distance != null) ...[
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '• ${distance.toStringAsFixed(1)} km',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ],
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
    );
  }

  Widget _mediaPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forestSoft, AppColors.creamDark],
        ),
      ),
      child: const Center(
        child: Icon(Icons.spa_rounded, color: AppColors.primary, size: 30),
      ),
    );
  }
}
