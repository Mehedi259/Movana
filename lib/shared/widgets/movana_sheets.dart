import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/movana_cities.dart';
import '../../core/utils/movana_dates.dart';
import '../../core/utils/movana_helpers.dart';
import '../../core/utils/movana_share.dart';
import '../../core/utils/shared_prefs_helper.dart';
import '../../features/home/services/home_service.dart';
import '../../features/profile/presentation/screens/payment_methods_screen.dart';
import '../../features/profile/services/profile_service.dart';
import '../../features/reservation/services/booking_service.dart';

export '../../core/utils/movana_cities.dart';

Widget _sheetShell({
  required Widget child,
  double maxHeightRatio = 0.84,
}) {
  return Builder(
    builder: (context) {
      final bottomInset = MediaQuery.of(context).viewInsets.bottom;
      final maxHeight = MediaQuery.of(context).size.height * maxHeightRatio;
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Non-scrolling drag handle + dismiss icon so swipe-down or tap-X always closes smoothly
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 14, 4),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: AppColors.creamDark,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, size: 16, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [child],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showEcuadorCityPicker(
  BuildContext context, {
  required String currentCity,
  required Future<void> Function(MovanaCity city) onSelected,
}) async {
  final cities = await HomeService.getCities();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return _sheetShell(
        maxHeightRatio: 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Elige tu ciudad en Ecuador',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Descubre aliados y experiencias verificadas en tu ciudad.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            ...cities.map((city) {
              final selected = currentCity.toLowerCase().contains(city.name.toLowerCase());
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    await SharedPrefsHelper.saveLocationPrefs(
                      city: city.fullLabel,
                      lat: city.lat,
                      lng: city.lng,
                      radiusKm: 25.0,
                      usePrecise: true,
                      showNearby: true,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    await onSelected(city);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.forestSoft : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          color: selected ? AppColors.primary : AppColors.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            city.fullLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (selected)
                          const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      );
    },
  );
}

Future<void> showRolloverWalletSheet(
  BuildContext context, {
  required Map<String, dynamic> creditStatus,
  required VoidCallback onAddCredits,
}) {
  final rollover = int.tryParse('${creditStatus['rollover_credits'] ?? 0}') ?? 0;
  final planCr = int.tryParse('${creditStatus['plan_credits'] ?? 0}') ?? 0;
  final topup = int.tryParse('${creditStatus['topup_credits'] ?? 0}') ?? 0;
  final total = int.tryParse('${creditStatus['total_available'] ?? (rollover + planCr + topup)}') ??
      (rollover + planCr + topup);
  final planObj = creditStatus['plan'] is Map ? creditStatus['plan'] as Map : null;
  final planName = planObj?['name']?.toString() ?? 'tu plan';
  final planMonthly = int.tryParse('${planObj?['credits_per_month'] ?? 0}') ?? 0;
  final rolloverCap = int.tryParse('${creditStatus['rollover_cap'] ?? (planMonthly * 0.7).round()}') ??
      (planMonthly * 0.7).round();
  final periodLabel = MovanaHelpers.subscriptionPeriodLabel(creditStatus);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return _sheetShell(
        maxHeightRatio: 0.76,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Billetera de Créditos y Rollover',
                    style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.forestSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.successLight),
                  ),
                  child: Text(
                    '$total Créditos',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
              ],
            ),
            if (periodLabel != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '$planName • $periodLabel',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Al renovar cada mes, acumulas hasta el 70% de tus créditos no utilizados${rolloverCap > 0 ? ' (máx. $rolloverCap créditos en $planName)' : ''} para tu siguiente ciclo activo.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 14),
            const Text(
              'Orden automático de consumo:',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            _WalletLayerTile(
              badge: 'SE USA 1° • ROLLOVER',
              title: 'Del mes anterior (Tope 70%)',
              credits: rollover,
            ),
            _WalletLayerTile(
              badge: 'SE USA 2° • PLAN MENSUAL',
              title: planName,
              credits: planCr,
            ),
            _WalletLayerTile(
              badge: 'SE USA 3° • RECARGAS EXTRA',
              title: 'Créditos Extra (Sin vencimiento)',
              credits: topup,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                onAddCredits();
              },
              child: const Text('+ Agregar Créditos Extra'),
            ),
          ],
        ),
      );
    },
  );
}

class _WalletLayerTile extends StatelessWidget {
  final String badge;
  final String title;
  final int credits;

