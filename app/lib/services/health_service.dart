import 'package:health/health.dart';

class HealthService {
  final Health _health = Health();

  Future<bool> ensurePermissions() async {
    final types = [HealthDataType.STEPS];
    final permissions = [HealthDataAccess.READ];
    final available = await _health.hasPermissions(types, permissions: permissions) ?? false;
    if (available) return true;
    return await _health.requestAuthorization(types, permissions: permissions);
  }

  Future<int?> getStepsInWindow(DateTime start, DateTime end) async {
    try {
      final ok = await ensurePermissions();
      if (!ok) return null;
      final steps = await _health.getTotalStepsInInterval(start, end);
      return steps;
    } catch (_) {
      return null;
    }
  }
}
