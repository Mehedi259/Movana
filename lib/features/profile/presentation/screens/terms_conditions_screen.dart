import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Términos y Condiciones',
          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Text(
            'TÉRMINOS Y CONDICIONES GENERALES DE USO Y CONTRATACIÓN – MOVANA.EC',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          SizedBox(height: 4),
          Text(
            'Última actualización: 30 de octubre de 2026',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          SizedBox(height: 10),
          Text(
            'La Plataforma web Movana.ec y sus aplicaciones móviles oficiales, los cobros, la facturación y la prestación operativa de los servicios son administrados y comercializados por MOVANA GROUP S.A. (RUC: 1792769507001), compañía legalmente constituida en la República del Ecuador, representada por su Gerente General y Fundador, Marco Aurelio Vinueza Suarez.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.5),
          ),
          SizedBox(height: 16),
          _ExpandableSection(
            title: '1. Naturaleza del Servicio (Plataforma de Intermediación)',
            content: '''Movana es una plataforma tecnológica que conecta a usuarios con centros deportivos, gimnasios, academias, centros de bienestar, recuperación, spa, entrenadores e instructores independientes ("Aliados Movana").

• Intermediario tecnológico: Movana Group S.A. actúa estrictamente como intermediario y facilitador tecnológico. No es un gimnasio, club deportivo ni centro de acondicionamiento físico.
• Prestación del servicio final: Cada experiencia, sesión o servicio deportivo reservado es ejecutado bajo la total y exclusiva responsabilidad del Aliado elegido por el usuario.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '2. Cuenta de Usuario y Elegibilidad',
            content: '''• Uso personal e intransferible: La cuenta es individual. Queda prohibido revender, ceder o transferir cupos, reservas o créditos a terceros.
• Capacidad legal: El usuario declara tener al menos dieciocho (18) años de edad y plena capacidad jurídica para contratar en la República del Ecuador.
• Responsabilidad de credenciales: El usuario es el único responsable de la seguridad y confidencialidad de su contraseña.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '3. Sistema de Créditos y Política de Rollover (hasta 70%)',
            content: '''• Valor de las reservas: El costo en créditos por experiencia varía según el Aliado, disciplina, equipamiento, horario y demanda.
• Naturaleza jurídica: Los créditos son fichas digitales de acceso interno a la Plataforma. Carecen de valor monetario fuera de Movana.ec y no son reembolsables en dinero.
• Política de Rollover: Al término de cada ciclo mensual, el usuario activo podrá acumular hasta un máximo del 70% de los créditos del plan de ese mes hacia el ciclo inmediato posterior, siempre que su suscripción se renueve de forma continua.
• Pérdida por cancelación: Al pausar o cancelar la suscripción mensual, los créditos remanentes expiran definitivamente al finalizar el período prepagado.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '4. Canales Exclusivos de Pago y Facturación SRI',
            content: '''Movana no acepta transferencias bancarias manuales, depósitos en ventanilla ni dinero en efectivo.

• Pasarelas electrónicas certificadas PCI-DSS (Nuvei Ecuador / Paymentez) para tarjetas de crédito y débito, y compras In-App en iOS / Android.
• Facturación legal: Toda transacción será facturada por MOVANA GROUP S.A. (RUC: 1792769507001) emitiendo el comprobante electrónico válido conforme a las resoluciones del Servicio de Rentas Internas (SRI) del Ecuador (Base USD + 15% IVA).''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '5. Reservas, Cancelaciones y Penalidades',
            content: '''• Gestión centralizada: Todas las reservas, cambios o cancelaciones deben realizarse únicamente a través de Movana.
• Ventana de cancelación anticipada: Cancelar con al menos 12 horas de anticipación reembolsa el 100% de los créditos de forma inmediata.
• Inasistencias (No-Show) y cancelación tardía: Cancelar fuera de la ventana o no asistir debita los créditos reservados.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '6. Deslinde de Responsabilidad y Exención Médica',
            content: '''• La actividad física involucra riesgos intrínsecos de lesiones corporales. Es responsabilidad exclusiva del usuario consultar con su médico antes de entrenar.
• Ni Movana Group S.A. ni Marco Aurelio Vinueza Suarez serán responsables por accidentes, lesiones o pérdidas ocurridas dentro de las instalaciones de los Aliados Movana.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '7. Reglas de Conducta y Cancelación de Membresías',
            content: '''• En los establecimientos de los Aliados Movana, el usuario se obliga a respetar horarios, normas de higiene y tratar con respeto a instructores y miembros.
• El usuario puede cancelar su membresía web desde su perfil antes de la fecha de corte sin penalidades.''',
          ),
          SizedBox(height: 12),
          _ExpandableSection(
            title: '8. Propiedad Intelectual, Legislación y Contacto',
            content: '''• La marca Movana, logotipos, diseños y el dominio Movana.ec son propiedad exclusiva de Marco Aurelio Vinueza Suarez, licenciados a MOVANA GROUP S.A.
• Legislación Aplicable: República del Ecuador.
• Razón Social: MOVANA GROUP S.A. (RUC: 1792769507001)
• Representante Legal: Marco Aurelio Vinueza Suarez
• Sitio Web: https://movana.ec
• Soporte y Facturación: contacto@movana.ec / admin@movana.ec''',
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
