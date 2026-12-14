import 'package:flutter/material.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../shared/widgets/custom_bottom_nav_bar.dart';
import '../../services/favorites_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  int _selectedTab = 0; // 0 Partners, 1 Experiences
  bool _isLoading = true;
  List<dynamic> _studios = [];
  List<dynamic> _classes = [];

  @override
  void initState() {
    super.initState();
    _fetchFavorites();
  }

  Future<void> _fetchFavorites() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        FavoritesService.getFavoriteStudios().catchError((_) => <dynamic>[]),
        FavoritesService.getFavoriteClasses().catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _studios = List<dynamic>.from(results[0]);
        _classes = List<dynamic>.from(results[1]);
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleStudio(int id) async {
    final idx = _studios.indexWhere((s) => int.tryParse('${s['id'] ?? 0}') == id);
    if (idx < 0) return;
    final removed = _studios[idx];
    setState(() => _studios.removeAt(idx));
    try {
      await FavoritesService.toggleFavoriteStudio(id, desiredState: false);
    } catch (_) {
      if (mounted) {
        setState(() => _studios.insert(idx.clamp(0, _studios.length), removed));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo quitar de favoritos.')),
        );
      }
    }
  }

  Future<void> _toggleClass(int id) async {
    final idx = _classes.indexWhere((c) => int.tryParse('${c['id'] ?? 0}') == id);
    if (idx < 0) return;
    final removed = _classes[idx];
    setState(() => _classes.removeAt(idx));
    try {
      await FavoritesService.toggleFavoriteClass(id, desiredState: false);
    } catch (_) {
      if (mounted) {
        setState(() => _classes.insert(idx.clamp(0, _classes.length), removed));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo quitar de favoritos.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 3),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Text(
                'Favoritos',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: AppColors.primary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.creamDark,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _segTab('Aliados (${_studios.length})', 0),
                    _segTab('Experiencias (${_classes.length})', 1),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _fetchFavorites,
                      child: _selectedTab == 0 ? _buildPartnersList() : _buildExperiencesList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segTab(String label, int idx) {
    final active = _selectedTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartnersList() {
    if (_studios.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.favorite_border_rounded, size: 44, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text(
                  'Aún no tienes aliados guardados',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Toca el corazón en cualquier aliado Movana para guardarlo y reservar en un toque.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
                  child: const Text('Descubrir Aliados'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
      itemCount: _studios.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, idx) {
        final studio = _studios[idx] as Map<String, dynamic>;
        final id = int.tryParse('${studio['id'] ?? 0}') ?? 0;
        final cover = ApiConstants.resolveMediaUrl(studio['cover_photo']?.toString());
        final rating = double.tryParse('${studio['average_rating'] ?? 0}') ?? 0.0;
        final lastBooked = studio['last_booked']?.toString();

        return GestureDetector(
          onTap: () => Navigator.pushNamed(context, AppRoutes.studioDetails, arguments: id),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                      child: SizedBox(
                        height: 132,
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
                        MovanaHelpers.resolvePartnerCategories(studio),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 12,
                      child: GestureDetector(
                        onTap: () => _toggleStudio(id),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.favorite_rounded, color: AppColors.error, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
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
                          const Icon(Icons.star_rounded, size: 16, color: AppColors.accentGold),
                          const SizedBox(width: 3),
                          Text(
                            rating > 0 ? rating.toStringAsFixed(1) : 'Nuevo',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        studio['full_address']?.toString() ?? 'Ecuador',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                      if (lastBooked != null && lastBooked.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Última reserva: $lastBooked',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.forestMid),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Row(
                        children: [
                          Text(
                            'Ver horarios del aliado',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.primary),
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
    );
  }

  Widget _buildExperiencesList() {
    if (_classes.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.bookmark_border_rounded, size: 44, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text(
                  'Aún no tienes experiencias guardadas',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Guarda tus experiencias o tratamientos favoritos para volver a reservar rápido.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
                  child: const Text('Explorar Experiencias'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
      itemCount: _classes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final cls = _classes[idx] as Map<String, dynamic>;
        final id = int.tryParse('${cls['id'] ?? 0}') ?? 0;
        final imgs = cls['images'] as List? ?? [];
        final imgUrl = imgs.isNotEmpty ? ApiConstants.resolveMediaUrl(imgs[0]['image']?.toString()) : '';
        final credits = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
        final duration = int.tryParse('${cls['duration_minutes'] ?? 60}') ?? 60;
        final effectiveDate = MovanaDates.resolveEffectiveDate(cls);
        final dateLabel = MovanaDates.formatShortEs(effectiveDate);
        final timeRange = MovanaDates.formatTimeRangeOnly(cls['start_time'], duration);
        final rating = double.tryParse('${cls['overall_rating'] ?? 0}') ?? 0.0;
        final category = cls['category']?.toString().trim() ?? '';
        final spots = int.tryParse('${cls['available_spots'] ?? cls['capacity'] ?? 0}') ?? 0;
        final instructor = (cls['instructor_name'] ?? '').toString().trim();

        return GestureDetector(
          onTap: () async {
            final res = await Navigator.pushNamed(
              context,
              AppRoutes.classDetails,
              arguments: {'classId': id, 'selectedDate': effectiveDate},
            );
            if (res == false && mounted) {
              setState(() => _classes.removeWhere((c) => int.tryParse('${c['id'] ?? 0}') == id));
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 90,
                    height: 100,
                    child: imgUrl.isNotEmpty
                        ? Image.network(imgUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => _placeholder())
                        : _placeholder(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (category.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.forestSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary),
                              ),
                            ),
                          const Icon(Icons.star_rounded, size: 13.5, color: AppColors.accentGold),
                          const SizedBox(width: 2),
                          Text(
                            rating > 0 ? rating.toStringAsFixed(1) : 'Nuevo',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        cls['name']?.toString() ?? 'Experiencia',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${cls['studio_name'] ?? 'Aliado Movana'}${instructor.isNotEmpty ? ' • $instructor' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$dateLabel • $timeRange ($duration min)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.forestMid),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(color: AppColors.forestSoft, borderRadius: BorderRadius.circular(999)),
                            child: Text(
                              '$credits cr',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$spots cupos disp.',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _toggleClass(id),
                  icon: const Icon(Icons.favorite_rounded, color: AppColors.error),
                ),
              ],
            ),
          ),
        );
      },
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
