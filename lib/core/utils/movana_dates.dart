import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_colors.dart';

class MovanaDates {
  static const List<String> _weekdaysShort = [
    'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom',
  ];
  static const List<String> _weekdaysUpper = [
    'LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM',
  ];
  static const List<String> _monthsShort = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static String shortStripDayName(DateTime dt, int offset) {
    if (offset == 0) return 'HOY';
    return _weekdaysUpper[(dt.weekday - 1).clamp(0, 6)];
  }

  static String formatShortEs(DateTime dt, {bool includeTodayTomorrow = true}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = target.difference(today).inDays;
    final dayMonth = '${target.day} ${_monthsShort[(target.month - 1).clamp(0, 11)]}';
    if (includeTodayTomorrow) {
      if (diff == 0) return 'Hoy, $dayMonth';
      if (diff == 1) return 'Mañana, $dayMonth';
    }
    return '${_weekdaysShort[(target.weekday - 1).clamp(0, 6)]}, $dayMonth';
  }

  static String formatFullEs(DateTime dt) {
    final month = _monthsShort[(dt.month - 1).clamp(0, 11)];
    return '${dt.day} $month ${dt.year}';
  }

  static DateTime resolveEffectiveDate(
    Map<String, dynamic> classData, {
    DateTime? preferredDate,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (preferredDate != null) {
      return DateTime(preferredDate.year, preferredDate.month, preferredDate.day);
    }
    final rawDate = (classData['date'] ?? '').toString().trim();
    if (rawDate.isNotEmpty && rawDate != 'null') {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) {
        final d = DateTime(parsed.year, parsed.month, parsed.day);
        final recurrence = (classData['recurrence'] ?? '').toString().toLowerCase();
        if (d.isBefore(today) && recurrence == 'weekly') {
          var next = d;
          while (next.isBefore(today)) {
            next = next.add(const Duration(days: 7));
          }
          return next;
        }
        if (!d.isBefore(today)) return d;
        return today;
      }
    }
    return today;
  }

  static String formatTime24(dynamic rawTime) {
    final s = (rawTime ?? '').toString().trim();
    if (s.isEmpty || s == 'null') return 'Flexible';
    final parts = s.split(':');
    if (parts.length < 2) return s;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String formatTimeRange(dynamic rawTime, int durationMinutes) {
    final s = (rawTime ?? '').toString().trim();
    final parts = s.split(':');
    if (parts.length < 2) return 'Horario flexible ($durationMinutes min)';
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return 'Horario flexible ($durationMinutes min)';
    final start = DateTime(2026, 1, 1, h, m);
    final end = start.add(Duration(minutes: durationMinutes));
    String fmt(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${fmt(start)} - ${fmt(end)} ($durationMinutes min)';
  }

  static DateTime combineDateAndTime(DateTime date, dynamic rawTime) {
    final parts = (rawTime ?? '').toString().trim().split(':');
    final h = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 9) : 9;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(date.year, date.month, date.day, h, m);
  }

  static String isoDateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String formatBookingDateLabel(
    Map<String, dynamic> bookingItem, {
    String fallback = 'Horario flexible',
  }) {
    final sessionRaw = (bookingItem['session_date'] ?? '').toString().trim();
    if (sessionRaw.isNotEmpty && sessionRaw != 'null') {
      final parsed = DateTime.tryParse(sessionRaw);
      if (parsed != null) return formatShortEs(parsed);
    }
    final cls = bookingItem['studio_class'] is Map
        ? Map<String, dynamic>.from(bookingItem['studio_class'] as Map)
        : <String, dynamic>{};
    final rawDate = (cls['date'] ?? '').toString().trim();
    if (rawDate.isNotEmpty && rawDate != 'null') {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) return formatShortEs(parsed);
    }
    return fallback;
  }

  static String formatTimeRangeOnly(dynamic rawTime, int durationMinutes) {
    final s = (rawTime ?? '').toString().trim();
    final parts = s.split(':');
    if (parts.length < 2) return formatTime24(rawTime);
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return formatTime24(rawTime);
    final start = DateTime(2026, 1, 1, h, m);
    final end = start.add(Duration(minutes: durationMinutes));
    String fmt(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${fmt(start)} - ${fmt(end)}';
  }

  static Future<void> showAddToCalendarSheet(
    BuildContext context, {
    required int classId,
    required String className,
    required String studioName,
    required String location,
    required DateTime effectiveDate,
    required dynamic rawStartTime,
    required int durationMinutes,
  }) async {
    final startLocal = combineDateAndTime(effectiveDate, rawStartTime);
    final endLocal = startLocal.add(Duration(minutes: durationMinutes));
    // Ecuador timezone is fixed UTC-5 (no DST) -> add 5h to convert Ecuador local time to UTC
    final startUtc = startLocal.add(const Duration(hours: 5));
    final endUtc = endLocal.add(const Duration(hours: 5));
    String gcalFmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}'
        '${d.month.toString().padLeft(2, '0')}'
        '${d.day.toString().padLeft(2, '0')}T'
        '${d.hour.toString().padLeft(2, '0')}'
        '${d.minute.toString().padLeft(2, '0')}00Z';

    final cleanLocation = location.isEmpty ? studioName : location;
    final event = Event(
      title: '$className ($studioName)',
      description: 'Experiencia en Movana Ecuador con $studioName.\nhttps://movana.ec',
      location: cleanLocation,
      startDate: startLocal,
      endDate: endLocal,
      iosParams: const IOSParams(
        reminder: Duration(minutes: 30),
        url: 'https://movana.ec',
      ),
      androidParams: const AndroidParams(
        emailInvites: [],
      ),
    );
    final gcalUri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': '$className ($studioName)',
      'dates': '${gcalFmt(startUtc)}/${gcalFmt(endUtc)}',
      'details': 'Experiencia en Movana Ecuador con $studioName.\nhttps://movana.ec',
      'location': cleanLocation,
    });

    await showModalBottomSheet<void>(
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
              const Text(
                'Agregar al calendario',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                '$className • ${formatShortEs(effectiveDate)} (${formatTime24(rawStartTime)})',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    final ok = await Add2Calendar.addEvent2Cal(event);
                    if (!ok) {
                      await launchUrl(gcalUri, mode: LaunchMode.externalApplication);
                    }
                  } catch (_) {
                    await launchUrl(gcalUri, mode: LaunchMode.externalApplication);
                  }
                },
                icon: const Icon(Icons.event_available_rounded, size: 18),
                label: const Text('Calendario de iPhone / Dispositivo'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await launchUrl(gcalUri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('Abrir en Google Calendar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

