import '../models/quest.dart';
import '../models/user_quest.dart';

class ProgressUtils {
  static int compute(Quest quest, UserQuest uq){
    final req=quest.requirements; final ratios=<double>[];
    if(req.distanceM!=null && req.distanceM!>0){ ratios.add((uq.distanceM/req.distanceM!).clamp(0,1)); }
    if(req.steps!=null && req.steps!>0){ ratios.add((uq.steps/req.steps!).clamp(0,1)); }
    if(req.geofence || quest.type=='cafe'){
      final hasPin = uq.pin!=null; ratios.add(hasPin?1.0:0.0); // binary arrival/check-in confirmation component
    }
    if(ratios.isEmpty) return 0;
    final avg = ratios.reduce((a,b)=>a+b)/ratios.length;
    return (avg*100).round().clamp(0,100);
  }

  static bool canFallbackFinish(Quest quest, UserQuest uq){
    if(uq.progressPercent < 85 || uq.progressPercent >= 100) return false;
    // fallback for step counting issues when other measurable reqs are satisfied
    final req=quest.requirements; final hasSteps=req.steps!=null && req.steps!>0;
    if(!hasSteps) return false;
    final distOk = req.distanceM==null || req.distanceM==0 || uq.distanceM >= req.distanceM!;
    final geofenceOk = !(req.geofence || quest.type=='cafe') || uq.pin!=null;
    return distOk && geofenceOk && uq.steps < (req.steps??0);
  }
}
