import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MovanaShare {
  static const MethodChannel _channel = MethodChannel('movana/share');
  static const String downloadUrl = 'https://movana.ec/#descargar';
  static const String webUrl = 'https://movana.ec';

  static Future<void> shareText(
    BuildContext context, {
    required String text,
    String? subject,
    String copiedToast = 'Enlace copiado al portapapeles',
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    try {
      final shared = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'subject': subject ?? 'Movana Ecuador',
      });
      if (shared == true) return;
    } catch (_) {
      // Fallback safely to clipboard toast below
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(copiedToast)),
      );
    }
  }

  static String buildStudioShareText({
    required String studioName,
    required String address,
  }) {
    return '¡Descubre $studioName ($address) en Movana Ecuador! 🌿\n'
        'Reserva tus clases y experiencias con tus créditos Movana.\n\n'
        '📲 ¿Aún no tienes la app? Descárgala para iOS y Android aquí: $downloadUrl\n'
        '🌐 Más info: $webUrl';
  }

  static String buildClassShareText({
    required String className,
    required String studioName,
    required String dateLabel,
    required String timeLabel,
  }) {
    return '¡Te invito a esta experiencia en Movana Ecuador! 💪\n'
        '$className en $studioName ($dateLabel • $timeLabel).\n\n'
        '📲 Descarga Movana para iOS y Android aquí: $downloadUrl\n'
        '🌐 Conoce más: $webUrl';
  }
}

