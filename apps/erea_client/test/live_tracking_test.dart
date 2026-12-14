import 'package:erea_mobile/src/ui.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  group('GlidingPoint', () {
    test('le premier relevé se pose directement, sans animation', () {
      final point = GlidingPoint();
      expect(point.moveTo(const LatLng(-4.33, 15.30), Duration.zero), isTrue);
      expect(point.position, const LatLng(-4.33, 15.30));
      expect(point.isMoving(Duration.zero), isFalse);
    });

    test('glisse au rythme des relevés serveur puis s’arrête sur la cible', () {
      final point = GlidingPoint();
      final t0 = DateTime.utc(2026, 12, 14, 10);
      point.moveTo(const LatLng(-4.3300, 15.3000), Duration.zero, fixedAt: t0);
      point.moveTo(
        const LatLng(-4.3200, 15.3100),
        Duration.zero,
        fixedAt: t0.add(const Duration(seconds: 3)),
      );
      // 3 s entre relevés → glissement ≈ 2,85 s.
      expect(point.isMoving(const Duration(milliseconds: 2800)), isTrue);
      expect(point.advance(const Duration(milliseconds: 1400)), isTrue);
      final mid = point.position!;
      expect(mid.latitude, greaterThan(-4.33));
      expect(mid.latitude, lessThan(-4.32));
      expect(point.advance(const Duration(seconds: 3)), isFalse);
      expect(point.position, const LatLng(-4.3200, 15.3100));
    });

    test('un relevé reçu en plein glissement repart de la position affichée', () {
      final point = GlidingPoint();
      point.moveTo(const LatLng(-4.3300, 15.3000), Duration.zero);
      point.moveTo(const LatLng(-4.3200, 15.3000), Duration.zero);
      point.advance(const Duration(milliseconds: 500));
      final shown = point.position!;
      point.moveTo(
        const LatLng(-4.3100, 15.3000),
        const Duration(milliseconds: 500),
      );
      point.advance(const Duration(milliseconds: 501));
      expect(point.position!.latitude, closeTo(shown.latitude, 1e-4));
    });

    test('cap vers le nord-est et trace des relevés', () {
      final point = GlidingPoint();
      point.moveTo(const LatLng(-4.3300, 15.3000), Duration.zero);
      point.moveTo(const LatLng(-4.3200, 15.3100), Duration.zero);
      expect(point.bearing, inInclusiveRange(40, 50));
      expect(point.trail.length, greaterThanOrEqualTo(2));
    });

    test('un saut aberrant (> 5 km) téléporte au lieu de traverser la ville', () {
      final point = GlidingPoint();
      point.moveTo(const LatLng(-4.33, 15.30), Duration.zero);
      point.moveTo(const LatLng(-4.50, 15.60), Duration.zero);
      expect(point.isMoving(const Duration(milliseconds: 10)), isFalse);
      expect(point.position, const LatLng(-4.50, 15.60));
    });
  });

  group('LiveOrderPositions', () {
    final location = {
      'origin_lat': -4.325,
      'origin_lng': 15.322,
      'pro_lat': -4.31,
      'pro_lng': 15.31,
      'pro_updated_at': '2026-12-14T10:00:00Z',
      'client_lat': -4.30,
      'client_lng': 15.30,
      'client_updated_at': '2026-12-14T10:00:05Z',
      'client_sharing': true,
    };

    test('à domicile : rendez-vous chez le client, seul le pro bouge', () {
      final p = LiveOrderPositions.of(
        order: {'status': 'accepted', 'travel_option': 'pro_moves'},
        location: location,
      );
      expect(p.destination, const LatLng(-4.325, 15.322));
      expect(p.pro, const LatLng(-4.31, 15.31));
      expect(p.proAt, DateTime.utc(2026, 12, 14, 10));
      expect(p.client, isNull);
    });

    test('au salon : le client partage sa position pendant le trajet', () {
      final p = LiveOrderPositions.of(
        order: {'status': 'accepted', 'travel_option': 'client_moves'},
        location: location,
        salon: {'lat': -4.32, 'lng': 15.33},
      );
      expect(p.destination, const LatLng(-4.32, 15.33));
      expect(p.client, const LatLng(-4.30, 15.30));
      expect(p.clientAt, DateTime.utc(2026, 12, 14, 10, 0, 5));
    });

    test('plus de position live une fois la prestation terminée', () {
      final p = LiveOrderPositions.of(
        order: {'status': 'completed', 'travel_option': 'client_moves'},
        location: location,
        salon: {'lat': -4.32, 'lng': 15.33},
      );
      expect(p.pro, isNull);
      expect(p.client, isNull);
    });

    test('partage client désactivé : aucun repère client', () {
      final p = LiveOrderPositions.of(
        order: {'status': 'accepted', 'travel_option': 'client_moves'},
        location: {...location, 'client_sharing': false},
        salon: {'lat': -4.32, 'lng': 15.33},
      );
      expect(p.client, isNull);
    });
  });

  group('caméra et textes', () {
    test('tous les repères visibles, marge comprise', () {
      final region = LatLngBounds(
        southwest: const LatLng(-4.40, 15.20),
        northeast: const LatLng(-4.20, 15.40),
      );
      expect(liveAllVisible(region, [const LatLng(-4.30, 15.30)]), isTrue);
      expect(liveAllVisible(region, [const LatLng(-4.21, 15.30)]), isFalse);
    });

    test('distance et âge lisibles', () {
      expect(liveDistanceText(340), '340 m');
      expect(liveDistanceText(1240), '1,2 km');
      expect(liveAgeText(const Duration(seconds: 40)), 'il y a 40 s');
      expect(liveAgeText(const Duration(minutes: 3)), 'il y a 3 min');
    });
  });
}