  const _WalletLayerTile({
    required this.badge,
    required this.title,
    required this.credits,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.forestSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ],
          ),
          Text(
            '$credits cr',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

Future<void> showAddCreditsSheet(
  BuildContext context, {
  bool? isActiveSubscription,
  required VoidCallback onSuccess,
}) async {
  List<dynamic> packs = [];
  bool hasActiveSub = isActiveSubscription ?? false;
  try {
    final results = await Future.wait([
      ProfileService.getCreditPacks().catchError((_) => <dynamic>[]),
      if (isActiveSubscription == null)
        ProfileService.getCreditStatus().catchError((_) => <String, dynamic>{})
      else
        Future.value(<String, dynamic>{}),
    ]);
    packs = results[0] as List<dynamic>;
    if (isActiveSubscription == null) {
      final cs = results[1] as Map<String, dynamic>;
      hasActiveSub = cs['is_active'] == true;
    }
  } catch (_) {}

  if (!context.mounted) return;
  if (packs.isEmpty) {
    packs = [
      {'id': 5, 'name': 'Top-up Exacto', 'credits': 3, 'price': '6.50'},
      {'id': 6, 'name': 'Pack Extra 5 créd.', 'credits': 5, 'price': '10.00'},
      {'id': 7, 'name': 'Pack Extra 10 créd.', 'credits': 10, 'price': '19.00'},
      {'id': 8, 'name': 'Pack Extra 15 créd.', 'credits': 15, 'price': '27.00'},
      {'id': 9, 'name': 'Pack Extra 25 créd.', 'credits': 25, 'price': '42.00'},
    ];
  }

  int selectedIndex = 0;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final sel = packs[selectedIndex] as Map<String, dynamic>;
          final base = double.tryParse('${sel['price'] ?? 6.50}') ?? 6.50;
          final iva = base * 0.15;
          final finalPrice = base + iva;
          final cr = int.tryParse('${sel['credits'] ?? 0}') ?? 0;

          return _sheetShell(
            maxHeightRatio: 0.78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Agregar Créditos Extra',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Recargas únicas (sin vencimiento) • Base USD + 15% IVA Ecuador',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                if (!hasActiveSub) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentGoldLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.35)),
                    ),
                    child: const Text(
                      'Necesitas una membresía activa para comprar paquetes extra. Suscríbete primero para habilitar recargas.',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ...List.generate(packs.length, (idx) {
                  final p = packs[idx];
                  final pBase = double.tryParse('${p['price'] ?? 0}') ?? 0;
                  final pTotal = pBase * 1.15;
                  final isSel = idx == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => setSheetState(() => selectedIndex = idx),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.forestSoft : AppColors.surface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isSel ? AppColors.primary : AppColors.border,
                            width: isSel ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${p['name']} (${p['credits']} cr.)',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                                  ),
                                  const Text(
                                    'Sin vencimiento',
                                    style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '\$${pTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                                Text(
                                  'Base \$${pBase.toStringAsFixed(2)} + 15% IVA',
                                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Paymentez • Nuvei',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'SRI ECUADOR 15% IVA',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF38BDF8)),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '${sel['name']} ($cr cr.) Base',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                            ),
                          ),
                          Text('\$${base.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('IVA Ecuador (15%)', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          Text('\$${iva.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
                          Text('\$${finalPrice.toStringAsFixed(2)} USD', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: hasActiveSub
                      ? () async {
                          final packId = int.tryParse('${sel['id']}') ?? 1;
                          Navigator.pop(ctx);
                          await showNuveiCheckoutSheet(
                            context,
                            orderType: 'credit_pack',
                            itemLabel: '${sel['name']} (+$cr Créditos)',
                            baseAmount: base,
                            packId: packId,
                            onSuccess: onSuccess,
                          );
                        }
                      : () async {
                          Navigator.pop(ctx);
                          final cs = await ProfileService.getCreditStatus().catchError((_) => <String, dynamic>{});
                          if (!context.mounted) return;
                          await showUpgradePlanSheet(
                            context,
                            creditStatus: cs,
                            onSuccess: onSuccess,
                          );
                        },
                  child: Text(
                    hasActiveSub
                        ? 'Continuar al pago (\$${finalPrice.toStringAsFixed(2)})'
                        : 'Suscríbete primero para comprar créditos →',
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showUpgradePlanSheet(
  BuildContext context, {
  required Map<String, dynamic> creditStatus,
  required VoidCallback onSuccess,
  bool allowAllAndDowngrade = false,
}) async {
  List<dynamic> allPlans = [];
  try {
    allPlans = await ProfileService.getPlans();
  } catch (_) {}

  if (!context.mounted) return;
  if (allPlans.isEmpty) {
    allPlans = [
      {'id': 4, 'name': 'Básico', 'price': '19.00', 'credits_per_month': 10},
      {'id': 5, 'name': 'Inicial', 'price': '29.00', 'credits_per_month': 18},
      {'id': 6, 'name': 'Estándar', 'price': '49.00', 'credits_per_month': 30},
      {'id': 7, 'name': 'Intermedio', 'price': '69.00', 'credits_per_month': 45},
      {'id': 8, 'name': 'Avanzado', 'price': '99.00', 'credits_per_month': 70},
      {'id': 2, 'name': 'Pro', 'price': '149.00', 'credits_per_month': 100},
    ];
  }

  final isActive = creditStatus['is_active'] == true;
  final hasPrev = creditStatus['has_previous_subscription'] == true;
  final curPlan = isActive && creditStatus['plan'] is Map ? creditStatus['plan'] as Map : null;
  final curPrice = double.tryParse('${curPlan?['price'] ?? 0}') ?? 0.0;
  final curCredits = int.tryParse('${curPlan?['credits_per_month'] ?? 0}') ?? 0;
  final curId = int.tryParse('${curPlan?['id'] ?? -1}') ?? -1;

  List<dynamic> plans;
  if (curPlan == null) {
    plans = List<dynamic>.from(allPlans);
  } else if (!allowAllAndDowngrade) {
    plans = allPlans
        .where((p) => (double.tryParse('${p['price'] ?? 0}') ?? 0) > curPrice)
        .toList();
  } else {
    plans = allPlans.where((p) => int.tryParse('${p['id'] ?? -2}') != curId).toList();
  }

  int selectedIndex = 0;
  if (plans.isNotEmpty) {
    final higherIdx = plans.indexWhere((p) => (double.tryParse('${p['price'] ?? 0}') ?? 0) > curPrice);
    selectedIndex = higherIdx >= 0 ? higherIdx : 0;
  }
  String timing = 'now';
  bool submitting = false;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final hasTarget = plans.isNotEmpty;
          final target = hasTarget ? (plans[selectedIndex] as Map<String, dynamic>) : <String, dynamic>{};
          final targetPrice = double.tryParse('${target['price'] ?? 0}') ?? 0.0;
          final targetCredits = int.tryParse('${target['credits_per_month'] ?? 0}') ?? 0;
          final isUpgrade = targetPrice > curPrice;
          final diffBase = (targetPrice - curPrice).clamp(0.0, 9999.0);
          final diffFinal = diffBase * 1.15;
          final diffCr = (targetCredits - curCredits).clamp(0, 9999);

          final sheetTitle = curPlan == null
              ? 'Suscripciones'
              : (allowAllAndDowngrade ? 'Gestionar Suscripción' : 'Mejorar Plan');
          final periodLabel = MovanaHelpers.subscriptionPeriodLabel(creditStatus);
          final isCancelScheduled = creditStatus['cancel_at_period_end'] == true;

          return _sheetShell(
            maxHeightRatio: 0.80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sheetTitle,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 3),
                Text(
                  curPlan != null
                      ? 'Plan actual: ${curPlan['name']} ($curCredits cr • \$${(curPrice * 1.15).toStringAsFixed(2)}/mes incl. IVA)${periodLabel != null ? '\n$periodLabel' : ''}'
                      : 'Elige una membresía mensual (Base USD + 15% IVA)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 12),
                if (!hasTarget)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.forestSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Text(
                      'Ya estás en el plan mensual más alto (Pro). Puedes recargar créditos extra abajo cuando quieras.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(plans.length, (i) {
                      final p = plans[i];
                      final pBase = double.tryParse('${p['price'] ?? 0}') ?? 0;
                      final isSel = i == selectedIndex;
                      final isLower = curPlan != null && pBase < curPrice;
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedIndex = i),
                        child: Container(
                          width: (MediaQuery.of(ctx).size.width - 52) / 2,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.forestSoft : AppColors.surface,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: isSel ? AppColors.primary : AppColors.border,
                              width: isSel ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${p['name']}',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.cream,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${p['credits_per_month']} cr',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '\$${(pBase * 1.15).toStringAsFixed(2)}/mes',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primaryMid),
                              ),
                              Text(
                                isLower ? 'Cambio menor • Base \$${pBase.toStringAsFixed(2)}' : 'Base \$${pBase.toStringAsFixed(2)} + IVA',
                                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                if (curPlan != null && hasTarget) ...[
                  const SizedBox(height: 14),
                  const Text(
                    '¿Cuándo deseas aplicar este cambio?',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  _TimingOptionCard(
                    selected: timing == 'now',
                    title: isUpgrade ? '⚡ Mejorar hoy mismo' : '⚡ Aplicar cambio hoy',
                    subtitle: isUpgrade
                        ? 'Paga \$${diffFinal.toStringAsFixed(2)} de diferencia hoy y recibe +$diffCr créditos al instante.'
                        : 'Cambia a ${target['name']} hoy sin cargo adicional.',
                    onTap: () => setSheetState(() => timing = 'now'),
                  ),
                  const SizedBox(height: 8),
                  _TimingOptionCard(
                    selected: timing == 'next',
                    title: '🗓️ Ajustar en mi próxima renovación',
                    subtitle: 'Sin cobro hoy. Se facturará \$${(targetPrice * 1.15).toStringAsFixed(2)} en tu próximo ciclo.',
                    onTap: () => setSheetState(() => timing = 'next'),
                  ),
                ],
                if (hasTarget) ...[
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final planId = int.tryParse('${target['id']}') ?? 1;
                            if (curPlan != null && (timing == 'next' || !isUpgrade)) {
                              setSheetState(() => submitting = true);
                              try {
                                await ProfileService.nuveiUpgradePlan(planId: planId, timing: timing);
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        timing == 'next'
                                            ? '¡${target['name']} programado para tu próxima renovación!'
                                            : '¡Plan actualizado hoy a ${target['name']}!',
                                      ),
                                    ),
                                  );
                                }
                                onSuccess();
                              } catch (e) {
                                setSheetState(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                                  );
                                }
                              }
                              return;
                            }

                            Navigator.pop(ctx);
                            await showNuveiCheckoutSheet(
                              context,
                              orderType: curPlan == null ? 'subscription' : 'plan_upgrade',
                              itemLabel: curPlan == null
                                  ? 'Plan Mensual ${target['name']}'
                                  : 'Upgrade a Plan ${target['name']}',
                              baseAmount: curPlan == null ? targetPrice : diffBase.clamp(1.0, 9999.0),
                              planId: planId,
                              upgradeTiming: timing,
                              onSuccess: onSuccess,
                            );
                          },
                    child: submitting
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(
                            curPlan == null
                                ? (hasPrev ? 'Reactivar plan ${target['name']}' : 'Suscribirme a ${target['name']}')
                                : (timing == 'next'
                                    ? 'Programar ${target['name']} para renovación'
                                    : (isUpgrade
                                        ? 'Pagar \$${diffFinal.toStringAsFixed(2)} y mejorar hoy'
                                        : 'Cambiar a ${target['name']} hoy')),
                          ),
                  ),
                ],
                if (curPlan != null && !allowAllAndDowngrade) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showAddCreditsSheet(
                        context,
                        isActiveSubscription: true,
                        onSuccess: onSuccess,
                      );
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                    label: const Text('Comprar Créditos Extra'),
                  ),
                ],
                if (curPlan != null && allowAllAndDowngrade) ...[
                  const SizedBox(height: 10),
                  if (isCancelScheduled)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        periodLabel ?? 'Cancelación programada al cierre del periodo.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    )
                  else
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: AppColors.error),
                      onPressed: submitting
                          ? null
                          : () async {
                              final confirm = await showDialog<bool>(
                                context: ctx,
                                builder: (dCtx) => AlertDialog(
                                  title: const Text('¿Cancelar suscripción?'),
                                  content: const Text(
                                    'Se desactivará la renovación automática al finalizar tu periodo actual. Mantendrás tus créditos restantes hasta esa fecha.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(dCtx, false),
                                      child: const Text('Mantener plan'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                      onPressed: () => Navigator.pop(dCtx, true),
                                      child: const Text('Confirmar cancelación'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm != true) return;
                              setSheetState(() => submitting = true);
                              try {
                                final cancelRes = await ProfileService.cancelSubscription();
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        cancelRes['message']?.toString() ??
                                            'Suscripción cancelada al cierre del periodo.',
                                      ),
                                    ),
                                  );
                                }
                                onSuccess();
                              } catch (e) {
                                setSheetState(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(MovanaHelpers.formatError(e))),
                                  );
                                }
                              }
                            },
                      child: const Text(
                        'Cancelar Suscripción',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}

