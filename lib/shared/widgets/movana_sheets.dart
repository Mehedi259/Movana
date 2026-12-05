import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/shared_prefs_helper.dart';
import '../../features/profile/presentation/screens/payment_methods_screen.dart';
import '../../features/profile/services/profile_service.dart';
import '../../features/reservation/services/booking_service.dart';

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
}

const List<MovanaCity> ecuadorCities = [
  MovanaCity(name: 'Quito', fullLabel: 'Quito, Ecuador', lat: -0.180653, lng: -78.467838),
  MovanaCity(name: 'Guayaquil', fullLabel: 'Guayaquil, Ecuador', lat: -2.170998, lng: -79.922359),
  MovanaCity(name: 'Cuenca', fullLabel: 'Cuenca, Ecuador', lat: -2.900129, lng: -79.005896),
];

MovanaCity matchEcuadorCity(String? raw) {
  final lower = (raw ?? '').toLowerCase();
  for (final c in ecuadorCities) {
    if (lower.contains(c.name.toLowerCase())) return c;
  }
  return ecuadorCities.first;
}

Widget _sheetShell({required Widget child}) {
  return Builder(
    builder: (context) {
      final bottomInset = MediaQuery.of(context).viewInsets.bottom;
      final maxHeight = MediaQuery.of(context).size.height * 0.90;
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    child,
                  ],
                ),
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
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _sheetShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select City in Ecuador',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Discover verified studios and experiences in your city.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            ...ecuadorCities.map((city) {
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
  final planName = planObj?['name']?.toString() ?? 'your plan';
  final planMonthly = int.tryParse('${planObj?['credits_per_month'] ?? 0}') ?? 0;
  final rolloverCap = int.tryParse('${creditStatus['rollover_cap'] ?? (planMonthly * 0.7).round()}') ??
      (planMonthly * 0.7).round();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return _sheetShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Credit Wallet & Rollover',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.forestSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.successLight),
                  ),
                  child: Text(
                    '$total Total Credits',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'At monthly renewal, you carry over up to 70% of your unused plan credits${rolloverCap > 0 ? ' (up to $rolloverCap credits on $planName)' : ''} into your next active billing cycle.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 14),
            const Text(
              'Automatic Credit Usage Order:',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            _WalletLayerTile(
              badge: 'USED 1ST • ROLLOVER',
              title: 'From Last Month (70% Cap)',
              credits: rollover,
            ),
            _WalletLayerTile(
              badge: 'USED 2ND • MONTHLY PLAN',
              title: planName,
              credits: planCr,
            ),
            _WalletLayerTile(
              badge: 'USED 3RD • ADD-ON PACKS',
              title: 'Extra Top-Ups (0% Expiry)',
              credits: topup,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                onAddCredits();
              },
              child: const Text('+ Add Extra Credits'),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Extra Credits',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 3),
                const Text(
                  'One-time credit top-ups (0% expiration) • Base USD + 15% Ecuador IVA',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                if (!hasActiveSub) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.accentGoldLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.35)),
                    ),
                    child: const Text(
                      'Active membership required to purchase extra credit packs. Subscribe first to unlock top-ups.',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ...List.generate(packs.length, (idx) {
                  final p = packs[idx];
                  final pBase = double.tryParse('${p['price'] ?? 0}') ?? 0;
                  final pTotal = pBase * 1.15;
                  final isSel = idx == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => setSheetState(() => selectedIndex = idx),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                    'Never expires',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Paymentez • Nuvei Checkout',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ECUADOR SRI 15% IVA',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Color(0xFF38BDF8)),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${sel['name']} ($cr cr.) Base', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          Text('\$${base.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('IVA Ecuador (15%)', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          Text('\$${iva.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 6),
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
                const SizedBox(height: 12),
                ElevatedButton(
                  style: hasActiveSub
                      ? null
                      : ElevatedButton.styleFrom(
                          backgroundColor: AppColors.border,
                          foregroundColor: AppColors.textMuted,
                        ),
                  onPressed: hasActiveSub
                      ? () async {
                          final packId = int.tryParse('${sel['id']}') ?? 1;
                          Navigator.pop(ctx);
                          await showNuveiCheckoutSheet(
                            context,
                            orderType: 'credit_pack',
                            itemLabel: '${sel['name']} (+$cr Credits)',
                            baseAmount: base,
                            packId: packId,
                            onSuccess: onSuccess,
                          );
                        }
                      : null,
                  child: Text(
                    hasActiveSub
                        ? 'Continue to Nuvei Pay (\$${finalPrice.toStringAsFixed(2)})'
                        : 'Subscribe First to Purchase Credits',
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
              ? 'Subscriptions'
              : (allowAllAndDowngrade ? 'Manage Subscription' : 'Upgrade Plan');

          return _sheetShell(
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
                      ? 'Current plan: ${curPlan['name']} ($curCredits cr • \$${(curPrice * 1.15).toStringAsFixed(2)}/mo incl. IVA)'
                      : 'Choose a monthly credit membership (Base USD + 15% IVA)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                      'You are already on the highest monthly plan (Pro). Add extra credits anytime below.',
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
                                '\$${(pBase * 1.15).toStringAsFixed(2)}/mo',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primaryMid),
                              ),
                              Text(
                                isLower ? 'Downgrade • Base \$${pBase.toStringAsFixed(2)}' : 'Base \$${pBase.toStringAsFixed(2)} + IVA',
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
                    'When should this change apply?',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  _TimingOptionCard(
                    selected: timing == 'now',
                    title: isUpgrade ? '⚡ Upgrade today' : '⚡ Apply change today',
                    subtitle: isUpgrade
                        ? 'Pay \$${diffFinal.toStringAsFixed(2)} difference now and unlock +$diffCr credits immediately.'
                        : 'Switch to ${target['name']} immediately with no extra charge today.',
                    onTap: () => setSheetState(() => timing = 'now'),
                  ),
                  const SizedBox(height: 8),
                  _TimingOptionCard(
                    selected: timing == 'next',
                    title: '🗓️ Adjust subscription on my next renewal',
                    subtitle: 'No change today. Bills \$${(targetPrice * 1.15).toStringAsFixed(2)} on your next renewal.',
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
                                            ? 'Scheduled ${target['name']} for your next renewal!'
                                            : 'Plan updated immediately to ${target['name']}!',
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
                                  ? '${target['name']} Monthly Plan'
                                  : 'Upgrade to ${target['name']} Plan',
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
                                ? (hasPrev ? 'Resubscribe to ${target['name']}' : 'Pay & Subscribe to ${target['name']}')
                                : (timing == 'next'
                                    ? 'Schedule ${target['name']} for Next Renewal'
                                    : (isUpgrade
                                        ? 'Pay \$${diffFinal.toStringAsFixed(2)} & Upgrade Now'
                                        : 'Switch to ${target['name']} Today')),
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
                    label: const Text('Add Extra Credits Instead'),
                  ),
                ],
                if (curPlan != null && allowAllAndDowngrade) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.error),
                    onPressed: submitting
                        ? null
                        : () async {
                            final confirm = await showDialog<bool>(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Cancel Subscription?'),
                                content: const Text(
                                  'Auto-renewal will be disabled at the end of your current billing period. You keep access to remaining credits until renewal date.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx, false),
                                    child: const Text('Keep Subscription'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                    onPressed: () => Navigator.pop(dCtx, true),
                                    child: const Text('Confirm Cancel'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm != true) return;
                            setSheetState(() => submitting = true);
                            try {
                              await ProfileService.cancelSubscription();
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('Subscription cancelled at period end.')),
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
                          },
                    child: const Text(
                      'Cancel Subscription',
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
                '🎉 FOUNDING MEMBER PERK',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Initial Referral Program',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            const Text(
              'As one of our first members, invite friends or family within your first 90 days and earn +10 credits on your next paid subscription per friend who subscribes.',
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
                        'Your Personal Code',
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
                        SnackBar(content: Text('Referral code $code copied!')),
                      );
                    },
                    child: const Text('Copy Code'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final text = Uri.encodeComponent(
                  "Come join me on Movana! Sign up with my invite code $code to book your first experience and see what I'm up to.\n\n📲 Get the app: https://movana.ec/#download\n🌐 Learn more: https://movana.ec",
                );
                final uri = Uri.parse('https://wa.me/?text=$text');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Refer someone via WhatsApp'),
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
  required String dateLabel,
  required String timeStr,
  required VoidCallback onBooked,
  required VoidCallback onNeedCredits,
}) async {
  final cost = double.tryParse('${cls['price'] ?? 0}')?.round() ?? 0;
  final classId = int.tryParse('${cls['id'] ?? 0}') ?? 0;
  final hasEnough = totalCredits >= cost;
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
                  'Confirm Experience Booking',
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
                        cls['name']?.toString() ?? 'Experience',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 6),
                      Text('🏢 Partner: $studioName ($studioAddress)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 3),
                      Text('👤 Specialist: ${cls['instructor_name'] ?? 'Studio Staff'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 3),
                      Text('📅 $dateLabel at $timeStr', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      const SizedBox(height: 3),
                      Text('⚡ Cost: $cost credits (Wallet balance: $totalCredits cr)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '✓ Instant check-in pass created and synced to Partner Dashboard.\n✓ Free self-cancellation up to 12 hours before start time.',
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
                              await BookingService.bookClass(classId);
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('Reservation confirmed! Pass synced to Bookings.')),
                                );
                              }
                              onBooked();
                            } catch (e) {
                              setSheetState(() => booking = false);
                              final msg = e.toString().replaceAll('Exception: ', '');
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
                                if (msg.toLowerCase().contains('credit') || msg.toLowerCase().contains('subscription')) {
                                  onNeedCredits();
                                }
                              }
                            }
                          },
                    child: booking
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text('Confirm Reservation (-$cost Credits)'),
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
                      'Insufficient Credits ($totalCredits / $cost cr). Add credits or upgrade your plan to book.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onNeedCredits();
                    },
                    child: const Text('+ Add Credits / Manage Plan →'),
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
              '✓ PAYMENT APPROVED • NUVEI ECUADOR',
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
                _receiptLine('Transaction ID (DF)', '${receipt['transaction_id'] ?? 'N/A'}'),
                _receiptLine('Authorization Code', '${receipt['authorization_code'] ?? 'N/A'}'),
                _receiptLine('Reference', '${receipt['dev_reference'] ?? 'N/A'}'),
                if (receipt['taxable_amount'] != null)
                  _receiptLine('Subtotal', '\$${receipt['taxable_amount']} USD'),
                if (receipt['vat'] != null)
                  _receiptLine('IVA Ecuador (15%)', '\$${receipt['vat']} USD'),
                if (receipt['amount'] != null)
                  _receiptLine('Total Paid', '\$${receipt['amount']} USD', bold: true),
                if (receipt['card_last4'] != null && '${receipt['card_last4']}'.isNotEmpty)
                  _receiptLine('Card', '${(receipt['card_brand'] ?? 'CARD').toString().toUpperCase()} •••• ${receipt['card_last4']}'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'A bank-compliant confirmation receipt email has been sent to your registered email address.',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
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
        title: const Text('Nuvei Security Verification', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter the $verifyType verification code / amount requested by your issuing bank for transaction $transactionId:',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Verification Code / Value'),
            ),
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Text(errorText!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: verifying ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: verifying
                ? null
                : () async {
                    if (codeCtrl.text.trim().isEmpty) {
                      setDlg(() => errorText = 'Please enter verification value.');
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
                : const Text('Verify'),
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
      return 'Please enter full name or legal name for billing.';
    }
    if (idType == '05') {
      if (!RegExp(r'^\d{10}$').hasMatch(numClean)) {
        return 'Ecuador Cédula must be 10 digits.';
      }
      final prov = int.parse(numClean.substring(0, 2));
      final third = int.parse(numClean[2]);
      if ((prov < 1 || prov > 24) && prov != 30) {
        return 'Invalid Ecuador province code in Cédula.';
      }
      if (third >= 6) return 'Invalid third digit in Cédula.';
      const coef = [2, 1, 2, 1, 2, 1, 2, 1, 2];
      var total = 0;
      for (var i = 0; i < 9; i++) {
        var val = int.parse(numClean[i]) * coef[i];
        if (val >= 10) val -= 9;
        total += val;
      }
      final check = (10 - (total % 10)) % 10;
      if (check != int.parse(numClean[9])) {
        return 'Invalid Ecuador Cédula check digit.';
      }
    } else if (idType == '04') {
      if (!RegExp(r'^\d{13}$').hasMatch(numClean) || !numClean.endsWith('001')) {
        return 'Ecuador RUC must be 13 digits ending in 001.';
      }
    } else {
      if (numClean.length < 5) {
        return 'ID / Passport number must be at least 5 characters.';
      }
    }
  }
  final e = email.trim();
  if (e.isEmpty || !e.contains('@') || !e.contains('.')) {
    return 'Please enter a valid billing email.';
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Nuvei • Paymentez Checkout',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isStaging ? AppColors.accentGoldLight : AppColors.forestSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isStaging ? 'NUVEI STAGING' : 'SECURE PAY',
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
                        'Billing Information (Ecuador SRI)',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: idType,
                        decoration: const InputDecoration(
                          labelText: 'ID Type',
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
                        decoration: const InputDecoration(
                          labelText: 'ID Number (Cédula / RUC / Passport)',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: legalNameCtrl,
                        enabled: idType != '07',
                        decoration: const InputDecoration(
                          labelText: 'Full Name / Razón Social',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: billingEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Billing Email *',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: billingAddressCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Address (optional)',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: billingPhoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone (optional)',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: saveBilling,
                        onChanged: (v) => setSheetState(() => saveBilling = v ?? true),
                        title: const Text(
                          'Store billing information for future purchases?',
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
                      'Payment Card (Tokenized)',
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
                      label: const Text('+ Add Card', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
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
                      'Tap "+ Add Card" to tokenize a Visa, MasterCard, Amex, Diners, Discover, or Alia card via Nuvei.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...cards.map((c) {
                    final cid = int.tryParse('${c['id']}') ?? 0;
                    final isSel = cid == selectedCardId;
                    final brand = (c['brand'] ?? 'CARD').toString().toUpperCase();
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
                                  '$brand •••• $last4  (Exp $exp)',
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
                      : Text('Pay \$${total.toStringAsFixed(2)} USD with Saved Card'),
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
                    label: const Text('Pay via Nuvei Checkout Link (3DS)'),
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
                          'Nuvei Checkout opened (Ref: $pendingDevRef)',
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
                                child: const Text('Re-open Link', style: TextStyle(fontSize: 12)),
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
                                      errorMsg = 'Payment status: ${st['status']}. Complete checkout in Nuvei first.';
                                    });
                                  }
                                },
                                child: const Text('Verify Status', style: TextStyle(fontSize: 12)),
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
