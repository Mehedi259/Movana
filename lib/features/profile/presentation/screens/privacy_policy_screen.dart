import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Política de Privacidad',
          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text(
            'POLÍTICA DE PRIVACIDAD Y PROTECCIÓN DE DATOS – MOVANA.EC',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          SizedBox(height: 4),
          Text(
            'Última actualización: 30 de octubre de 2026',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          SizedBox(height: 10),
          Text(
            'En Movana, la privacidad y la protección de los datos personales de nuestros usuarios son fundamentales. El presente documento describe el tratamiento que damos a su información conforme a la Ley Orgánica de Protección de Datos Personales (LOPDP) y su Reglamento en la República del Ecuador.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.5),
          ),
          SizedBox(height: 16),
          _ExpandableSection(
            title: '1. Responsable del Tratamiento de Datos',
            content: '''• Razón Social: MOVANA GROUP S.A.
• RUC: 1792769507001
• Representante Legal / Fundador: Marco Aurelio Vinueza Suarez
• Sitio web: https://movana.ec
• Correo de atención y privacidad: privacidad@movana.ec / contacto@movana.ec''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '2. Datos Personales que Recopilamos',
            content: '''• Datos de registro e identificación: Nombres y apellidos completos, cédula/pasaporte, fecha de nacimiento y correo electrónico.
• Datos tributarios y de contacto: RUC (de requerir factura SRI), dirección domiciliaria y número de teléfono celular / WhatsApp.
• Datos de uso e interacción en la app: Historial de clases reservadas, estudios aliados visitados, créditos consumidos, rollover mensual y calificaciones.
• Datos técnicos y de navegación: Dirección IP, identificadores únicos del dispositivo, modelo del equipo, sistema operativo y ubicación geográfica aproximada.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '3. Tratamiento de Datos Financieros y Canales de Pago',
            content: '''Movana Group S.A. no recopila ni almacena información bancaria sensible, números completos de tarjetas de crédito o débito, fechas de expiración ni códigos CVV.

• Pagos vía web y app (Nuvei Ecuador / Paymentez): Procesados directamente a través de pasarelas certificadas bajo el estándar internacional PCI-DSS.
• Pagos móviles: Gestionados íntegramente por Apple Inc. (Apple App Store) o Google LLC (Google Play Store).
• Exclusión de transferencias: No solicitamos ni almacenamos comprobantes bancarios físicos ni números de cuenta bancaria.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '4. Finalidades del Tratamiento',
            content: '''1. Gestión de la relación contractual (cuenta, créditos, reservas, ingreso a estudios).
2. Cumplimiento legal y tributario (emisión de facturas electrónicas autorizadas por el SRI).
3. Comunicación operativa (confirmaciones de reserva, recibos y avisos urgentes).
4. Comunicaciones comerciales (previa autorización del usuario).
5. Seguridad y prevención de fraudes.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '5. Transferencia y Comunicación de Datos a Terceros',
            content: '''Movana Group S.A. no vende, alquila ni comercializa sus datos personales. Sus datos únicamente se comparten con los Estudios Aliados (para validar su acceso en recepción) y proveedores de infraestructura técnica sujetos a estricta confidencialidad.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '6. Seguridad y Conservación de la Información',
            content: '''Implementamos cifrado SSL/TLS y controles de acceso. Los registros transaccionales y comprobantes tributarios se conservarán durante el período legal fijado por la legislación tributaria ecuatoriana (al menos 7 años).''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '7. Derechos del Titular (Derechos LOPDP)',
            content: '''Usted puede ejercer sus derechos de Acceso, Rectificación, Actualización, Eliminación, Oposición y Portabilidad escribiendo a privacidad@movana.ec o directamente desde Configuración → Seguridad en la aplicación.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '8. Cambios en la Política de Privacidad',
            content: '''Movana Group S.A. se reserva el derecho de actualizar esta política para reflejar novedades en el servicio o cambios normativos en la República del Ecuador.''',
          ),
        ],
      ),
    );
  }
}

class _ExpandableSection extends StatefulWidget {
  final String title;
  final String content;

  const _ExpandableSection({
    required this.title,
    required this.content,
  });

  @override
  State<_ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<_ExpandableSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                widget.content,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
