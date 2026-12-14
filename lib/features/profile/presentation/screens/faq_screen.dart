import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class FAQScreen extends StatefulWidget {
  const FAQScreen({super.key});

  @override
  State<FAQScreen> createState() => _FAQScreenState();
}

class _FAQScreenState extends State<FAQScreen> {
  int? _expandedIndex;

  final List<Map<String, String>> _faqs = [
    {
      'question': '¿Cómo cancelo una reserva?',
      'answer':
          'Puedes cancelar tu reserva desde la pestaña "Reservas". Abre tu próxima sesión y toca "Cancelar". Si cancelas dentro del plazo permitido (más de 12 horas antes), tus créditos volverán automáticamente a tu billetera.',
    },
    {
      'question': '¿Cómo funcionan los créditos?',
      'answer':
          'Los créditos se usan para reservar experiencias en distintos aliados Movana. Cada experiencia requiere un número específico de créditos según horario, aliado y demanda. Puedes obtener créditos mediante un plan mensual o recargas extra.',
    },
    {
      'question': '¿Puedo acumular mis créditos no usados?',
      'answer':
          'Los créditos del plan mensual están disponibles durante tu ciclo de facturación vigente, mientras que los créditos extra o por referidos pueden mantenerse disponibles según tu plan activo.',
    },
    {
      'question': '¿Cuál es la política de cancelación tardía?',
      'answer':
          'Si cancelas una sesión dentro de las 12 horas previas al inicio o no asistes, los créditos utilizados podrían no reembolsarse según la política del aliado.',
    },
    {
      'question': '¿Están seguros mis datos personales?',
      'answer':
          'Sí. Tus datos personales están protegidos conforme a la Ley Orgánica de Protección de Datos Personales (LOPDP) de Ecuador, y los pagos se procesan de forma segura y tokenizada mediante Nuvei.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Preguntas frecuentes'),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _faqs.length,
        itemBuilder: (context, index) {
          final faq = _faqs[index];
          final isExpanded = _expandedIndex == index;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    faq['question']!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(
                    isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  ),
                  onTap: () {
                    setState(() {
                      _expandedIndex = isExpanded ? null : index;
                    });
                  },
                ),
                if (isExpanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(
                      faq['answer']!,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
