import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import '../providers/app_providers.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';
import '../utils/progress_utils.dart';
import '../utils/geo_utils.dart';
import '../widgets/status_badge.dart';
import 'pin_picker_screen.dart';

class QuestDetailScreen extends ConsumerStatefulWidget {
  final String questId;
  const QuestDetailScreen({super.key, required this.questId});
  @override ConsumerState<QuestDetailScreen> createState()=>_QuestDetailScreenState();
}

class _QuestDetailScreenState extends ConsumerState<QuestDetailScreen> {
  bool _busy = false;
  String? _localMsg;

  Future<void> _startTracking(Quest quest) async {
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    setState(()=>_localMsg='Starting background tracking...');
    final tracker = ref.read(trackingServiceProvider);
    final ok = await tracker.start(uid: user.uid, quest: quest);
    if (!mounted) return;
    setState(()=>_localMsg = ok ? tracker.lastMessage : (tracker.lastMessage ?? 'Could not start tracking.'));
  }

  UserQuest? _currentUQ(){
    final map = ref.read(userQuestsProvider).valueOrNull; return map?[widget.questId];
  }

  Future<void> _refreshSteps(Quest quest) async {
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    final tracker = ref.read(trackingServiceProvider);
    await tracker.refreshSteps(uid: user.uid, quest: quest);
    if(mounted && tracker.lastMessage!=null) setState(()=>_localMsg=tracker.lastMessage);
  }

  Future<void> _accept(Quest quest) async {
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    setState(()=>_busy=true);
    await ref.read(questRepositoryProvider).acceptQuest(user.uid, quest);
    await _startTracking(quest);
    if(mounted) setState(()=>_busy=false);
  }

  Future<void> _stopQuest(Quest quest) async {
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    setState(()=>_busy=true);
    await ref.read(trackingServiceProvider).stop();
    try {
      await ref.read(questRepositoryProvider).stopQuest(user.uid, quest.id);
      if(mounted) setState((){ _busy=false; _localMsg='Quest stopped. You can start it again anytime.'; });
    } catch (e) {
      if(mounted) setState((){ _busy=false; _localMsg='Failed to stop quest: $e'; });
    }
  }

  Future<void> _pinLocation(Quest quest, UserQuest uq) async {
    final loc = ref.read(locationServiceProvider);
    final fix = await loc.getCurrentFix();
    if (fix == null) { setState(()=>_localMsg='Cannot pin location: GPS unavailable or permission denied.'); return; }
    if (!mounted) return;
    final result = await Navigator.of(context).push<PinPickerResult>(MaterialPageRoute(builder: (_)=>PinPickerScreen(
      initialLat: fix.lat, initialLng: fix.lng, targetLat: quest.target?.lat, targetLng: quest.target?.lng, radiusM: quest.requirements.radiusM ?? 50,
    )));
    if (result == null) return;
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    final pin = PinEvidence(lat: result.pin.lat, lng: result.pin.lng, accuracyM: fix.accuracyM, timestampMs: DateTime.now().millisecondsSinceEpoch);
    var updated = uq.copyWith(pin: pin, lastMessage: 'Location pinned. Backend will verify with fresh GPS on validation.');
    updated = updated.copyWith(progressPercent: ProgressUtils.compute(quest, updated));
    await ref.read(questRepositoryProvider).saveActiveSnapshot(user.uid, updated);
    setState(()=>_localMsg='Pin confirmed at ${pin.lat.toStringAsFixed(5)}, ${pin.lng.toStringAsFixed(5)}.');
  }

  Future<void> _validate(Quest quest, UserQuest uq, {bool fallback=false}) async {
    final user = ref.read(authStateProvider).valueOrNull; if(user==null) return;
    setState(()=>_busy=true);
    try {
      final loc = ref.read(locationServiceProvider);
      final fix = await loc.getCurrentFix();
      if (fix == null) { setState(()=>_localMsg='Validation blocked: no fresh GPS fix.'); return; }
      if (!GeoUtils.isFresh(fix) || !GeoUtils.isAccurate(fix)) {
        setState(()=>_localMsg='Validation blocked: GPS fix is stale or inaccurate (${fix.accuracyM.toStringAsFixed(0)}m).'); return;
      }
      if (quest.requirements.steps != null && quest.requirements.steps! > 0) { await _refreshSteps(quest); }
      final latest = _currentUQ() ?? uq;
      final res = await ref.read(validationApiProvider).validate(userId: user.uid, quest: quest, uq: latest, currentGps: fix, useFallbackFinish: fallback);
      final msg = (res['message'] ?? 'Validation response received').toString();
      final ok = res['ok'] == true;
      var updated = (_currentUQ() ?? latest).copyWith(lastMessage: msg);
      if (ok && (res['status']=='completed' || res['status']=='already_completed')) {
        updated = updated.copyWith(status: QuestStatus.completed, progressPercent: 100, completedAtMs: DateTime.now().millisecondsSinceEpoch);
        await ref.read(trackingServiceProvider).stop();
      }
      await ref.read(questRepositoryProvider).saveActiveSnapshot(user.uid, updated);
      setState(()=>_localMsg=msg);
    } catch (e) {
      setState(()=>_localMsg='Validation error: $e');
    } finally { if(mounted) setState(()=>_busy=false); }
  }

