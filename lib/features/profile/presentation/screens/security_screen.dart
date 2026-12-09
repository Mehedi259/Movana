import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../services/profile_service.dart';

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Seguridad'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _MenuItem(
            title: 'Cambiar contraseña',
            icon: Icons.chevron_right,
            iconColor: AppColors.textSecondary,
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.changePassword);
            },
          ),
          const SizedBox(height: 12),
          _MenuItem(
            title: 'Eliminar cuenta',
            icon: Icons.delete_outline,
            iconColor: AppColors.error,
            textColor: AppColors.error,
            onTap: () {
              _showDeleteAccountDialog(context);
            },
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    bool isDeleting = false;
    showDialog(
      context: context,
      barrierDismissible: !isDeleting,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (dlgCtx, setDlgState) => Dialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 34,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '¿Eliminar tu cuenta?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Esta acción elimina permanentemente tu perfil de Movana, cancela renovaciones activas de membresía y anula los créditos restantes.\n\nNota: Conforme a la normativa tributaria del SRI en Ecuador, los comprobantes electrónicos emitidos se conservan anonimizados durante 7 años.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: isDeleting ? null : () => Navigator.pop(dlgCtx),
                    child: const Text('Conservar mi cuenta'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isDeleting
                        ? null
                        : () async {
                            setDlgState(() => isDeleting = true);
                            try {
                              await ProfileService.deleteAccount();
                              if (dlgCtx.mounted) Navigator.pop(dlgCtx);
                              if (context.mounted) {
                                await showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (byeCtx) => AlertDialog(
                                    backgroundColor: AppColors.background,
                                    title: const Text(
                                      'Cuenta eliminada',
                                      style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                                    ),
                                    content: const Text(
                                      'Lamentamos verte partir. Esperamos que hayas disfrutado todas las experiencias reservadas en Movana.',
                                      style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.45),
                                    ),
                                    actions: [
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(byeCtx),
                                        child: const Text('Continuar'),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              if (context.mounted) {
                                Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
                              }
                            } catch (e) {
                              setDlgState(() => isDeleting = false);
                              if (dlgCtx.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: isDeleting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Eliminar mi cuenta'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? iconColor;
  final Color? textColor;
  final VoidCallback onTap;

  const _MenuItem({
    required this.title,
    required this.icon,
    this.iconColor,
    this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
        trailing: Icon(icon, color: iconColor),
        onTap: onTap,
      ),
    );
  }
}