class _TimingOptionCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TimingOptionCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? AppColors.forestSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

Future<void> showFoundingReferralSheet(
  BuildContext context, {
  required Map<String, dynamic> profile,
}) {
  final rawRef = profile['referral_code']?.toString().trim() ?? '';
  final name = (profile['name'] ?? profile['full_name'] ?? 'MOVANA').toString();
  final cleanPrefix = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
  final codePrefix = cleanPrefix.length >= 4 ? cleanPrefix.substring(0, 4) : cleanPrefix.padRight(4, 'M');
  final code = rawRef.isNotEmpty ? rawRef : '${codePrefix}01';

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _sheetShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.forestSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                '🎉 BENEFICIO MIEMBRO FUNDADOR',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Programa de Referidos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Como parte de nuestros primeros miembros, invita a amigos durante tus primeros 90 días y gana +10 créditos aplicables a tu próxima suscripción paga por cada amigo que se suscriba.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tu código personal',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        code,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.primary),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('¡Código $code copiado al portapapeles!')),
                      );
                    },
                    child: const Text('Copiar código'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final text = Uri.encodeComponent(
                  '¡Únete conmigo a Movana Ecuador! 🌿 Regístrate usando mi código de invitación $code para reservar tu primera experiencia de bienestar.\n\n📲 Descarga la app para iOS y Android aquí: ${MovanaShare.downloadUrl}\n🌐 Conoce más: ${MovanaShare.webUrl}',
                );
                final uri = Uri.parse('https://wa.me/?text=$text');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Invitar por WhatsApp'),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showInstantBookConfirmSheet(
  BuildContext context, {
  required Map<String, dynamic> cls,
  required String studioName,
  required String studioAddress,
  required int totalCredits,
  bool isActiveSubscription = true,
  required String dateLabel,
  DateTime? sessionDate,
  required String timeStr,
  required VoidCallback onBooked,
  required VoidCallback onNeedCredits,
  VoidCallback? onSubscribeFirst,
}) async {
  final cost = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
  final classId = int.tryParse('${cls['id'] ?? 0}') ?? 0;
  final effectiveDate = sessionDate ?? MovanaDates.resolveEffectiveDate(cls);
  final hasEnough = isActiveSubscription && totalCredits >= cost;
  bool booking = false;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return _sheetShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirmar Reserva',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cls['name']?.toString() ?? 'Experiencia',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 6),
                      Text('🏢 Aliado: $studioName ($studioAddress)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 3),
                      Text('👤 Especialista: ${cls['instructor_name'] ?? 'Staff del aliado'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 3),
                      Text('📅 $dateLabel a las $timeStr', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      const SizedBox(height: 3),
                      Text('⚡ Costo: $cost créditos (Tu saldo: $totalCredits cr)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '✓ Pase de check-in inmediato sincronizado con el aliado.\n✓ Cancelación gratuita hasta 12 horas antes de iniciar.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
                ),
                const SizedBox(height: 14),
                if (hasEnough)
                  ElevatedButton(
                    onPressed: booking
                        ? null
                        : () async {
                            setSheetState(() => booking = true);
                            try {
                              await BookingService.bookClass(
                                classId,
                                sessionDate: MovanaDates.isoDateOnly(effectiveDate),
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('¡Reserva confirmada! Pase disponible en tus Reservas.')),
                                );
                              }
                              onBooked();
                            } catch (e) {
                              setSheetState(() => booking = false);
                              final msg = MovanaHelpers.formatError(e);
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
                                if (!isActiveSubscription || msg.toLowerCase().contains('suscrip') || msg.toLowerCase().contains('subscription')) {
                                  if (onSubscribeFirst != null) {
                                    onSubscribeFirst();
                                  } else {
                                    showUpgradePlanSheet(context, creditStatus: const {}, onSuccess: onBooked);
                                  }
                                } else if (msg.toLowerCase().contains('credit') || msg.toLowerCase().contains('crédito')) {
                                  onNeedCredits();
                                }
                              }
                            }
                          },
                    child: booking
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text('Confirmar Reserva (-$cost Créditos)'),
                  )
                else ...[
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      !isActiveSubscription
                          ? 'Necesitas una membresía activa para reservar ($totalCredits / $cost cr). Suscríbete a un plan para comenzar.'
                          : 'Créditos insuficientes ($totalCredits / $cost cr). Recarga créditos extra o mejora tu plan para reservar.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (!isActiveSubscription) {
                        if (onSubscribeFirst != null) {
                          onSubscribeFirst();
                        } else {
                          showUpgradePlanSheet(context, creditStatus: const {}, onSuccess: onBooked);
                        }
                      } else {
                        onNeedCredits();
                      }
                    },
                    child: Text(
                      !isActiveSubscription
                          ? 'Ver Planes y Suscribirme →'
                          : '+ Agregar Créditos / Mejorar Plan →',
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}



