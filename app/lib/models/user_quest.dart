
enum QuestStatus { available, ongoing, completed }
class GpsSample { final double lat; final double lng; final double accuracyM; final int timestampMs; final double? speedMps;
  const GpsSample({required this.lat,required this.lng,required this.accuracyM,required this.timestampMs,this.speedMps});
  factory GpsSample.fromMap(Map<String,dynamic> m)=>GpsSample(lat:(m['lat']??0).toDouble(),lng:(m['lng']??0).toDouble(),accuracyM:(m['accuracy_m']??m['accuracyM']??999).toDouble(),timestampMs:(m['timestamp_ms']??m['timestampMs']??0 as num).toInt(),speedMps:(m['speed_mps']??m['speedMps'])?.toDouble());
  Map<String,dynamic> toMap()=>{'lat':lat,'lng':lng,'accuracy_m':accuracyM,'timestamp_ms':timestampMs, if(speedMps!=null)'speed_mps':speedMps};
}
class PinEvidence { final double lat; final double lng; final double accuracyM; final int timestampMs;
  const PinEvidence({required this.lat,required this.lng,required this.accuracyM,required this.timestampMs});
  factory PinEvidence.fromMap(Map<String,dynamic> m)=>PinEvidence(lat:(m['lat']??0).toDouble(),lng:(m['lng']??0).toDouble(),accuracyM:(m['accuracy_m']??m['accuracyM']??999).toDouble(),timestampMs:(m['timestamp_ms']??m['timestampMs']??0 as num).toInt());
  Map<String,dynamic> toMap()=>{'lat':lat,'lng':lng,'accuracy_m':accuracyM,'timestamp_ms':timestampMs};
}
class UserQuest {
  final String questId; final QuestStatus status; final int progressPercent; final int? startedAtMs; final int? completedAtMs; final double distanceM; final int steps; final String? stepSource; final PinEvidence? pin; final List<GpsSample> route; final String? lastMessage; final bool fallbackFinishUsed;
  const UserQuest({required this.questId,required this.status,this.progressPercent=0,this.startedAtMs,this.completedAtMs,this.distanceM=0,this.steps=0,this.stepSource,this.pin,this.route=const [],this.lastMessage,this.fallbackFinishUsed=false});
  factory UserQuest.available(String questId)=>UserQuest(questId:questId,status:QuestStatus.available);
  factory UserQuest.fromMap(String questId, Map<String,dynamic> m){
    final s=(m['status']??'available').toString();
    final status=s=='completed'?QuestStatus.completed:s=='ongoing'?QuestStatus.ongoing:QuestStatus.available;
    final routeRaw=(m['route'] as List?)??[]; final route=routeRaw.whereType<Map>().map((e)=>GpsSample.fromMap(Map<String,dynamic>.from(e))).toList();
    return UserQuest(questId:questId,status:status,progressPercent:(m['progressPercent']??0 as num).toInt(),startedAtMs:(m['startedAtMs'] as num?)?.toInt(),completedAtMs:(m['completedAtMs'] as num?)?.toInt(),distanceM:(m['distanceM']??0).toDouble(),steps:(m['steps']??0 as num).toInt(),stepSource:m['stepSource']?.toString(),pin:m['pin']!=null?PinEvidence.fromMap(Map<String,dynamic>.from(m['pin'])):null,route:route,lastMessage:m['lastMessage']?.toString(),fallbackFinishUsed:(m['fallbackFinishUsed']??false)==true);
  }
  Map<String,dynamic> toMap()=>{'status':status.name,'progressPercent':progressPercent,'startedAtMs':startedAtMs,'completedAtMs':completedAtMs,'distanceM':distanceM,'steps':steps,'stepSource':stepSource,'pin':pin?.toMap(),'route':route.map((e)=>e.toMap()).toList(),'lastMessage':lastMessage,'fallbackFinishUsed':fallbackFinishUsed};
  UserQuest copyWith({QuestStatus? status,int? progressPercent,int? startedAtMs,int? completedAtMs,double? distanceM,int? steps,String? stepSource,PinEvidence? pin,List<GpsSample>? route,String? lastMessage,bool? fallbackFinishUsed})=>UserQuest(questId:questId,status:status??this.status,progressPercent:progressPercent??this.progressPercent,startedAtMs:startedAtMs??this.startedAtMs,completedAtMs:completedAtMs??this.completedAtMs,distanceM:distanceM??this.distanceM,steps:steps??this.steps,stepSource:stepSource??this.stepSource,pin:pin??this.pin,route:route??this.route,lastMessage:lastMessage??this.lastMessage,fallbackFinishUsed:fallbackFinishUsed??this.fallbackFinishUsed);
}
