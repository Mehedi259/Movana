import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/utils/movana_dates.dart';

class BookingConfirmationScreen extends StatefulWidget {
  final Map<String, dynamic>? bookingData;
  const BookingConfirmationScreen({super.key, this.bookingData});

  @override
  State<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  @override
  Widget build(BuildContext context) {
    final data = widget.bookingData ?? {};
    final studioClass = data['studio_class'] is Map
        ? Map<String, dynamic>.from(data['studio_class'] as Map)
        : <String, dynamic>{};
    final studio = data['studio'] is Map
        ? Map<String, dynamic>.from(data['studio'] as Map)
        : <String, dynamic>{};

    final classId = int.tryParse('${studioClass['id'] ?? 0}') ?? 0;
    final className = studioClass['name']?.toString() ?? 'Experiencia';
    final studioName = studio['name']?.toString() ?? studioClass['studio_name']?.toString() ?? 'Aliado Movana';
    final instructorName = studioClass['instructor_name']?.toString() ?? 'Por asignar';
    final effectiveDate = (data['session_date'] != null &&
            DateTime.tryParse(data['session_date'].toString()) != null)
        ? DateTime.parse(data['session_date'].toString())
        : MovanaDates.resolveEffectiveDate(studioClass);
    final dateStr = MovanaDates.formatShortEs(effectiveDate);
    final startTimeStr = studioClass['start_time']?.toString() ?? '09:00';
    final duration = int.tryParse('${studioClass['duration_minutes'] ?? 60}') ?? 60;
    final formattedTime = MovanaDates.formatTimeRangeOnly(startTimeStr, duration);
    final addressCandidates = [
      studio['full_address']?.toString().trim(),
      studioClass['location']?.toString().trim(),
      studio['location']?.toString().trim(),
    ].where((e) => e != null && e.isNotEmpty && e != 'null').cast<String>().toList();
    final rawLocation = addressCandidates.isNotEmpty
        ? addressCandidates.first
        : 'Ubicación disponible en el mapa';
    final lat = double.tryParse('${studio['latitude'] ?? ''}');
    final lng = double.tryParse('${studio['longitude'] ?? ''}');
    final hasCoords = lat != null && lng != null && lat != 0 && lng != 0;
    
    final creditsUsed = data['credits_used'] ?? 0;
    final balanceAfter = data['credits_available'] ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Reserva confirmada',
          style: TextStyle(
            color: Color(0xFF0B191D),
            fontSize: 18,
            fontFamily: 'Nunito Sans',
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false, // Usually no back button on success screen
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            // Success Icon
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: Color(0xFF2D6A4F),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 28,
                    color: Color(0xFF2D6A4F),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Success Message
            const Text(
              '¡Reserva confirmada!',
              style: TextStyle(
                color: Color(0xFF2D6A4F),
                fontSize: 24,
                fontFamily: 'Lexend',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Nos vemos en $className el $dateStr\na las $formattedTime. Enviamos el detalle de tu\nreserva a tu correo electrónico.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF404943),
                fontSize: 14,
                fontFamily: 'Lexend',
                fontWeight: FontWeight.w400,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Booking Summary Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFDEE5D9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumen de la reserva',
                    style: TextStyle(
                      color: Color(0xFF0F5238),
                      fontSize: 16,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSummaryRow(
                    icon: Icons.fitness_center,
                    label: 'Experiencia',
                    value: className,
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    icon: Icons.location_on_outlined,
                    label: 'Aliado',
                    value: studioName,
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    icon: Icons.person_outline,
                    label: 'Instructor',
                    value: instructorName,
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Fecha y hora',
                    value: '$dateStr\n$formattedTime',
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFFBFC9C1), height: 1),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Créditos usados',
                        style: TextStyle(
                          color: Color(0xFF404943),
                          fontSize: 14,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        '-${creditsUsed.toString().padLeft(2, '0')} créditos',
                        style: const TextStyle(
                          color: Color(0xFF93000A),
                          fontSize: 14,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 18,
                            color: Color(0xFF0F5238),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Nuevo saldo',
                            style: TextStyle(
                              color: Color(0xFF404943),
                              fontSize: 14,
                              fontFamily: 'Lexend',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${balanceAfter.toString().padLeft(2, '0')} créditos',
                        style: const TextStyle(
                          color: Color(0xFF0F5238),
                          fontSize: 14,
                          fontFamily: 'Lexend',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Location Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFF3F4F6),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 12,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ubicación',
                    style: TextStyle(
                      color: Color(0xFF191C1A),
                      fontSize: 16,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 144,
                      child: hasCoords
                          ? Stack(
                              children: [
                                FlutterMap(
                                  options: MapOptions(
                                    initialCenter: LatLng(lat, lng),
                                    initialZoom: 15.2,
                                    interactionOptions: const InteractionOptions(
                                      flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                                    ),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName: 'ec.movana.app',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: LatLng(lat, lng),
                                          width: 44,
                                          height: 44,
                                          child: const Icon(
                                            Icons.location_on_rounded,
                                            color: AppColors.primary,
                                            size: 38,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: InkWell(
                                    onTap: () async {
                                      final uri = Uri.parse(
                                        'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                                      );
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.94),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: const Text(
                                        'Abrir en Google Maps',
                                        style: TextStyle(
                                          color: Color(0xFF0F5238),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Container(
                              color: const Color(0xFFE7EDE6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () async {
                                  final query = Uri.encodeComponent('$studioName $rawLocation Ecuador');
                                  final uri = Uri.parse(
                                    'https://www.google.com/maps/search/?api=1&query=$query',
                                  );
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                },
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.map_rounded, size: 32, color: Color(0xFF0F5238)),
                                    SizedBox(height: 6),
                                    Text(
                                      'Ver en Google Maps',
                                      style: TextStyle(
                                        color: Color(0xFF0F5238),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              studioName,
                              style: const TextStyle(
                                color: Color(0xFF191C1A),
                                fontSize: 14,
                                fontFamily: 'Lexend',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              rawLocation,
                              style: const TextStyle(
                                color: Color(0xFF404943),
                                fontSize: 13,
                                fontFamily: 'Lexend',
                                fontWeight: FontWeight.w400,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final query = hasCoords
                              ? '$lat,$lng'
                              : Uri.encodeComponent('$studioName $rawLocation Ecuador');
                          final uri = Uri.parse(
                            'https://www.google.com/maps/search/?api=1&query=$query',
                          );
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE7E9E5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.navigation_outlined,
                                color: Color(0xFF0F5238),
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Cómo llegar',
                              style: TextStyle(
                                color: Color(0xFF0F5238),
                                fontSize: 10,
                                fontFamily: 'Lexend',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => MovanaDates.showAddToCalendarSheet(
                  context,
                  classId: classId,
                  className: className,
                  studioName: studioName,
                  location: rawLocation,
                  effectiveDate: effectiveDate,
                  rawStartTime: startTimeStr,
                  durationMinutes: duration,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                ),
                icon: const Icon(Icons.event_available_rounded, size: 18),
                label: const Text('Agregar al calendario'),
              ),
            ),
            const SizedBox(height: 10),

            // Buttons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.bookings);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF006B3D), // Dark green
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Ver mis reservas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.home,
                    (route) => false,
                  );
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
                child: const Text(
                  'Volver al inicio',
                  style: TextStyle(
                    color: Color(0xFF0F5238),
                    fontSize: 15,
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.bookings);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
                child: const Text(
                  'Gestionar o cancelar reserva',
                  style: TextStyle(
                    color: Color(0xFFB3261E),
                    fontSize: 15,
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: const Color(0xFF0F5238),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF404943),
                  fontSize: 14,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w400,
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFF191C1A),
                    fontSize: 14,
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