Future<void> _showNuveiReceiptSheet(
  BuildContext context, {
  required Map<String, dynamic> receipt,
  required String itemLabel,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _sheetShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.forestSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '✓ PAGO APROBADO • NUVEI ECUADOR',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            itemLabel,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _receiptLine('ID de Transacción (DF)', '${receipt['transaction_id'] ?? 'N/D'}'),
                _receiptLine('Código de Autorización', '${receipt['authorization_code'] ?? 'N/D'}'),
                _receiptLine('Referencia', '${receipt['dev_reference'] ?? 'N/D'}'),
                if (receipt['taxable_amount'] != null)
                  _receiptLine('Subtotal', '\$${receipt['taxable_amount']} USD'),
                if (receipt['vat'] != null)
                  _receiptLine('IVA Ecuador (15%)', '\$${receipt['vat']} USD'),
                if (receipt['amount'] != null)
                  _receiptLine('Total Pagado', '\$${receipt['amount']} USD', bold: true),
                if (receipt['card_last4'] != null && '${receipt['card_last4']}'.isNotEmpty)
                  _receiptLine('Tarjeta', '${(receipt['card_brand'] ?? 'TARJETA').toString().toUpperCase()} •••• ${receipt['card_last4']}'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Hemos enviado tu comprobante de pago autorizado a tu correo electrónico registrado.',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Listo'),
          ),
        ],
      ),
    ),
  );
}

