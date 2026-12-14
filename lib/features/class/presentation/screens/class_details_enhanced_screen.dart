import 'package:flutter/material.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_share.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../home/services/home_service.dart';
import '../../../studio/services/studio_service.dart';
import '../../../favorites/services/favorites_service.dart';

class ClassDetailsEnhancedScreen extends StatefulWidget {
  final int? classId;
  final DateTime? selectedDate;

  const ClassDetailsEnhancedScreen({
    super.key,
    this.classId,
    this.selectedDate,
  });

  @override
  State<ClassDetailsEnhancedScreen> createState() => _ClassDetailsEnhancedScreenState();
}

class _ClassDetailsEnhancedScreenState extends State<ClassDetailsEnhancedScreen> {
  bool _isFavorite = false;
  int _currentImageIndex = 0;

  bool _isLoading = true;
  bool _isBooked = false;
  String? _error;
  Map<String, dynamic>? _classData;
  Map<String, dynamic> _creditStatus = {};

  @override
  void initState() {
    super.initState();
    _fetchClassDetails();
  }

  Future<void> _fetchClassDetails() async {
    if (widget.classId == null) {
      setState(() {
        _error = 'No se encontró el identificador de la clase.';
        _isLoading = false;
      });
      return;
    }

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final results = await Future.wait([
        StudioService.getClassDetails(widget.classId!),
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
      ]);
      final data = results[0];
      if (!mounted) return;
      setState(() {
        _classData = data;
        _creditStatus = results[1];
        _isFavorite = data['is_favorite'] == true;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Widget _brandPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.forestMid],
        ),
      ),
      child: const Center(
        child: Icon(Icons.spa_rounded, size: 64, color: AppColors.cream),
      ),
    );
  }

  void _openStudioProfile() {
    final studioId = int.tryParse('${_classData?['studio'] ?? ''}');
    if (studioId == null || studioId <= 0) return;
    Navigator.pushNamed(context, AppRoutes.studioDetails, arguments: studioId);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_error != null || _classData == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Detalle de Experiencia'),
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.primary,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 46, color: AppColors.error),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Experiencia no encontrada',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _fetchClassDetails,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final images = _classData!['images'] as List? ?? [];
    final totalImages = images.isNotEmpty ? images.length : 1;
    final name = _classData!['name']?.toString() ?? 'Detalle de Experiencia';
    final studioName = _classData!['studio_name']?.toString() ?? 'Aliado Movana';
    final studioId = int.tryParse('${_classData!['studio'] ?? ''}');
    final locationAddr = _classData!['studio_address']?.toString() ??
        _classData!['location']?.toString() ??
        'Ecuador';

    final duration = int.tryParse('${_classData!['duration_minutes'] ?? 60}') ?? 60;
    final effectiveDate = MovanaDates.resolveEffectiveDate(
      _classData!,
      preferredDate: widget.selectedDate,
    );
    final displayDate = MovanaDates.formatShortEs(effectiveDate);
    final displayTime = MovanaDates.formatTimeRange(_classData!['start_time'], duration);
    final rawRating = double.tryParse('${_classData!['overall_rating'] ?? 0}') ?? 0.0;
    final ratingLabel = rawRating > 0 ? rawRating.toStringAsFixed(1) : 'Nuevo';

    final instructorName = (_classData!['instructor_name']?.toString().trim().isNotEmpty == true)
        ? _classData!['instructor_name'].toString()
        : 'Especialista del aliado';
    final instructorDesignation = (_classData!['instructor_designation']?.toString().trim().isNotEmpty == true)
        ? _classData!['instructor_designation'].toString()
        : 'Instructor certificado';
    final instructorImage = _classData!['instructor_image']?.toString();

    final description = (_classData!['description']?.toString().trim().isNotEmpty == true)
        ? _classData!['description'].toString()
        : 'Experiencia de bienestar verificada en Movana Ecuador.';
    final price = double.tryParse('${_classData!['price'] ?? 0}') ?? 0;
    final classId = int.tryParse('${_classData!['id'] ?? widget.classId ?? 0}') ?? 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _isFavorite);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 250,
              pinned: true,
              backgroundColor: AppColors.background,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, _isFavorite),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.94),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: AppColors.primary, size: 20),
                    ),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      itemCount: totalImages,
                      onPageChanged: (index) {
                        setState(() => _currentImageIndex = index);
                      },
                      itemBuilder: (context, index) {
                        if (images.isNotEmpty && images[index]['image'] != null) {
                          return Image.network(
                            ApiConstants.resolveMediaUrl(images[index]['image'].toString()),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _brandPlaceholder(),
                          );
                        }
                        return _brandPlaceholder();
                      },
                    ),
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentImageIndex + 1} / $totalImages',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: GestureDetector(
                      onTap: () => MovanaShare.shareText(
                        context,
                        subject: '$name en $studioName - Movana',
                        text: MovanaShare.buildClassShareText(
                          className: name,
                          studioName: studioName,
                          dateLabel: displayDate,
                          timeLabel: MovanaDates.formatTime24(_classData!['start_time']),
                        ),
                        copiedToast: 'Enlace de la clase copiado para compartir',
                      ),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.94),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.ios_share_rounded, color: AppColors.primary, size: 19),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                if (widget.classId == null) return;
                                final previousState = _isFavorite;
                                setState(() => _isFavorite = !_isFavorite);
                                try {
                                  final newState = await FavoritesService.toggleFavoriteClass(widget.classId!);
                                  if (mounted) {
                                    setState(() => _isFavorite = newState);
                                  }
                                } catch (_) {
                                  if (mounted) {
                                    setState(() => _isFavorite = previousState);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('No se pudo actualizar favoritos')),
                                    );
                                  }
                                }
                              },
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.forestSoft,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Icon(
                                  _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  size: 20,
                                  color: _isFavorite ? AppColors.error : AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.accentGoldLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.star_rounded, size: 16, color: AppColors.accentGold),
                                  const SizedBox(width: 3),
                                  Text(
                                    ratingLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: studioId != null ? _openStudioProfile : null,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  studioName,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                if (studioId != null) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primary),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayDate,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      displayTime,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: classId > 0
                                    ? () => MovanaDates.showAddToCalendarSheet(
                                          context,
                                          classId: classId,
                                          className: name,
                                          studioName: studioName,
                                          location: locationAddr,
                                          effectiveDate: effectiveDate,
                                          rawStartTime: _classData!['start_time'],
                                          durationMinutes: duration,
                                        )
                                    : null,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  backgroundColor: AppColors.forestSoft,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Agregar al\ncalendario',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              if (instructorImage != null && instructorImage.isNotEmpty)
                                CircleAvatar(
                                  radius: 24,
                                  backgroundImage: NetworkImage(ApiConstants.resolveMediaUrl(instructorImage)),
                                  backgroundColor: AppColors.forestSoft,
                                )
                              else
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.forestSoft,
                                  child: const Icon(Icons.person_rounded, color: AppColors.primary),
                                ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      instructorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      instructorDesignation,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Detalles',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: const Border(top: BorderSide(color: AppColors.border)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -2),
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
                              children: [
                                Text(
                                  '${price.toInt()} créditos',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Text(
                                  'Cancelación gratis (+12h)',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final isActiveSub = _creditStatus['is_active'] == true;
                                final hasPrevSub = _creditStatus['has_previous_subscription'] == true;
                                final totalCr = int.tryParse('${_creditStatus['total_available'] ?? 0}') ?? 0;
                                final neededCr = price.toInt();
                                final hasEnoughCr = totalCr >= neededCr;
                                final canBookNow = !_isBooked && isActiveSub && hasEnoughCr;

                                String btnLabel;
                                if (_isBooked) {
                                  btnLabel = 'Reservado';
                                } else if (!isActiveSub) {
                                  btnLabel = hasPrevSub ? 'Reactivar plan' : 'Suscríbete para reservar';
                                } else if (!hasEnoughCr) {
                                  btnLabel = 'Agregar créditos';
                                } else {
                                  btnLabel = 'Reservar';
                                }

                                return ElevatedButton(
                                  onPressed: _isBooked
                                      ? null
                                      : canBookNow
                                          ? () async {
                                              final res = await Navigator.pushNamed(
                                                context,
                                                AppRoutes.reservation,
                                                arguments: {
                                                  'classId': widget.classId,
                                                  'selectedDate': effectiveDate,
                                                },
                                              );
                                              if (res == true && mounted) {
                                                setState(() => _isBooked = true);
                                                _fetchClassDetails();
                                              }
                                            }
                                          : () {
                                              if (!isActiveSub) {
                                                showUpgradePlanSheet(
                                                  context,
                                                  creditStatus: _creditStatus,
                                                  onSuccess: _fetchClassDetails,
                                                );
                                              } else {
                                                showAddCreditsSheet(
                                                  context,
                                                  isActiveSubscription: true,
                                                  onSuccess: _fetchClassDetails,
                                                );
                                              }
                                            },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: canBookNow ? AppColors.primary : AppColors.forestSoft,
                                    foregroundColor: canBookNow ? Colors.white : AppColors.primary,
                                    padding: const EdgeInsets.symmetric(vertical: 15),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: Text(
                                    btnLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              },
                            ),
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
}