  @override
  Widget build(BuildContext context) {
    final quests = ref.watch(questsProvider).valueOrNull ?? [];
    final quest = quests.where((q)=>q.id==widget.questId).cast<Quest?>().firstOrNull;
    final uq = ref.watch(userQuestsProvider).valueOrNull?[widget.questId] ?? UserQuest.available(widget.questId);
    if (quest == null) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));

    final req = quest.requirements;
    final canFallback = ProgressUtils.canFallbackFinish(quest, uq);
    final tracking = ref.watch(trackingServiceProvider).isTrackingQuest(quest.id);
    final theme = ShadTheme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(quest.title)),
      body: ListView(padding: const EdgeInsets.all(16), children:[
        ShadCard(
          title: Row(crossAxisAlignment: CrossAxisAlignment.center, children:[Expanded(child: Text(quest.title, style: theme.textTheme.h4)), const SizedBox(width:8), StatusBadge(status: uq.status)]),
          description: Text(quest.description),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            const SizedBox(height:12),
            Row(children:[const Icon(FeatherIcons.award,size:14), const SizedBox(width:6), Text('${quest.xpReward} XP reward')]),
            const SizedBox(height:12),
            ShadProgress(value: uq.progressPercent.clamp(0,100)/100.0),
            const SizedBox(height:6), Text('${uq.progressPercent}% complete'),
            const SizedBox(height:12),
            if (req.distanceM!=null) _metric('Distance', '${uq.distanceM.toStringAsFixed(0)} / ${req.distanceM!.toStringAsFixed(0)} m', FeatherIcons.navigation),
            if (req.steps!=null && req.steps!>0) _metric('Steps', '${uq.steps} / ${req.steps} (${uq.stepSource ?? 'unknown'})', FeatherIcons.activity),
            if (req.geofence || quest.type=='cafe') _metric('Location Pin', uq.pin!=null ? 'Pinned ${uq.pin!.lat.toStringAsFixed(5)}, ${uq.pin!.lng.toStringAsFixed(5)}' : 'Not pinned', FeatherIcons.mapPin),
            if (quest.target!=null) _metric('Target', '${quest.target!.lat.toStringAsFixed(5)}, ${quest.target!.lng.toStringAsFixed(5)}', FeatherIcons.target),
            const SizedBox(height:12),
            Wrap(spacing:8, runSpacing:8, children:[
              if (uq.status==QuestStatus.available)
                ShadButton(onPressed: _busy?null:()=>_accept(quest), leading: const Icon(FeatherIcons.play,size:16), child: Text(_busy?'Working...':'Accept / Start')),
              if (uq.status==QuestStatus.ongoing) ...[
                ShadButton.outline(onPressed: _busy?null:()=>_startTracking(quest), leading: Icon(tracking?FeatherIcons.activity:FeatherIcons.play,size:16), child: Text(tracking?'Tracking Active':'Resume Quest')),
                ShadButton.outline(onPressed: _busy?null:()=>_refreshSteps(quest), leading: const Icon(FeatherIcons.refreshCw,size:16), child: const Text('Refresh Steps')),
                if (req.geofence || quest.type=='cafe' || req.distanceM!=null)
                  ShadButton.outline(onPressed: _busy?null:()=>_pinLocation(quest, uq), leading: const Icon(FeatherIcons.mapPin,size:16), child: const Text('Pin Location')),
                ShadButton(onPressed: _busy?null:()=>_validate(quest, uq), leading: const Icon(FeatherIcons.checkCircle,size:16), child: Text(_busy?'Validating...':'Validate')),
                if (canFallback)
                  ShadButton.destructive(onPressed: _busy?null:()=>_validate(quest, uq, fallback:true), leading: const Icon(FeatherIcons.alertTriangle,size:16), child: const Text('Fallback Finish')),
                ShadButton.destructive(onPressed: _busy?null:()=>_stopQuest(quest), leading: const Icon(FeatherIcons.stopCircle,size:16), child: const Text('Stop Quest')),
              ],
              if (uq.status==QuestStatus.completed)
                const ShadBadge(child: Text('Quest Completed & XP Awarded')),
            ]),
            const SizedBox(height:12),
            if (_localMsg!=null) ShadAlert(title: const Text('Status'), description: Text(_localMsg!)),
            if (uq.lastMessage!=null) ...[const SizedBox(height:8), Text('Last: ${uq.lastMessage}', style: theme.textTheme.muted)],
          ]),
        ),
      ]),
    );
  }

  Widget _metric(String label, String value, IconData icon){
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