Widget _receiptLine(String label, String value, {bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 13.5 : 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

Future<Map<String, dynamic>?> _showNuveiVerifyOtpDialog(
  BuildContext context, {
  required String transactionId,
  required String verifyType,
}) async {
  final codeCtrl = TextEditingController();
  bool verifying = false;
  String? errorText;

  return showDialog<Map<String, dynamic>>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Verificación de Seguridad Nuvei', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ingresa el código o monto de verificación ($verifyType) solicitado por tu banco emisor para la transacción $transactionId:',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Código / Valor de Verificación'),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Text(errorText!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: verifying ? null : () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: verifying
                ? null
                : () async {
                    if (codeCtrl.text.trim().isEmpty) {
                      setDlg(() => errorText = 'Por favor ingresa el valor de verificación.');
                      return;
                    }
                    setDlg(() {
                      verifying = true;
                      errorText = null;
                    });
                    try {
                      final res = await ProfileService.verifyNuveiTransaction(
                        transactionId: transactionId,
                        verifyType: verifyType,
                        value: codeCtrl.text.trim(),
                      );
                      if (ctx.mounted) Navigator.pop(ctx, res);
                    } catch (e) {
                      setDlg(() {
                        verifying = false;
                        errorText = e.toString().replaceAll('Exception: ', '');
                      });
                    }
                  },
            child: verifying
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Verificar'),
          ),
        ],
      ),
    ),
  );
}

