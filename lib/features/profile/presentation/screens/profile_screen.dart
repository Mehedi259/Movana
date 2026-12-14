import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../core/utils/shared_prefs_helper.dart';
import '../../../../shared/widgets/custom_bottom_nav_bar.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../../reservation/services/booking_service.dart';
import '../../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _creditStatus = {};
  int _completedExperiences = 0;
  int _savedCardsCount = 0;
  MovanaCity _city = ecuadorCities.first;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final locPrefs = await SharedPrefsHelper.getLocationPrefs();
      final results = await Future.wait([
        ProfileService.getProfile().catchError((_) => <String, dynamic>{}),
        ProfileService.getCreditStatus().catchError((_) => <String, dynamic>{}),
        BookingService.getCategorizedBookings().catchError((_) => <String, dynamic>{}),
        ProfileService.getSavedCards().catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      final bookings = results[2] as Map<String, dynamic>;
      final pastList = bookings['past'] is List ? bookings['past'] as List : [];
      final cardsList = results[3] as List<dynamic>;
      setState(() {
        _city = matchEcuadorCity(locPrefs['city']?.toString());
        _profile = results[0] as Map<String, dynamic>;
        _creditStatus = results[1] as Map<String, dynamic>;
        _completedExperiences = pastList.length;
        _savedCardsCount = cardsList.length;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(MovanaHelpers.formatError(e))),
        );
      }
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text(
          '¿Cerrar sesión?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
        ),
        content: const Text(
          '¿Estás seguro de que deseas cerrar tu sesión actual en Movana?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _handleLogout();
    }
  }

  Future<void> _handleLogout() async {
    try {
      await ProfileService.logout();
    } catch (_) {}
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
    }
  }

  void _openBillingHistorySheet() {
    int selectedSubTab = 0; // 0 = Nuvei Receipts, 1 = Credit Ledger
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            top: false,
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Facturación y Recibos Nuvei',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const Text(
                    'Procesado con Nuvei / Paymentez Ecuador • Incluye 15% IVA Ecuador.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.creamDark,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheet(() => selectedSubTab = 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: selectedSubTab == 0 ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                'Pagos Nuvei',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selectedSubTab == 0 ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheet(() => selectedSubTab = 1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: selectedSubTab == 1 ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                'Historial de Créditos',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selectedSubTab == 1 ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FutureBuilder<List<dynamic>>(
                      future: selectedSubTab == 0
                          ? ProfileService.getPaymentTransactions()
                          : ProfileService.getCreditHistory(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                        }
                        final items = snap.data ?? [];
                        if (items.isEmpty) {
                          return Center(
                            child: Text(
                              selectedSubTab == 0
                                  ? 'Aún no tienes recibos de pagos con Nuvei.'
                                  : 'Aún no registras movimientos de créditos.',
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                          );
                        }
                        return ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final item = items[idx] is Map ? items[idx] as Map : {};
                            if (selectedSubTab == 0) {
                              final st = (item['status'] ?? '').toString().toLowerCase();
                              final isOk = st == 'success';
                              final isRef = st == 'refunded';
                              final dfId = item['transaction_id']?.toString() ?? '';
                              final auth = item['authorization_code']?.toString() ?? '';
                              final last4 = item['card_last4']?.toString() ?? '';
                              final desc = item['description']?.toString() ?? item['dev_reference']?.toString() ?? 'Nuvei Payment';
                              return Container(
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(desc, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.primary)),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isOk ? AppColors.forestSoft : isRef ? AppColors.accentGoldLight : AppColors.errorSoft,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            st.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: isOk ? AppColors.primary : isRef ? AppColors.accentGold : AppColors.error,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Total: \$${item['amount']} USD (Subtotal \$${item['taxable_amount']} + IVA \$${item['vat']})',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                                    ),
                                    if (dfId.isNotEmpty || auth.isNotEmpty || last4.isNotEmpty)
                                      Text(
                                        'DF: ${dfId.isEmpty ? '-' : dfId} • Auth: ${auth.isEmpty ? '-' : auth}${last4.isNotEmpty ? ' • •••• $last4' : ''}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                  ],
                                ),
                              );
                            }

                            final amount = int.tryParse('${item['amount'] ?? 0}') ?? 0;
                            final isPlus = amount >= 0;
                            final desc = item['description']?.toString() ?? item['transaction_type']?.toString() ?? 'Credit activity';
                            final dt = DateTime.tryParse('${item['created_at'] ?? ''}');
                            final dateText = dt != null ? DateFormat('MMM d, y • HH:mm').format(dt.toLocal()) : '';
                            return Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: isPlus ? AppColors.forestSoft : AppColors.errorSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isPlus ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                      color: isPlus ? AppColors.primary : AppColors.error,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(desc, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.primary)),
                                        if (dateText.isNotEmpty)
                                          Text(dateText, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${isPlus ? '+' : ''}$amount cr',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: isPlus ? AppColors.forestMid : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openPrivacyControlsSheet() {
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
              const Text(
                'Privacidad y Control de Datos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              const Text(
                'MOVANA GROUP S.A. (RUC 1792769507001) protege tus datos personales conforme a la LOPDP de Ecuador.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                title: const Text('Política de Privacidad', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, AppRoutes.privacyPolicy);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.security_rounded, color: AppColors.primary),
                title: const Text('Seguridad y Eliminación de Cuenta', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, AppRoutes.security);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (_profile['name'] ?? _profile['full_name'] ?? 'Miembro Movana').toString();
    final email = _profile['email']?.toString() ?? '';
    final avatarUrl = ApiConstants.resolveMediaUrl(_profile['profile_picture']?.toString());
    final totalCredits = int.tryParse('${_creditStatus['total_available'] ?? 0}') ?? 0;
    final planCr = int.tryParse('${_creditStatus['plan_credits'] ?? 0}') ?? 0;
    final rolloverCr = int.tryParse('${_creditStatus['rollover_credits'] ?? 0}') ?? 0;
    final topupCr = int.tryParse('${_creditStatus['topup_credits'] ?? 0}') ?? 0;
    final isActive = _creditStatus['is_active'] == true;
    final hasPrev = _creditStatus['has_previous_subscription'] == true;
    final planObj = isActive && _creditStatus['plan'] is Map ? _creditStatus['plan'] as Map : null;
    final planName = planObj?['name']?.toString();
    final periodLabel = MovanaHelpers.subscriptionPeriodLabel(_creditStatus);
    final scheduledPlan = _creditStatus['scheduled_plan'] is Map ? _creditStatus['scheduled_plan']['name']?.toString() : null;
    final tierValue = planName ?? '—';
    final membershipHeading = planName ?? 'Membresía Movana';
    final manageBtnLabel = planName != null
        ? 'Gestionar Plan'
        : (hasPrev ? 'Reactivar' : 'Suscribirme');

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 4),
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Perfil y Ajustes',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: AppColors.primary,
                          ),
                        ),
                        IconButton(
                          onPressed: _confirmAndLogout,
                          tooltip: 'Cerrar sesión',
                          icon: const Icon(Icons.logout_rounded, color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: AppColors.forestSoft,
                                backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                                child: avatarUrl.isEmpty
                                    ? Text(
                                        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'M',
                                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                    if (email.isNotEmpty)
                                      Text(
                                        email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                      ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '📍 ${_city.fullLabel}',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.forestMid),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () async {
                                  await Navigator.pushNamed(context, AppRoutes.editProfile);
                                  _loadData();
                                },
                                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              _statCol('Experiencias', '$_completedExperiences'),
                              _statCol('Créditos', '$totalCredits'),
                              _statCol('Plan', tierValue),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.forestMid],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'MEMBRESÍA MOVANA',
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.cream),
                              ),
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
                                child: const Icon(Icons.info_outline_rounded, color: AppColors.cream, size: 19),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  membershipHeading,
                                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '$totalCredits cr',
                                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.cream),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (periodLabel != null && periodLabel.isNotEmpty)
                                ? 'Plan: $planCr • Rollover (70%): $rolloverCr • Extra: $topupCr  •  $periodLabel'
                                : 'Plan: $planCr • Rollover (70%): $rolloverCr • Extra: $topupCr',
                            style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.84)),
                          ),
                          if (scheduledPlan != null && scheduledPlan.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Cambio próximo ciclo: $scheduledPlan',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.cream),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => showAddCreditsSheet(
                                    context,
                                    isActiveSubscription: isActive,
                                    onSuccess: _loadData,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.cream,
                                    foregroundColor: AppColors.primary,
                                    minimumSize: const Size(0, 42),
                                  ),
                                  child: const Text('+ Recargar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => showUpgradePlanSheet(
                                    context,
                                    creditStatus: _creditStatus,
                                    allowAllAndDowngrade: true,
                                    onSuccess: _loadData,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
                                    minimumSize: const Size(0, 42),
                                  ),
                                  child: Text(manageBtnLabel, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _groupTitle('CUENTA Y FACTURACIÓN'),
                    _settingsCard([
                      _rowItem(
                        Icons.person_outline_rounded,
                        'Información Personal',
                        onTap: () async {
                          await Navigator.pushNamed(context, AppRoutes.editProfile);
                          _loadData();
                        },
                      ),
                      _rowItem(
                        Icons.credit_card_outlined,
                        'Tarjetas Guardadas y Billetera Nuvei',
                        subtitle: '$_savedCardsCount tarjeta(s) guardada(s)',
                        onTap: () async {
                          await Navigator.pushNamed(context, AppRoutes.paymentMethods);
                          _loadData();
                        },
                      ),
                      _rowItem(
                        Icons.workspace_premium_outlined,
                        'Suscripción y Planes',
                        subtitle: 'Mejorar, cambiar, programar o cancelar plan',
                        onTap: () => showUpgradePlanSheet(
                          context,
                          creditStatus: _creditStatus,
                          allowAllAndDowngrade: true,
                          onSuccess: _loadData,
                        ),
                      ),
                      _rowItem(
                        Icons.receipt_long_outlined,
                        'Facturación y Recibos Nuvei',
                        subtitle: 'ID Transacción, Autorización, 15% IVA y Créditos',
                        onTap: _openBillingHistorySheet,
                      ),
                      _rowItem(
                        Icons.bolt_outlined,
                        'Billetera de Créditos y Rollover 70%',
                        onTap: () => showRolloverWalletSheet(
                          context,
                          creditStatus: _creditStatus,
                          onAddCredits: () => showAddCreditsSheet(
                            context,
                            isActiveSubscription: isActive,
                            onSuccess: _loadData,
                          ),
                        ),
                      ),
                      _rowItem(
                        Icons.card_giftcard_rounded,
                        'Programa de Referidos (+10 Créditos)',
                        onTap: () => showFoundingReferralSheet(context, profile: _profile),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _groupTitle('PREFERENCIAS'),
                    _settingsCard([
                      _rowItem(
                        Icons.location_on_outlined,
                        'Ciudad / Región',
                        subtitle: _city.fullLabel,
                        onTap: () => showEcuadorCityPicker(
                          context,
                          currentCity: _city.fullLabel,
                          onSelected: (city) async {
                            setState(() => _city = city);
                          },
                        ),
                      ),
                      _rowItem(
                        Icons.fitness_center_outlined,
                        'Intereses de Bienestar',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.fitnessInterests),
                      ),
                      _rowItem(
                        Icons.favorite_border_rounded,
                        'Aliados y Experiencias Favoritas',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.favorites),
                      ),
                      _rowItem(
                        Icons.lock_outline_rounded,
                        'Contraseña y Seguridad',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.security),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _groupTitle('SOPORTE Y LEGAL'),
                    _settingsCard([
                      _rowItem(
                        Icons.privacy_tip_outlined,
                        'Privacidad y Control de Datos',
                        onTap: _openPrivacyControlsSheet,
                      ),
                      _rowItem(
                        Icons.description_outlined,
                        'Términos y Privacidad',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.termsPolicy),
                      ),
                      _rowItem(
                        Icons.help_outline_rounded,
                        'Ayuda y Preguntas Frecuentes',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.helpSupport),
                      ),
                      _rowItem(
                        Icons.headset_mic_outlined,
                        'Contactar Soporte Movana',
                        onTap: () => Navigator.pushNamed(context, AppRoutes.contactSupport),
                      ),
                    ]),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: _confirmAndLogout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        backgroundColor: AppColors.surface,
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Cerrar Sesión'),
                    ),
                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        'Movana Ecuador • MOVANA GROUP S.A.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _statCol(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _groupTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _settingsCard(List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(rows.length, (idx) {
          return Column(
            children: [
              rows[idx],
              if (idx < rows.length - 1) const Divider(height: 1, indent: 52),
            ],
          );
        }),
      ),
    );
  }

  Widget _rowItem(
    IconData icon,
    String title, {
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary, size: 21),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))
          : null,
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
    );
  }
}
