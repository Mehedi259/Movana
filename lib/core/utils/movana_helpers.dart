import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';

/// Shared UI, formatting, and error-translation helpers for Movana Ecuador.
class MovanaHelpers {
  MovanaHelpers._();

  /// Resolves a deduplicated list of discipline categories offered by a partner.
  static List<String> resolvePartnerCategories(
    Map<String, dynamic> studio, [
    List<dynamic>? classes,
  ]) {
    final out = <String>[];
    final seen = <String>{};

    void addCat(dynamic raw) {
      final s = (raw ?? '').toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return;
      if (seen.add(s.toLowerCase())) {
        out.add(s);
      }
    }

    final rawList = studio['categories'];
    if (rawList is List) {
      for (final item in rawList) {
        addCat(item);
      }
    }
    addCat(studio['primary_category']);
    if (classes != null) {
      for (final c in classes) {
        if (c is Map) addCat(c['category']);
      }
    }
    if (out.isEmpty) {
      out.add('Bienestar');
    }
    return out;
  }

  /// Renders a compact wrap of category badges for partner cards and headers.
  static Widget buildCategoryBadges(
    List<String> categories, {
    Color? backgroundColor,
    Color? textColor,
    double fontSize = 10.5,
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    int? maxBadges,
  }) {
    final bg = backgroundColor ?? AppColors.primary.withValues(alpha: 0.9);
    final fg = textColor ?? Colors.white;
    final items = maxBadges != null && categories.length > maxBadges
        ? categories.take(maxBadges).toList()
        : categories;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items
          .map(
            (cat) => Container(
              padding: padding,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: fg,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  static String? _formatPeriodDate(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty || s == 'null') return null;
    if (s.contains('/')) return s;
    final parsed = DateTime.tryParse(s);
    if (parsed != null) {
      return '${parsed.day.toString().padLeft(2, '0')}/'
          '${parsed.month.toString().padLeft(2, '0')}/'
          '${parsed.year}';
    }
    return s;
  }

  /// Returns a Spanish label for renewal or post-cancellation active period.
  static String? subscriptionPeriodLabel(
    Map<String, dynamic> creditStatus, {
    Map<String, dynamic>? subscription,
  }) {
    final isActive = creditStatus['is_active'] == true ||
        subscription?['is_active'] == true ||
        ['active', 'free_trial'].contains(subscription?['status']?.toString());
    if (!isActive) return null;

    final cancelled = creditStatus['cancel_at_period_end'] == true ||
        subscription?['cancel_at_period_end'] == true;

    if (cancelled) {
      final endStr = _formatPeriodDate(creditStatus['ends_on']) ??
          _formatPeriodDate(subscription?['ends_on']) ??
          _formatPeriodDate(creditStatus['period_end']) ??
          _formatPeriodDate(subscription?['current_period_end']);
      if (endStr != null && endStr.isNotEmpty) {
        return 'Cancelada • Activa hasta el $endStr';
      }
      return 'Cancelación programada';
    }

    final renewStr = _formatPeriodDate(creditStatus['renews_on']) ??
        _formatPeriodDate(subscription?['renews_on']) ??
        _formatPeriodDate(creditStatus['period_end']) ??
        _formatPeriodDate(subscription?['current_period_end']);
    if (renewStr != null && renewStr.isNotEmpty) {
      return 'Renueva el $renewStr';
    }
    return null;
  }

  /// Normalizes backend or network errors to clean Spanish messages without `Exception: `.
  static String formatError(dynamic error) {
    var msg = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    final lower = msg.toLowerCase();
    if (lower.contains('failed to connect to server') ||
        lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('timeoutexception') ||
        lower.contains('connection refused') ||
        lower.contains('failed host lookup')) {
      return 'No pudimos conectar con el servidor. Verifica tu conexión e intenta nuevamente.';
    }
    if (lower.contains('you have already booked this class')) {
      return 'Ya reservaste esta experiencia para esta fecha.';
    }
    if (lower.contains('already reviewed') || lower.contains('ya calificaste')) {
      return 'Ya calificaste esta experiencia anteriormente.';
    }
    if (lower.contains('an error occurred')) {
      return 'Ocurrió un error inesperado. Intenta nuevamente.';
    }
    if (lower.contains('prefer not to say') && lower.contains('valid choice')) {
      return 'No pudimos guardar el género seleccionado. Intenta nuevamente.';
    }
    if (lower.contains('user_email') && lower.contains('user_mail')) {
      return 'El correo electrónico es obligatorio para enviar soporte.';
    }
    return msg.isEmpty ? 'Ocurrió un error inesperado.' : msg;
  }
}

/// Auto-formats numeric birth date entries as DD/MM/YYYY (`04101991` -> `04/10/1991`).
class DateSlashInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digitsOnly.length > 8 ? digitsOnly.substring(0, 8) : digitsOnly;
    final buffer = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i == 2 || i == 4) buffer.write('/');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