String? _validateSriBillingInput({
  required String idType,
  required String idNumber,
  required String legalName,
  required String email,
}) {
  final numClean = idNumber.trim();
  if (idType != '07') {
    if (legalName.trim().length < 2) {
      return 'Ingresa tu nombre completo o razón social para la facturación.';
    }
    if (idType == '05') {
      if (!RegExp(r'^\d{10}$').hasMatch(numClean)) {
        return 'La Cédula ecuatoriana debe tener 10 dígitos.';
      }
      final prov = int.parse(numClean.substring(0, 2));
      final third = int.parse(numClean[2]);
      if ((prov < 1 || prov > 24) && prov != 30) {
        return 'Código de provincia inválido en la Cédula.';
      }
      if (third >= 6) return 'Tercer dígito inválido en la Cédula.';
      const coef = [2, 1, 2, 1, 2, 1, 2, 1, 2];
      var total = 0;
      for (var i = 0; i < 9; i++) {
        var val = int.parse(numClean[i]) * coef[i];
        if (val >= 10) val -= 9;
        total += val;
      }
      final check = (10 - (total % 10)) % 10;
      if (check != int.parse(numClean[9])) {
        return 'Dígito verificador de Cédula inválido.';
      }
    } else if (idType == '04') {
      if (!RegExp(r'^\d{13}$').hasMatch(numClean) || !numClean.endsWith('001')) {
        return 'El RUC ecuatoriano debe tener 13 dígitos y terminar en 001.';
      }
    } else {
      if (numClean.length < 5) {
        return 'El número de identificación o pasaporte debe tener al menos 5 caracteres.';
      }
    }
  }
  final e = email.trim();
  if (e.isEmpty || !e.contains('@') || !e.contains('.')) {
    return 'Ingresa un correo electrónico válido para tu factura.';
  }
  return null;
}

