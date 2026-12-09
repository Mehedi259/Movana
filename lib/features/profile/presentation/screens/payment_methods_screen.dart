import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../services/profile_service.dart';

Future<Map<String, dynamic>?> showNuveiAddCardSheet(BuildContext context) async {
  final config = await ProfileService.getNuveiConfig();
  if (!context.mounted) return null;

  final isStaging = (config['environment']?.toString() ?? 'staging') == 'staging';
  final numberCtrl = TextEditingController();
  final holderCtrl = TextEditingController();
  final expCtrl = TextEditingController();
  final cvcCtrl = TextEditingController();
  bool isDefault = true;
  bool submitting = false;
  String? errorMsg;

  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Agregar tarjeta • Nuvei',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isStaging ? AppColors.accentGoldLight : AppColors.forestSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isStaging ? 'PRUEBAS' : 'SEGURO PCI',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isStaging ? AppColors.accentGold : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Los datos de tu tarjeta se tokenizan de forma segura con Nuvei/Paymentez. Movana nunca almacena tu número completo ni CVV.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
                      ),
                      if (isStaging) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _testChip('Tarjeta prueba OK (4111)', () {
                              numberCtrl.text = '4111111111111111';
                              holderCtrl.text = 'Marco Vinueza';
                              expCtrl.text = '11/27';
                              cvcCtrl.text = '634';
                              setSheetState(() => errorMsg = null);
                            }),
                            _testChip('Tarjeta rechazada (4242)', () {
                              numberCtrl.text = '4242424242424242';
                              holderCtrl.text = 'Marco Vinueza';
                              expCtrl.text = '11/27';
                              cvcCtrl.text = '634';
                              setSheetState(() => errorMsg = null);
                            }),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: numberCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Número de tarjeta',
                          hintText: '4111 1111 1111 1111',
                          prefixIcon: Icon(Icons.credit_card_rounded, color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: holderCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del titular',
                          hintText: 'Nombre completo en la tarjeta',
                          prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: expCtrl,
                              keyboardType: TextInputType.datetime,
                              decoration: const InputDecoration(
                                labelText: 'Vencimiento (MM/AA)',
                                hintText: '11/27',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: cvcCtrl,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'CVV',
                                hintText: '634',
                              ),
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: isDefault,
                        activeColor: AppColors.primary,
                        title: const Text(
                          'Definir como método de pago predeterminado',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
                        ),
                        onChanged: (v) => setSheetState(() => isDefault = v ?? true),
                      ),
                      if (errorMsg != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(errorMsg!, style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                final rawNum = numberCtrl.text.replaceAll(RegExp(r'\D'), '');
                                final holder = holderCtrl.text.trim();
                                final expParts = expCtrl.text.trim().split('/');
                                final cvc = cvcCtrl.text.trim();
                                if (rawNum.length < 13 || holder.isEmpty || expParts.length != 2 || cvc.length < 3) {
                                  setSheetState(() => errorMsg = 'Ingresa un número de tarjeta, titular, MM/AA y CVV válidos.');
                                  return;
                                }
                                final expM = int.tryParse(expParts[0]) ?? 0;
                                final expY = int.tryParse(expParts[1]) ?? 0;
                                if (expM < 1 || expM > 12 || expY <= 0) {
                                  setSheetState(() => errorMsg = 'Fecha de vencimiento inválida (usa MM/AA).');
                                  return;
                                }

                                setSheetState(() {
                                  submitting = true;
                                  errorMsg = null;
                                });
                                try {
                                  final card = await ProfileService.addCardDirect(
                                    number: rawNum,
                                    holderName: holder,
                                    expiryMonth: expM,
                                    expiryYear: expY < 100 ? 2000 + expY : expY,
                                    cvc: cvc,
                                    isDefault: isDefault,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx, card);
                                } catch (e) {
                                  setSheetState(() {
                                    submitting = false;
                                    errorMsg = e.toString().replaceAll('Exception: ', '');
                                  });
                                }
                              },
                        child: submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Guardar tarjeta de forma segura'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _testChip(String label, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.forestSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
    ),
  );
}

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  bool _isLoading = true;
  List<dynamic> _cards = [];

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final cards = await ProfileService.getSavedCards();
      if (!mounted) return;
      setState(() {
        _cards = cards;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _deleteCard(String token) async {
    try {
      await ProfileService.deleteSavedCard(token);
      await _loadCards();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tarjeta eliminada de tu billetera Nuvei.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tarjetas guardadas • Nuvei'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          final added = await showNuveiAddCardSheet(context);
          if (added != null) {
            await _loadCards();
          }
        },
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Agregar tarjeta'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadCards,
              child: _cards.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 40),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.credit_card_off_rounded, size: 46, color: AppColors.primary),
                              const SizedBox(height: 12),
                              const Text(
                                'Aún no tienes tarjetas guardadas',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Agrega una tarjeta Visa, MasterCard, American Express, Diners, Discover o Alia protegida mediante Nuvei Ecuador.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () async {
                                  final added = await showNuveiAddCardSheet(context);
                                  if (added != null) await _loadCards();
                                },
                                child: const Text('+ Agregar tarjeta con Nuvei'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                      itemCount: _cards.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final c = _cards[idx] as Map<String, dynamic>;
                        final brand = (c['brand'] ?? 'CARD').toString().toUpperCase();
                        final last4 = (c['last4'] ?? '****').toString();
                        final expM = (c['expiry_month'] ?? '').toString().padLeft(2, '0');
                        final expY = (c['expiry_year'] ?? '').toString();
                        final isDef = c['is_default'] == true;
                        final token = (c['token'] ?? '').toString();

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: isDef ? AppColors.primary : AppColors.border, width: isDef ? 1.5 : 1),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.forestSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    brand,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '•••• •••• •••• $last4',
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                    Text(
                                      'Vence $expM/$expY${isDef ? '  •  Predeterminada' : ''}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                onPressed: () => _deleteCard(token),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

