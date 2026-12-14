import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../shared/widgets/custom_bottom_nav_bar.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../home/services/home_service.dart';
import '../../../reservation/services/booking_service.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  int _selectedTab = 0; // 0 Upcoming, 1 Past, 2 Cancelled
  bool _isLoading = true;
  String? _error;
  List<dynamic> _upcoming = [];
  List<dynamic> _past = [];
  List<dynamic> _cancelled = [];
  Map<String, dynamic> _creditStatus = {};

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        BookingService.getCategorizedBookings(),
        HomeService.getCreditStatus().catchError((_) => <String, dynamic>{}),
      ]);
      final data = results[0];
      if (!mounted) return;
      setState(() {
        _upcoming = List<dynamic>.from(data['upcoming'] ?? []);
        _past = List<dynamic>.from(data['past'] ?? []);
        _cancelled = List<dynamic>.from(data['cancelled'] ?? []);
        _creditStatus = results[1];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = MovanaHelpers.formatError(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _cancelFree(Map<String, dynamic> item) async {
    final id = int.tryParse('${item['id'] ?? 0}') ?? 0;
    if (id == 0) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Cancelación Gratuita (+12h)', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        content: const Text(
          '¿Deseas cancelar esta reserva y recibir todos tus créditos de vuelta de inmediato en tu billetera Movana?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Mantener reserva')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, minimumSize: const Size(120, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancelar y reembolsar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isLoading = true);
    try {
      await BookingService.cancelBooking(id);
      await _fetchBookings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reserva cancelada y créditos devueltos a tu billetera.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final msg = MovanaHelpers.formatError(e);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        if (msg.contains('12 horas') || msg.toLowerCase().contains('contact')) {
          _showContactPartnerCancelSheet(item);
        }
      }
    }
  }

  void _showCheckInPassSheet(Map<String, dynamic> item) {
    final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
    final studio = item['studio'] is Map ? item['studio'] as Map : {};
    final code = item['booking_code']?.toString() ?? 'MVN-${8800 + (int.tryParse('${item['id'] ?? 0}') ?? 0)}';
    final className = cls['name']?.toString() ?? 'Experiencia';
    final studioName = studio['name']?.toString() ?? cls['studio_name']?.toString() ?? 'Aliado Movana';
    final address = studio['full_address']?.toString() ?? cls['location']?.toString() ?? 'Ecuador';
    final date = MovanaDates.formatBookingDateLabel(item);
    final rawTime = (cls['start_time'] ?? '').toString();
    final timeStr = rawTime.length >= 5 ? rawTime.substring(0, 5) : rawTime;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(99))),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.forestMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.cream.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'PASE CHECK-IN ACTIVO • SINCRONIZADO',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: AppColors.cream),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      code,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      className,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.cream),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$studioName • $date a las $timeStr',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Muestra este código en la recepción del aliado 10 minutos antes de iniciar tu experiencia.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final q = Uri.encodeComponent('$studioName $address');
                        launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=$q'), mode: LaunchMode.externalApplication);
                      },
                      icon: const Icon(Icons.directions_rounded, size: 17),
                      label: const Text('Cómo llegar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Listo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showContactPartnerCancelSheet(Map<String, dynamic> item) {
    final studio = item['studio'] is Map ? item['studio'] as Map : {};
    final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
    final studioName = studio['name']?.toString() ?? cls['studio_name']?.toString() ?? 'Aliado Movana';
    final phone = (studio['phone'] ?? '').toString().trim();
    final email = (studio['email'] ?? '').toString().trim();
    final code = item['booking_code']?.toString() ?? 'MVN-${8800 + (int.tryParse('${item['id'] ?? 0}') ?? 0)}';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Menos de 12 horas para el inicio',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(
                'La autocancelación cierra 12 horas antes de la experiencia. Contacta directamente con $studioName por tu pase $code:',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 16),
              if (phone.isNotEmpty) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                    final msg = Uri.encodeComponent('Hola $studioName, necesito ayuda con mi reserva Movana $code.');
                    launchUrl(Uri.parse('https://wa.me/$digits?text=$msg'), mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: Text('WhatsApp $studioName ($phone)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                  icon: const Icon(Icons.phone_outlined, size: 18),
                  label: Text('Llamar al aliado ($phone)'),
                ),
                const SizedBox(height: 10),
              ],
              if (email.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse('mailto:$email?subject=Reserva Movana $code')),
                  icon: const Icon(Icons.email_outlined, size: 18),
                  label: Text('Correo $email'),
                ),
              if (phone.isEmpty && email.isEmpty)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, AppRoutes.contactSupport);
                  },
                  icon: const Icon(Icons.headset_mic_outlined, size: 18),
                  label: const Text('Contactar Soporte Movana'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReviewSheet(Map<String, dynamic> item) {
    final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
    final classId = int.tryParse('${cls['id'] ?? 0}') ?? 0;
    final className = cls['name']?.toString() ?? 'Experience';
    final specialist = cls['instructor_name']?.toString() ?? 'Specialist';

    int partnerRating = 5;
    int experienceRating = 5;
    int specialistRating = 5;
    final commentCtrl = TextEditingController();
    bool submitting = false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calificar $className',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    Text(
                      'Con $specialist • Calificación Movana en 3 criterios',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    _ratingRow('Instalaciones y limpieza del aliado', partnerRating, (v) => setSheet(() => partnerRating = v)),
                    _ratingRow('Experiencia y ambiente', experienceRating, (v) => setSheet(() => experienceRating = v)),
                    _ratingRow('Especialista / instructor', specialistRating, (v) => setSheet(() => specialistRating = v)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Cuéntanos sobre tu visita (opcional)...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              setSheet(() => submitting = true);
                              final avg = ((partnerRating + experienceRating + specialistRating) / 3).round().clamp(1, 5);
                              final formattedNote =
                                  '[Aliado: $partnerRating★ | Experiencia: $experienceRating★ | Especialista: $specialistRating★] ${commentCtrl.text.trim()}'.trim();
                              try {
                                await BookingService.submitReview(
                                  classId: classId,
                                  rating: avg,
                                  comment: formattedNote,
                                );
                                if (mounted) {
                                  setState(() {
                                    item['has_reviewed'] = true;
                                    item['user_review'] = {'rating': avg, 'comment': formattedNote};
                                  });
                                }
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(content: Text('¡Gracias! Tu reseña ha sido publicada.')),
                                  );
                                }
                                _fetchBookings();
                              } catch (e) {
                                setSheet(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(MovanaHelpers.formatError(e))),
                                  );
                                }
                              }
                            },
                      child: submitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Enviar Reseña'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ratingRow(String label, int val, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          Row(
            children: List.generate(5, (idx) {
              final star = idx + 1;
              return GestureDetector(
                onTap: () => onChanged(star),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    star <= val ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 24,
                    color: AppColors.accentGold,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 2),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Text(
                'Reservas',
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
                    _segTab('Próximas (${_upcoming.length})', 0),
                    _segTab('Pasadas (${_past.length})', 1),
                    _segTab('Canceladas (${_cancelled.length})', 2),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
                                ElevatedButton(onPressed: _fetchBookings, child: const Text('Reintentar')),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _fetchBookings,
                          child: _selectedTab == 0
                              ? _buildUpcomingTab()
                              : _selectedTab == 1
                                  ? _buildPastTab()
                                  : _buildCancelledTab(),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingTab() {
    if (_upcoming.isEmpty) {
      final isActive = _creditStatus['is_active'] == true;
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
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
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: AppColors.forestSoft, borderRadius: BorderRadius.circular(18)),
                  child: const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 28),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Aún no tienes reservas próximas',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tus reservas confirmadas y pases de check-in aparecerán aquí.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.45),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: isActive
                      ? () => Navigator.pushNamed(context, AppRoutes.search)
                      : () => showUpgradePlanSheet(
                            context,
                            creditStatus: _creditStatus,
                            onSuccess: _fetchBookings,
                          ),
                  child: Text(isActive ? 'Explorar Experiencias' : 'Suscribirme'),
                ),
              ],
            ),
          ),
          if (_past.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              'Visitas Recientes',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 10),
            ..._past.take(5).map((item) => _pastItemTile(item as Map<String, dynamic>)),
          ],
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      itemCount: _upcoming.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final item = _upcoming[idx] as Map<String, dynamic>;
        final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
        final studio = item['studio'] is Map ? item['studio'] as Map : {};
        final canCancel = item['can_cancel'] == true;
        final code = item['booking_code']?.toString() ?? 'MVN-${8800 + (int.tryParse('${item['id'] ?? 0}') ?? 0)}';
        final creditsUsed = item['credits_used'] ?? cls['price'] ?? 0;
        final rawTime = (cls['start_time'] ?? '').toString();
        final timeStr = rawTime.length >= 5 ? rawTime.substring(0, 5) : rawTime;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.forestSoft, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      '$code • Confirmada',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ),
                  Text(
                    '$creditsUsed cr',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                cls['name']?.toString() ?? 'Experiencia',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                '${studio['name'] ?? cls['studio_name'] ?? 'Aliado'} • ${MovanaDates.formatBookingDateLabel(item, fallback: 'Próxima')} a las $timeStr',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 3),
              Text(
                'Especialista: ${cls['instructor_name'] ?? 'Staff'} • ${studio['full_address'] ?? cls['location'] ?? 'Ecuador'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showCheckInPassSheet(item),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                      label: const Text('Pase Check-in', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: canCancel ? () => _cancelFree(item) : () => _showContactPartnerCancelSheet(item),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        foregroundColor: canCancel ? AppColors.error : AppColors.accentGold,
                        side: BorderSide(color: canCancel ? const Color(0xFFFECACA) : AppColors.accentGold.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        canCancel ? 'Cancelar (+12h)' : 'Contactar aliado',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPastTab() {
    if (_past.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 60, 24, 120),
        children: const [
          Icon(Icons.history_rounded, size: 48, color: AppColors.textMuted),
          SizedBox(height: 10),
          Center(
            child: Text(
              'No tienes reservas pasadas por el momento',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      itemCount: _past.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) => _pastItemTile(_past[idx] as Map<String, dynamic>),
    );
  }

  Widget _pastItemTile(Map<String, dynamic> item) {
    final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
    final studio = item['studio'] is Map ? item['studio'] as Map : {};
    final credits = item['credits_used'] ?? cls['price'] ?? 0;
    final rawTime = (cls['start_time'] ?? '').toString();
    final timeStr = rawTime.length >= 5 ? rawTime.substring(0, 5) : rawTime;
    final hasReviewed = item['has_reviewed'] == true;
    final userRating = item['user_review'] is Map ? item['user_review']['rating'] : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${MovanaDates.formatBookingDateLabel(item, fallback: 'Completada')} • $timeStr',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                ),
                const SizedBox(height: 3),
                Text(
                  cls['name']?.toString() ?? 'Experiencia',
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${studio['name'] ?? cls['studio_name'] ?? 'Aliado'} • $credits cr',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (hasReviewed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.forestSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.successLight),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    userRating != null ? 'Calificada ($userRating★)' : 'Calificada',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ],
              ),
            )
          else
            OutlinedButton(
              onPressed: () => _showReviewSheet(item),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(96, 38),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Calificar ★', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Widget _buildCancelledTab() {
    if (_cancelled.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 60, 24, 120),
        children: const [
          Icon(Icons.event_busy_rounded, size: 48, color: AppColors.textMuted),
          SizedBox(height: 10),
          Center(
            child: Text(
              'No tienes reservas canceladas por el momento',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      itemCount: _cancelled.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final item = _cancelled[idx] as Map<String, dynamic>;
        final cls = item['studio_class'] is Map ? item['studio_class'] as Map : {};
        final studio = item['studio'] is Map ? item['studio'] as Map : {};
        final refunded = item['credits_used'] ?? cls['price'] ?? 0;
        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cls['name']?.toString() ?? 'Experiencia',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${studio['name'] ?? cls['studio_name'] ?? 'Aliado'} • ${MovanaDates.formatBookingDateLabel(item, fallback: '')}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.forestSoft, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  '+$refunded cr devueltos',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
