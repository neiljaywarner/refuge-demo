import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('ClubConnectionStatus (#87)', () {
    final t0 = DateTime.utc(2026, 12, 9, 20, 0, 0);

    test('starts connecting, flips to live within 15s, and expires past 15s', () {
      const initial = ClubConnectionStatus();
      expect(initial.healthAt(t0), ClubConnectionHealth.connecting);
      expect(initial.labelAt(t0), 'Connecting to shared server…');
      expect(initial.lastLoadedTimeLabel(), isNull);

      final live = initial.recordSuccess(t0);
      expect(live.healthAt(t0.add(const Duration(seconds: 15))), ClubConnectionHealth.live);
      expect(live.labelAt(t0.add(const Duration(seconds: 10))), 'Live: shared with everyone');
      expect(live.lastLoadedTimeLabel(), isNotNull);
      expect(live.lastLoadedTimeLabel(utc: true), '20:00:00');

      expect(live.healthAt(t0.add(const Duration(seconds: 16))), ClubConnectionHealth.retrying);
      expect(live.labelAt(t0.add(const Duration(seconds: 16))), "Can't reach the server, retrying");
    });

    test('records failure preserving lastSuccessAt and recovers cleanly on success', () {
      const initial = ClubConnectionStatus();
      final failedInitial = initial.recordFailure();
      expect(failedInitial.healthAt(t0), ClubConnectionHealth.retrying);
      expect(failedInitial.lastSuccessAt, isNull);

      final t1 = t0.add(const Duration(seconds: 30));
      final loaded = failedInitial.recordSuccess(t1);
      expect(loaded.healthAt(t1), ClubConnectionHealth.live);

      final failedLater = loaded.recordFailure();
      expect(failedLater.healthAt(t1), ClubConnectionHealth.retrying);
      expect(failedLater.lastSuccessAt, t1);
      expect(failedLater.lastLoadedTimeLabel(), isNotNull);

      final t2 = t1.add(const Duration(seconds: 5));
      final recovered = failedLater.recordSuccess(t2);
      expect(recovered.healthAt(t2), ClubConnectionHealth.live);
      expect(recovered.lastSuccessAt, t2);
    });
  });
}
