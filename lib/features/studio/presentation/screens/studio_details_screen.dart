import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../core/utils/movana_share.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../favorites/services/favorites_service.dart';
import '../../../home/services/home_service.dart';
import '../../../profile/services/profile_service.dart';
import '../../services/studio_service.dart';
import 'video_player_screen.dart';

class StudioDetailsScreen extends StatefulWidget {
  final int? studioId;
  const StudioDetailsScreen({super.key, this.studioId});

  @override
  State<StudioDetailsScreen> createState() => _StudioDetailsScreenState();
}

class _StudioDetailsScreenState extends State<StudioDetailsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _scheduleKey = GlobalKey();
  final PageController _galleryController = PageController();

  bool _isLoading = true;
  bool _isFavorite = false;
  bool _expandAbout = false;
  int _galleryIndex = 0;
  int _selectedDayOffset = 0;
  String? _error;

  Map<String, dynamic>? _studio;
  Map<String, dynamic> _creditStatus = {};
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _galleryController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final id = widget.studioId ?? 1;
      final results = await Future.wait([
        StudioService.getStudioDetails(id),
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
        ProfileService.getProfile().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final st = results[0];
      setState(() {
        _studio = st;
        _creditStatus = results[1];
        _profile = results[2];
        _isFavorite = st['is_favorite'] == true;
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

  List<String> _galleryUrls() {
    final urls = <String>[];
    final cover = ApiConstants.resolveMediaUrl(_studio?['cover_photo']?.toString());
    if (cover.isNotEmpty) urls.add(cover);
    final imgs = _studio?['images'] as List? ?? [];
    for (final item in imgs) {
      if (item is Map) {
        final u = ApiConstants.resolveMediaUrl(item['image']?.toString());
        if (u.isNotEmpty && !urls.contains(u)) urls.add(u);
      }
    }
    return urls;
  }

  List<Map<String, dynamic>> _aggregatedReviews() {
    final out = <Map<String, dynamic>>[];
    final classes = _studio?['classes'] as List? ?? [];
    for (final cls in classes) {
      if (cls is! Map) continue;
      final className = cls['name']?.toString() ?? 'Experience';
      final reviews = cls['reviews'] as List? ?? [];
      for (final r in reviews) {
        if (r is Map<String, dynamic>) {
          out.add({...r, '_class_name': className});
        }
      }
    }
    return out;
  }

  List<Map<String, dynamic>> _classesForSelectedDay() {
    final raw = (_studio?['classes'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
    if (_selectedDayOffset == 0) return raw;
    final targetDate = DateTime.now().add(Duration(days: _selectedDayOffset));
    final exactOrWeekly = raw.where((c) {
      final rec = (c['recurrence'] ?? '').toString().toLowerCase();
      if (rec == 'weekly') return true;
      final parsed = DateTime.tryParse((c['date'] ?? '').toString());
      if (parsed == null) return true;
      return parsed.year == targetDate.year &&
          parsed.month == targetDate.month &&
          parsed.day == targetDate.day;
    }).toList();
    return exactOrWeekly.isNotEmpty ? exactOrWeekly : raw;
  }

  String _formatTime(dynamic rawTime) => MovanaDates.formatTime24(rawTime);

  Future<void> _toggleFavorite() async {
    final id = int.tryParse('${_studio?['id'] ?? widget.studioId ?? 0}');
    if (id == null || id == 0) return;
    final prev = _isFavorite;
    setState(() => _isFavorite = !prev);
    try {
      final updated = await FavoritesService.toggleFavoriteStudio(id);
      if (mounted) setState(() => _isFavorite = updated);
    } catch (_) {
      if (mounted) {
        setState(() => _isFavorite = prev);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar favoritos')),
        );
      }
    }
  }

  Future<void> _sharePartner() async {
    final name = _studio?['name']?.toString() ?? 'Aliado Movana';
    final address = _studio?['full_address']?.toString() ?? 'Ecuador';
    final text = MovanaShare.buildStudioShareText(
      studioName: name,
      address: address,
    );
    await MovanaShare.shareText(
      context,
      subject: '$name en Movana Ecuador',
      text: text,
      copiedToast: 'Enlace del aliado copiado al portapapeles',
    );
  }

  Future<void> _openDirections(double? lat, double? lng) async {
    final address = Uri.encodeComponent(_studio?['full_address']?.toString() ?? _studio?['name']?.toString() ?? 'Quito, Ecuador');
    final url = (lat != null && lng != null && lat != 0)
        ? 'https://www.google.com/maps/search/?api=1&query=$lat,$lng'
        : 'https://www.google.com/maps/search/?api=1&query=$address';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _scrollToSchedule() {
    final ctx = _scheduleKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_error != null || _studio == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Detalle del Aliado')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error ?? 'Aliado no encontrado', textAlign: TextAlign.center),
                const SizedBox(height: 14),
                ElevatedButton(onPressed: _loadData, child: const Text('Reintentar')),
              ],
            ),
          ),
        ),
      );
    }

    final gallery = _galleryUrls();
    final rating = double.tryParse('${_studio!['average_rating'] ?? 0}') ?? 0.0;
    final reviewCount = int.tryParse('${_studio!['review_count'] ?? 0}') ?? 0;
    final startCr = _studio!['start_credit'] ?? 2;
    final endCr = _studio!['end_credit'] ?? 6;
    final dist = double.tryParse('${_studio!['distance'] ?? ''}');
    final lat = double.tryParse('${_studio!['latitude'] ?? ''}');
    final lng = double.tryParse('${_studio!['longitude'] ?? ''}');
    final phone = _studio!['phone']?.toString() ?? '';
    final email = _studio!['email']?.toString() ?? '';
    final videos = _studio!['videos'] as List? ?? [];
    final reviews = _aggregatedReviews();
    final classes = _classesForSelectedDay();
    final isPreviewDay = _selectedDayOffset >= 7;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeroGallery(gallery, startCr, endCr),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category & New Badges
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...MovanaHelpers.resolvePartnerCategories(
                            _studio!,
                            _studio!['classes'] as List?,
                          ).map(
                            (cat) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.forestSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                cat,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.creamDark,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(_studio!['classes'] as List? ?? []).length} experiencias activas',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _studio!['name']?.toString() ?? 'Aliado Movana',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 17, color: AppColors.accentGold),
                          const SizedBox(width: 4),
                          Text(
                            rating > 0 ? '${rating.toStringAsFixed(1)} ($reviewCount reseñas)' : 'Nuevo Aliado',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          if (dist != null) ...[
                            const Text(' • ', style: TextStyle(color: AppColors.textMuted)),
                            Text(
                              'A ${dist.toStringAsFixed(1)} km',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _studio!['full_address']?.toString() ?? 'Ecuador',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // ClassPass Yogahub style 3 action pills
                      Row(
                        children: [
                          Expanded(
                            child: _actionPill(
                              icon: _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              iconColor: _isFavorite ? AppColors.error : AppColors.primary,
                              label: _isFavorite ? 'Guardado' : 'Guardar',
                              onTap: _toggleFavorite,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _actionPill(
                              icon: Icons.ios_share_rounded,
                              label: 'Compartir',
                              onTap: _sharePartner,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _actionPill(
                              icon: Icons.person_add_alt_1_rounded,
                              label: 'Invitar',
                              onTap: () => showFoundingReferralSheet(context, profile: _profile),
                            ),
                          ),
                        ],
                      ),
                      if (videos.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const Text(
                          'Videos del Aliado',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: videos.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 10),
                            itemBuilder: (context, idx) {
                              final v = videos[idx];
                              final url = v['video']?.toString() ?? '';
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => VideoPlayerScreen(videoUrl: url),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 168,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.2),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Ver video ${idx + 1}',
                                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 26),
                      // Schedule Section (14-day visibility / 7-day booking)
                      Container(
                        key: _scheduleKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Horarios',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                                Text(
                                  isPreviewDay ? 'Vista previa 14 días' : 'Reserva inmediata',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isPreviewDay ? AppColors.accentGold : AppColors.forestMid,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _build14DayBar(),
                            const SizedBox(height: 12),
                            if (classes.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Text(
                                  'No hay experiencias programadas para este día con este aliado.',
                                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              )
                            else
                              ...classes.map((cls) => _buildClassScheduleTile(cls, isPreviewDay)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      // Ratings & Reviews
                      const Text(
                        'Calificaciones y Reseñas',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  rating > 0 ? rating.toStringAsFixed(1) : '—',
                                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: List.generate(
                                          5,
                                          (i) => Icon(
                                            i < rating.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                                            size: 18,
                                            color: AppColors.accentGold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Basado en $reviewCount reseñas verificadas en Movana',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (reviews.isNotEmpty) ...[
                              const Divider(height: 22),
                              ...reviews.take(3).map((r) {
                                final u = r['user'] is Map ? r['user'] as Map : {};
                                final author = u['name']?.toString() ?? 'Miembro';
                                final rVal = int.tryParse('${r['rating'] ?? 5}') ?? 5;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(author, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.primary)),
                                          Text('★ $rVal • ${r['_class_name']}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        r['comment']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      // About + Contact Buttons
                      const Text(
                        'Sobre el Aliado',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (_studio!['description']?.toString() ?? 'Aliado verificado de Movana Ecuador.').trim(),
                              maxLines: _expandAbout ? null : 4,
                              overflow: _expandAbout ? TextOverflow.visible : TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                            ),
                            GestureDetector(
                              onTap: () => setState(() => _expandAbout = !_expandAbout),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _expandAbout ? 'Ver menos' : 'Leer más',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (phone.isNotEmpty)
                                  _contactChip(
                                    Icons.phone_outlined,
                                    'Llamar',
                                    () => launchUrl(Uri.parse('tel:$phone')),
                                  ),
                                if (email.isNotEmpty)
                                  _contactChip(
                                    Icons.email_outlined,
                                    'Correo',
                                    () => launchUrl(Uri.parse('mailto:$email')),
                                  ),
                                _contactChip(
                                  Icons.directions_rounded,
                                  'Cómo llegar',
                                  () => _openDirections(lat, lng),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      // How to get there (Embedded Map)
                      const Text(
                        'Ubicación',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(
                          height: 175,
                          child: Stack(
                            children: [
                              FlutterMap(
                                options: MapOptions(
                                  initialCenter: (lat != null && lng != null && lat != 0)
                                      ? LatLng(lat, lng)
                                      : const LatLng(-0.180653, -78.467838),
                                  initialZoom: 14.5,
                                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName: 'ec.movana.app',
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: (lat != null && lng != null && lat != 0)
                                            ? LatLng(lat, lng)
                                            : const LatLng(-0.180653, -78.467838),
                                        width: 44,
                                        height: 44,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2.5),
                                          ),
                                          child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 22),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Positioned(
                                bottom: 10,
                                right: 10,
                                child: GestureDetector(
                                  onTap: () => _openDirections(lat, lng),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: AppColors.border),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 8),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.open_in_new_rounded, size: 14, color: AppColors.primary),
                                        SizedBox(width: 5),
                                        Text(
                                          'Abrir en Maps',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Sticky Bottom Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$startCr–$endCr créditos / reserva',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          Text(
                            'Tu saldo: ${_totalCredits()} cr',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _scrollToSchedule,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(165, 48),
                      ),
                      child: const Text('Ver Horarios'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroGallery(List<String> gallery, dynamic startCr, dynamic endCr) {
    return SizedBox(
      height: 290,
      child: Stack(
        children: [
          if (gallery.isEmpty)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.forestMid],
                ),
              ),
              child: const Center(
                child: Icon(Icons.spa_rounded, color: AppColors.cream, size: 60),
              ),
            )
          else
            PageView.builder(
              controller: _galleryController,
              itemCount: gallery.length,
              onPageChanged: (idx) => setState(() => _galleryIndex = idx),
              itemBuilder: (context, idx) => Image.network(
                gallery[idx],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.forestSoft,
                  child: const Center(child: Icon(Icons.spa_rounded, size: 48, color: AppColors.primary)),
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.32),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.32),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.94),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: AppColors.primary, size: 20),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                    ),
                      child: Text(
                        '$startCr–$endCr créditos',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                  ),
                ],
              ),
            ),
          ),
          if (gallery.length > 1)
            Positioned(
              bottom: 14,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_galleryIndex + 1} / ${gallery.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color iconColor = AppColors.primary,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _build14DayBar() {
    final now = DateTime.now();
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 14,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final dt = now.add(Duration(days: idx));
          final selected = _selectedDayOffset == idx;
          final isPreview = idx >= 7;
          final dayName = MovanaDates.shortStripDayName(dt, idx);
          final dayNum = '${dt.day}';
          return GestureDetector(
            onTap: () => setState(() => _selectedDayOffset = idx),
            child: Container(
              width: 56,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : isPreview
                        ? AppColors.creamDark
                        : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: selected ? AppColors.primary : AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? AppColors.cream : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayNum,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: selected ? Colors.white : AppColors.primary,
                        ),
                      ),
                      if (isPreview)
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 11,
                          color: selected ? AppColors.cream : AppColors.textMuted,
                        ),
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

  Widget _buildClassScheduleTile(Map<String, dynamic> cls, bool isPreviewDay) {
    final timeStr = _formatTime(cls['start_time']);
    final duration = cls['duration_minutes'] ?? 50;
    final credits = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
    final spots = int.tryParse('${cls['available_spots'] ?? cls['capacity'] ?? 0}') ?? 0;
    final targetDate = DateTime.now().add(Duration(days: _selectedDayOffset));
    final dateLabel = MovanaDates.formatShortEs(
      _selectedDayOffset == 0 ? MovanaDates.resolveEffectiveDate(cls) : targetDate,
    );
    final isActiveSub = _creditStatus['is_active'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                timeStr,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              Text(
                '$duration min',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: GestureDetector(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cls['name']?.toString() ?? 'Experiencia',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${cls['instructor_name'] ?? 'Especialista'} • $spots cupos disp.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isPreviewDay
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Vista de 14 días: las reservas abren 7 días antes de la clase.')),
                    );
                  }
                : () => showInstantBookConfirmSheet(
                      context,
                      cls: cls,
                      studioName: _studio!['name']?.toString() ?? 'Aliado Movana',
                      studioAddress: _studio!['full_address']?.toString() ?? 'Ecuador',
                      totalCredits: _totalCredits(),
                      isActiveSubscription: isActiveSub,
                      dateLabel: dateLabel,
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
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: isPreviewDay ? AppColors.creamDark : AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isPreviewDay ? 'Vista previa' : '$credits cr • Reservar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isPreviewDay ? AppColors.textMuted : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactChip(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
