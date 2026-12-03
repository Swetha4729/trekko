import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';
import '../utils/geo_utils.dart';
import '../utils/progress_utils.dart';
import 'health_service.dart';
import 'location_service.dart';
import 'quest_repository.dart';

/// Long-lived background tracking controller.
///
/// Lives at app scope (via Riverpod) so GPS tracking and step polling continue
/// after the quest screen is closed, and a foreground service notification
/// keeps the location stream alive while the app is backgrounded.
class TrackingService extends ChangeNotifier {
  TrackingService({required this.repo, required this.location, required this.health});

  final QuestRepository repo;
  final LocationService location;
  final HealthService health;

  StreamSubscription<GpsSample>? _gpsSub;
  StreamSubscription<Map<String, UserQuest>>? _uqSub;
  Timer? _stepTimer;
  String? _uid;
  Quest? _quest;
  Map<String, UserQuest> _uqCache = {};
  String? _lastMessage;

  bool get isTracking => _quest != null && _gpsSub != null;
  String? get lastMessage => _lastMessage;
  bool isTrackingQuest(String questId) => isTracking && _quest?.id == questId;

  Future<bool> start({required String uid, required Quest quest}) async {
    if (isTrackingQuest(quest.id)) return true;
    await _cancelSession();
    _uid = uid;
    _quest = quest;
    _uqCache = {};

    final ok = await location.ensurePermission();
    if (!ok) {
      _lastMessage = 'Location permission/service unavailable. Enable GPS and grant permission.';
      _uid = null; _quest = null;
      notifyListeners();
      return false;
    }
    final fix = await location.getCurrentFix();
    if (fix == null) {
      _lastMessage = 'Could not get current GPS fix.';
      _uid = null; _quest = null;
      notifyListeners();
      return false;
    }

    _uqSub = repo.watchUserQuests(uid).listen((m) => _uqCache = m);
    _gpsSub = location.trackStream().listen(_onSample);
    _stepTimer = Timer.periodic(const Duration(seconds: 20), (_) => refreshSteps(uid: uid, quest: quest));
    _lastMessage = 'Background tracking active. GPS ${fix.accuracyM.toStringAsFixed(0)}m accuracy.';
    notifyListeners();
    await refreshSteps(uid: uid, quest: quest);
    return true;
  }

  Future<void> _onSample(GpsSample sample) async {
    final uid = _uid; final quest = _quest;
    if (uid == null || quest == null) return;
    final current = _uqCache[quest.id] ?? await repo.getUserQuest(uid, quest.id);
    if (current == null || current.status != QuestStatus.ongoing) return;
    final nextRoute = [...current.route, sample];
    final cappedRoute = nextRoute.length > 500 ? nextRoute.sublist(nextRoute.length - 500) : nextRoute;
    final dist = GeoUtils.computeRouteDistanceM(cappedRoute);
    var updated = current.copyWith(route: cappedRoute, distanceM: dist, lastMessage: 'Tracking GPS...');
    updated = updated.copyWith(progressPercent: ProgressUtils.compute(quest, updated));
    await repo.saveActiveSnapshot(uid, updated);
  }

  Future<void> refreshSteps({required String uid, required Quest quest}) async {
    if (quest.requirements.steps == null || quest.requirements.steps == 0) return;
    final current = _uqCache[quest.id] ?? await repo.getUserQuest(uid, quest.id);
    if (current == null || current.status != QuestStatus.ongoing || current.startedAtMs == null) return;
    final start = DateTime.fromMillisecondsSinceEpoch(current.startedAtMs!);
    final steps = await health.getStepsInWindow(start, DateTime.now());
    if (steps == null) {
      final updated = current.copyWith(stepSource: 'unavailable', lastMessage: 'Health Connect unavailable or permission denied. Step data cannot be read.');
      await repo.saveActiveSnapshot(uid, updated.copyWith(progressPercent: ProgressUtils.compute(quest, updated)));
      _lastMessage = 'Health Connect unavailable or permission denied.';
      notifyListeners();
      return;
    }
    var updated = current.copyWith(steps: steps, stepSource: 'health_connect', lastMessage: 'Steps refreshed from Health Connect.');
    updated = updated.copyWith(progressPercent: ProgressUtils.compute(quest, updated));
    await repo.saveActiveSnapshot(uid, updated);
  }

  Future<void> stop() async {
    await _cancelSession();
    _lastMessage = 'Tracking stopped.';
    notifyListeners();
  }

  Future<void> _cancelSession() async {
    await _gpsSub?.cancel(); _gpsSub = null;
    await _uqSub?.cancel(); _uqSub = null;
    _stepTimer?.cancel(); _stepTimer = null;
    _uid = null; _quest = null; _uqCache = {};
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _uqSub?.cancel();
    _stepTimer?.cancel();
    super.dispose();
  }
}