Future<void> showNuveiCheckoutSheet(
  BuildContext context, {
  required String orderType, // 'subscription' | 'plan_upgrade' | 'credit_pack'
  required String itemLabel,
  required double baseAmount,
  int? planId,
  int? packId,
  String upgradeTiming = 'now',
  required VoidCallback onSuccess,
}) async {
  List<dynamic> cards = [];
  Map<String, dynamic> config = {};
  Map<String, dynamic> billing = {};
  try {
    final results = await Future.wait([
      ProfileService.getSavedCards().catchError((_) => <dynamic>[]),
      ProfileService.getNuveiConfig().catchError((_) => <String, dynamic>{}),
      ProfileService.getBillingInfo().catchError((_) => <String, dynamic>{}),
    ]);
    cards = List<dynamic>.from(results[0] as List<dynamic>);
    config = results[1] as Map<String, dynamic>;
    billing = results[2] as Map<String, dynamic>;
  } catch (_) {}

  if (!context.mounted) return;
  final isStaging = (config['environment']?.toString() ?? 'staging') == 'staging';
  final taxable = baseAmount;
  final iva = taxable * 0.15;
  final total = taxable + iva;

  int? selectedCardId = cards.isNotEmpty ? int.tryParse('${cards.first['id']}') : null;
  bool processing = false;
  String? pendingDevRef;
  String? linkUrl;
  String? errorMsg;

  String idType = (billing['id_type']?.toString().isNotEmpty == true)
      ? billing['id_type'].toString()
      : '05';
  final idNumberCtrl = TextEditingController(
    text: idType == '07' ? '9999999999999' : (billing['id_number']?.toString() ?? ''),
  );
  final legalNameCtrl = TextEditingController(
    text: idType == '07' ? 'CONSUMIDOR FINAL' : (billing['legal_name']?.toString() ?? ''),
  );
  final billingEmailCtrl = TextEditingController(text: billing['email']?.toString() ?? '');
  final billingAddressCtrl = TextEditingController(text: billing['address']?.toString() ?? '');
  final billingPhoneCtrl = TextEditingController(text: billing['phone']?.toString() ?? '');
  bool saveBilling = billing['save_for_future'] != false;

  Map<String, dynamic>? buildValidatedBilling(StateSetter setSheetState) {
    final err = _validateSriBillingInput(
      idType: idType,
      idNumber: idNumberCtrl.text,
      legalName: legalNameCtrl.text,
      email: billingEmailCtrl.text,
    );
    if (err != null) {
      setSheetState(() => errorMsg = err);
      return null;
    }
    return {
      'id_type': idType,
      'id_number': idType == '07' ? '9999999999999' : idNumberCtrl.text.trim(),
      'legal_name': idType == '07' ? 'CONSUMIDOR FINAL' : legalNameCtrl.text.trim(),
      'email': billingEmailCtrl.text.trim(),
      'address': billingAddressCtrl.text.trim().isEmpty ? 'Ecuador' : billingAddressCtrl.text.trim(),
      'phone': billingPhoneCtrl.text.trim(),
      'save_for_future': saveBilling,
    };
  }

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return _sheetShell(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nuvei • Paymentez',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isStaging ? AppColors.accentGoldLight : AppColors.forestSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isStaging ? 'NUVEI PRUEBAS' : 'PAGO SEGURO',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: isStaging ? AppColors.accentGold : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(itemLabel, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
                      const SizedBox(height: 6),
                      _receiptLine('Subtotal Gravable', '\$${taxable.toStringAsFixed(2)} USD'),
                      _receiptLine('IVA Ecuador (15%)', '\$${iva.toStringAsFixed(2)} USD'),
                      const Divider(height: 12),
                      _receiptLine('Total a Pagar', '\$${total.toStringAsFixed(2)} USD', bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Datos de Facturación (SRI Ecuador)',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: idType,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de Identificación',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: '05', child: Text('05 • Cédula')),
                          DropdownMenuItem(value: '04', child: Text('04 • RUC')),
                          DropdownMenuItem(value: '06', child: Text('06 • Pasaporte')),
                          DropdownMenuItem(value: '07', child: Text('07 • Consumidor Final')),
                          DropdownMenuItem(value: '08', child: Text('08 • Exterior')),
                        ],
                        onChanged: (val) {
                          if (val == null) return;
                          setSheetState(() {
                            idType = val;
                            if (val == '07') {
                              idNumberCtrl.text = '9999999999999';
                              legalNameCtrl.text = 'CONSUMIDOR FINAL';
                            } else if (idNumberCtrl.text == '9999999999999') {
                              idNumberCtrl.clear();
                              legalNameCtrl.clear();
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: idNumberCtrl,
                        enabled: idType != '07',
                        keyboardType: idType == '04' || idType == '05'
                            ? TextInputType.number
                            : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: 'Número de Identificación *',
                          hintText: idType == '04'
                              ? 'Ej: 0991234567001 (13 dígitos RUC)'
                              : idType == '05'
                                  ? 'Ej: 0912345678 (10 dígitos Cédula)'
                                  : 'Ej: Pasaporte o ID fiscal',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: legalNameCtrl,
                        enabled: idType != '07',
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo / Razón Social *',
                          hintText: 'Ej: María Mora / Empresa S.A.',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: billingEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Correo de Facturación *',
                          hintText: 'Ej: facturacion@correo.ec',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: billingAddressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Dirección (opcional)',
                          hintText: 'Ej: Av. Amazonas y República',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: billingPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono (opcional)',
                          hintText: 'Ej: 0991234567',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          isDense: true,
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: saveBilling,
                        onChanged: (v) => setSheetState(() => saveBilling = v ?? true),
                        title: const Text(
                          '¿Guardar datos de facturación para próximas compras?',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tarjeta de Pago (Tokenizada)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    TextButton.icon(
                      onPressed: processing
                          ? null
                          : () async {
                              final added = await showNuveiAddCardSheet(ctx);
                              if (added != null) {
                                final refreshed = await ProfileService.getSavedCards().catchError((_) => cards);
                                setSheetState(() {
                                  cards = refreshed;
                                  selectedCardId = int.tryParse('${added['id']}');
                                  errorMsg = null;
                                });
                              }
                            },
                      icon: const Icon(Icons.add_card_rounded, size: 16),
                      label: const Text('+ Agregar tarjeta', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                if (cards.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'Toca "+ Agregar tarjeta" para registrar tu Visa, MasterCard, Amex, Diners, Discover o Alia de forma segura con Nuvei.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...cards.map((c) {
                    final cid = int.tryParse('${c['id']}') ?? 0;
                    final isSel = cid == selectedCardId;
                    final brand = (c['brand'] ?? 'TARJETA').toString().toUpperCase();
                    final last4 = (c['last4'] ?? '****').toString();
                    final exp = '${(c['expiry_month'] ?? '').toString().padLeft(2, '0')}/${c['expiry_year'] ?? ''}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => setSheetState(() => selectedCardId = cid),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.forestSoft : AppColors.surface,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: isSel ? AppColors.primary : AppColors.border, width: isSel ? 1.6 : 1),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                size: 19,
                                color: isSel ? AppColors.primary : AppColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '$brand •••• $last4  (Vence $exp)',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(errorMsg!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.error)),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: (processing || selectedCardId == null)
                      ? null
                      : () async {
                          final validBilling = buildValidatedBilling(setSheetState);
                          if (validBilling == null) return;
                          setSheetState(() {
                            processing = true;
                            errorMsg = null;
                          });
                          try {
                            Map<String, dynamic> res;
                            if (orderType == 'subscription') {
                              res = await ProfileService.nuveiSubscribe(
                                planId: planId!,
                                savedCardId: selectedCardId,
                                billingInfo: validBilling,
                              );
                            } else if (orderType == 'plan_upgrade') {
                              res = await ProfileService.nuveiUpgradePlan(
                                planId: planId!,
                                timing: upgradeTiming,
                                savedCardId: selectedCardId,
                                billingInfo: validBilling,
                              );
                            } else {
                              res = await ProfileService.nuveiBuyCredits(
                                packId: packId!,
                                savedCardId: selectedCardId,
                                billingInfo: validBilling,
                              );
                            }

                            if (res['requires_verify'] == true && ctx.mounted) {
                              final verified = await _showNuveiVerifyOtpDialog(
                                ctx,
                                transactionId: '${res['transaction_id'] ?? ''}',
                                verifyType: '${res['verify_type'] ?? 'BY_OTP'}',
                              );
                              if (verified == null) {
                                setSheetState(() => processing = false);
                                return;
                              }
                              res = verified;
                            }

                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              await _showNuveiReceiptSheet(ctx, receipt: res, itemLabel: itemLabel);
                            }
                            onSuccess();
                          } catch (e) {
                            setSheetState(() {
                              processing = false;
                              errorMsg = e.toString().replaceAll('Exception: ', '');
                            });
                          }
                        },
                  child: processing
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text('Pagar \$${total.toStringAsFixed(2)} USD con Tarjeta'),
                ),
                const SizedBox(height: 8),
                if (pendingDevRef == null)
                  OutlinedButton.icon(
                    onPressed: processing
                        ? null
                        : () async {
                            final validBilling = buildValidatedBilling(setSheetState);
                            if (validBilling == null) return;
                            setSheetState(() {
                              processing = true;
                              errorMsg = null;
                            });
                            try {
                              final res = await ProfileService.initNuveiLinkToPay(
                                orderType: orderType,
                                planId: planId,
                                packId: packId,
                                upgradeTiming: upgradeTiming,
                                billingInfo: validBilling,
                              );
                              final url = res['payment_url']?.toString() ?? '';
                              setSheetState(() {
                                processing = false;
                                pendingDevRef = res['dev_reference']?.toString();
                                linkUrl = url;
                              });
                              if (url.isNotEmpty) {
                                await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                              }
                            } catch (e) {
                              setSheetState(() {
                                processing = false;
                                errorMsg = e.toString().replaceAll('Exception: ', '');
                              });
                            }
                          },
                    icon: const Icon(Icons.open_in_browser_rounded, size: 17),
                    label: const Text('Pagar con Link de Checkout Nuvei (3DS)'),
                  )
                else ...[
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.forestSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Checkout Nuvei abierto (Ref: $pendingDevRef)',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  if (linkUrl != null) {
                                    launchUrl(Uri.parse(linkUrl!), mode: LaunchMode.externalApplication);
                                  }
                                },
                                child: const Text('Reabrir enlace', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  final st = await ProfileService.getTransactionStatus(pendingDevRef!);
                                  if (!ctx.mounted) return;
                                  if (st['status'] == 'success') {
                                    Navigator.pop(ctx);
                                    await _showNuveiReceiptSheet(ctx, receipt: st, itemLabel: itemLabel);
                                    onSuccess();
                                  } else {
                                    setSheetState(() {
                                      errorMsg = 'Estado del pago: ${st['status']}. Completa el checkout en Nuvei primero.';
                                    });
                                  }
                                },
                                child: const Text('Verificar pago', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
