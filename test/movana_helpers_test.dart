import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movana/core/utils/movana_cities.dart';
import 'package:movana/core/utils/movana_dates.dart';
import 'package:movana/core/utils/movana_helpers.dart';

void main() {
  group('MovanaHelpers.resolvePartnerCategories', () {
    test('merges and deduplicates studio categories, primary_category, and classes', () {
      final cats = MovanaHelpers.resolvePartnerCategories(
        {
          'primary_category': 'Cycling',
          'categories': ['Yoga', 'cycling', 'Pilates'],
        },
        [
          {'category': 'YOGA'},
          {'category': 'Functional'},
          {'category': null},
        ],
      );

      expect(cats, ['Yoga', 'cycling', 'Pilates', 'Functional']);
    });

    test('falls back to Bienestar when no valid category exists', () {
      final cats = MovanaHelpers.resolvePartnerCategories(
        {'primary_category': '  ', 'categories': []},
        [{'category': 'null'}],
      );

      expect(cats, ['Bienestar']);
    });
  });

  group('MovanaHelpers.subscriptionPeriodLabel', () {
    test('returns renewal label for active subscription', () {
      final label = MovanaHelpers.subscriptionPeriodLabel(
        {'is_active': true, 'renews_on': '20/12/2026'},
      );
      expect(label, 'Renueva el 20/12/2026');
    });

    test('formats ISO period_end into dd/MM/YYYY for active subscription', () {
      final label = MovanaHelpers.subscriptionPeriodLabel(
        {},
        subscription: {
          'status': 'active',
          'current_period_end': '2026-12-28T15:30:00Z',
        },
      );
      expect(label, 'Renueva el 28/12/2026');
    });

    test('returns active-until label when cancellation is scheduled', () {
      final label = MovanaHelpers.subscriptionPeriodLabel(
        {
          'is_active': true,
          'cancel_at_period_end': true,
          'ends_on': '25/12/2026',
        },
      );
      expect(label, 'Cancelada • Activa hasta el 25/12/2026');
    });

    test('returns fallback label when cancelled without an end date', () {
      final label = MovanaHelpers.subscriptionPeriodLabel(
        {'is_active': true, 'cancel_at_period_end': true},
      );
      expect(label, 'Cancelación programada');
    });

    test('returns null when inactive', () {
      final label = MovanaHelpers.subscriptionPeriodLabel({'is_active': false});
      expect(label, isNull);
    });
  });

  group('MovanaHelpers.formatError', () {
    test('strips Exception prefix and translates known backend/network errors', () {
      expect(
        MovanaHelpers.formatError(Exception('SocketException: Connection refused')),
        'No pudimos conectar con el servidor. Verifica tu conexión e intenta nuevamente.',
      );
      expect(
        MovanaHelpers.formatError('Exception: You have already booked this class'),
        'Ya reservaste esta experiencia para esta fecha.',
      );
      expect(
        MovanaHelpers.formatError('Exception: already reviewed'),
        'Ya calificaste esta experiencia anteriormente.',
      );
      expect(
        MovanaHelpers.formatError('Exception: "Prefer not to say" is not a valid choice.'),
        'No pudimos guardar el género seleccionado. Intenta nuevamente.',
      );
      expect(
        MovanaHelpers.formatError('Exception: Ya existe un usuario con este correo'),
        'Ya existe un usuario con este correo',
      );
    });
  });

  group('DateSlashInputFormatter', () {
    test('formats numeric strings as DD/MM/YYYY and strips extra/non-digit chars', () {
      final formatter = DateSlashInputFormatter();
      const empty = TextEditingValue.empty;

      expect(
        formatter.formatEditUpdate(empty, const TextEditingValue(text: '04101991')).text,
        '04/10/1991',
      );
      expect(
        formatter.formatEditUpdate(empty, const TextEditingValue(text: '04a10b199199')).text,
        '04/10/1991',
      );
      expect(
        formatter.formatEditUpdate(empty, const TextEditingValue(text: '0410')).text,
        '04/10',
      );
    });
  });

  group('MovanaDates', () {
    test('formatTimeRangeOnly computes accurate end time without 00:00 fallback', () {
      expect(MovanaDates.formatTimeRangeOnly('09:00:00', 60), '09:00 - 10:00');
      expect(MovanaDates.formatTimeRangeOnly('18:30', 45), '18:30 - 19:15');
      expect(MovanaDates.formatTimeRangeOnly('23:30', 45), '23:30 - 00:15');
      expect(MovanaDates.formatTimeRangeOnly(null, 60), 'Flexible');
    });

    test('formatBookingDateLabel prefers session_date and falls back to Horario flexible', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      expect(
        MovanaDates.formatBookingDateLabel({
          'session_date': MovanaDates.isoDateOnly(tomorrow),
          'studio_class': {'date': MovanaDates.isoDateOnly(today)},
        }),
        startsWith('Mañana, '),
      );

      expect(
        MovanaDates.formatBookingDateLabel({
          'studio_class': {'date': null},
        }),
        'Horario flexible',
      );
    });

    test('resolveEffectiveDate rolls weekly past anchor date forward to today or future', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      const anchor = '2026-11-28'; // Saturday
      final resolved = MovanaDates.resolveEffectiveDate({
        'date': anchor,
        'recurrence': 'weekly',
      });

      expect(resolved.isBefore(today), isFalse);
      expect(resolved.weekday, DateTime.parse(anchor).weekday);
    });
  });

  group('City matching helpers', () {
    final quito = defaultEcuadorCities[0];
    final guayaquil = defaultEcuadorCities[1];
    final cuenca = defaultEcuadorCities[2];

    test('studioMatchesCity isolates Guayaquil partners from Quito and Cuenca', () {
      final studioGye = {
        'id': 1,
        'full_address': 'Av. Samborondón Km 2.5',
        'latitude': -2.14,
        'longitude': -79.86,
      };
      final studioUio = {
        'id': 2,
        'full_address': 'La Carolina, Quito',
        'latitude': -0.180653,
        'longitude': -78.467838,
      };

      expect(studioMatchesCity(studioGye, guayaquil), isTrue);
      expect(studioMatchesCity(studioGye, quito), isFalse);
      expect(studioMatchesCity(studioGye, cuenca), isFalse);
      expect(studioMatchesCity(studioUio, quito), isTrue);
      expect(studioMatchesCity(studioUio, guayaquil), isFalse);
    });

    test('classMatchesCity checks class coords/address and falls back to studioMap', () {
      final studioMap = {
        10: {
          'id': 10,
          'full_address': 'Urdesa Central, Guayaquil',
          'latitude': -2.165,
          'longitude': -79.91,
        },
      };

      expect(
        classMatchesCity({'studio': 10}, guayaquil, studioMap),
        isTrue,
      );
      expect(
        classMatchesCity({'studio': 10}, quito, studioMap),
        isFalse,
      );
    });
  });
}

