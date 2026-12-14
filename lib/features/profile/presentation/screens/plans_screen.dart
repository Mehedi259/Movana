import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/movana_helpers.dart';
import '../../../../shared/widgets/movana_sheets.dart';
import '../../services/profile_service.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  bool _isLoading = true;
  bool _isActionLoading = false;
  List<dynamic> _plans = [];
  List<dynamic> _packs = [];
  Map<String, dynamic>? _creditStatus;
  Map<String, dynamic>? _mySubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ProfileService.getPlans().catchError((_) => <dynamic>[]),
        ProfileService.getCreditPacks().catchError((_) => <dynamic>[]),
        ProfileService.getCreditStatus().catchError((_) => <String, dynamic>{}),
        ProfileService.getMySubscription().catchError((_) => null),
      ]);

      if (mounted) {
        setState(() {
          _plans = results[0] as List<dynamic>;
          _packs = results[1] as List<dynamic>;
          _creditStatus = results[2] as Map<String, dynamic>;
          _mySubscription = results[3] as Map<String, dynamic>?;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _subscribeToPlan(Map<String, dynamic> plan) async {
    final pid = int.tryParse('${plan['id']}') ?? 1;
    final hasActive = _mySubscription != null &&
        ['active', 'free_trial'].contains(_mySubscription?['status']?.toString());
    if (hasActive) {
      await showUpgradePlanSheet(
        context,
        creditStatus: _creditStatus ?? {},
        onSuccess: _loadData,
      );
      return;
    }
    final price = double.tryParse('${plan['price'] ?? 0}') ?? 0.0;
    await showNuveiCheckoutSheet(
      context,
      orderType: 'subscription',
      itemLabel: 'Membresía mensual ${plan['name'] ?? 'Plan'}',
      baseAmount: price,
      planId: pid,
      onSuccess: _loadData,
    );
  }

  Future<void> _buyPack(Map<String, dynamic> pack, String packName) async {
    final packId = int.tryParse('${pack['id']}') ?? 1;
    final price = double.tryParse('${pack['price'] ?? 0}') ?? 0.0;
    await showNuveiCheckoutSheet(
      context,
      orderType: 'credit_pack',
      itemLabel: 'Recarga $packName',
      baseAmount: price,
      packId: packId,
      onSuccess: _loadData,
    );
  }

  Future<void> _cancelPlan() async {
    setState(() => _isActionLoading = true);
    try {
      final res = await ProfileService.cancelSubscription();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Suscripción cancelada.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(MovanaHelpers.formatError(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAvailable = (_creditStatus?['total_available'] ?? 0);
    final planCredits = (_creditStatus?['plan_credits'] ?? 0);
    final activePlan = _mySubscription?['plan'];
    final activePlanId = activePlan is Map ? activePlan['id'] : null;
    final activePlanName = activePlan is Map
        ? (activePlan['name']?.toString() ?? 'Plan activo')
        : null;
    final planTotal = activePlan is Map ? (activePlan['credits_per_month'] ?? 1) : 1;
    final double ratio = planTotal > 0 ? (planCredits / planTotal).clamp(0.0, 1.0).toDouble() : 0.0;
    final periodLabel = MovanaHelpers.subscriptionPeriodLabel(
      _creditStatus ?? {},
      subscription: _mySubscription,
    );
    final isCancelScheduled = _creditStatus?['cancel_at_period_end'] == true ||
        _mySubscription?['cancel_at_period_end'] == true;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Planes y créditos'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary,
                                AppColors.primary.withValues(alpha: 0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Saldo actual',
                                    style: TextStyle(color: Colors.white70, fontSize: 14),
                                  ),
                                  if (activePlanName != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        activePlanName.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$totalAvailable créditos',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (activePlan is Map) ...[
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Créditos del plan mensual',
                                      style: TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                    Text(
                                      '$planCredits / $planTotal',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                    minHeight: 6,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (periodLabel != null) ...[
                                  Text(
                                    periodLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                if (!isCancelScheduled)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _cancelPlan,
                                      child: const Text(
                                        'Cancelar renovación automática',
                                        style: TextStyle(
                                          color: Colors.white,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Elige tu plan',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        if (_plans.isEmpty)
                          const Text('No hay planes activos disponibles en este momento.')
                        else
                          ..._plans.map((plan) {
                            final int pid = plan['id'];
                            final bool isCurrent = pid == activePlanId;
                            final double price = double.tryParse(plan['price']?.toString() ?? '0') ?? 0;
                            final int credits = int.tryParse(plan['credits_per_month']?.toString() ?? '0') ?? 0;
                            final perCredit = credits > 0 ? (price / credits).toStringAsFixed(2) : '0.00';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _PlanCard(
                                name: (plan['name'] ?? 'PLAN').toString().toUpperCase(),
                                price: '\$${price.toStringAsFixed(0)}',
                                priceDetail: '/mes (\$$perCredit / crédito)',
                                features: [
                                  '$credits créditos al mes',
                                  if ((plan['description'] ?? '').toString().isNotEmpty)
                                    plan['description'].toString(),
                                  'Acceso a aliados Movana',
                                ],
                                buttonText: isCurrent ? 'Plan actual' : 'Seleccionar plan',
                                isRecommended: (plan['slug']?.toString() == 'pro'),
                                isCurrent: isCurrent,
                                onTap: isCurrent ? () {} : () => _subscribeToPlan(Map<String, dynamic>.from(plan as Map)),
                              ),
                            );
                          }),
                        const SizedBox(height: 24),
                        const Text(
                          'Comprar créditos extra',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        if (_packs.isEmpty)
                          const Text('No hay paquetes de créditos disponibles ahora.')
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _packs.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.45,
                            ),
                            itemBuilder: (context, idx) {
                              final pack = _packs[idx];
                              final int cr = int.tryParse(pack['credits']?.toString() ?? '0') ?? 0;
                              final double pr = double.tryParse(pack['price']?.toString() ?? '0') ?? 0;
                              final per = cr > 0 ? (pr / cr).toStringAsFixed(2) : '0.00';
                              return _CreditPackage(
                                credits: '+$cr créditos',
                                price: '\$${pr.toStringAsFixed(0)}',
                                pricePerCredit: '(\$$per / crédito)',
                                onTap: () => _buyPack(Map<String, dynamic>.from(pack as Map), '+$cr créditos'),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                if (_isActionLoading)
                  Container(
                    color: Colors.black26,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String name;
  final String price;
  final String priceDetail;
  final List<String> features;
  final String buttonText;
  final bool isRecommended;
  final bool isCurrent;
  final VoidCallback onTap;

  const _PlanCard({
    required this.name,
    required this.price,
    required this.priceDetail,
    required this.features,
    required this.buttonText,
    this.isRecommended = false,
    this.isCurrent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isCurrent ? AppColors.primary.withValues(alpha: 0.05) : AppColors.background,
        border: Border.all(
          color: isCurrent ? AppColors.primary : AppColors.divider,
          width: isCurrent ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (isRecommended)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'POPULAR',
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                price,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(width: 6),
              Text(priceDetail, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 14),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: isCurrent ? Colors.grey[300] : AppColors.primary,
                foregroundColor: isCurrent ? Colors.black87 : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreditPackage extends StatelessWidget {
  final String credits;
  final String price;
  final String pricePerCredit;
  final VoidCallback onTap;

  const _CreditPackage({
    required this.credits,
    required this.price,
    required this.pricePerCredit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              credits,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 4),
            Text(price, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(pricePerCredit, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
