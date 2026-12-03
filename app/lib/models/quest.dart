class QuestTarget { final double lat; final double lng; const QuestTarget({required this.lat, required this.lng});
  factory QuestTarget.fromMap(Map<String,dynamic>? m)=>QuestTarget(lat:(m?['lat']??0).toDouble(), lng:(m?['lng']??0).toDouble());
  Map<String,dynamic> toMap()=>{'lat':lat,'lng':lng}; }

class QuestRequirements { final double? distanceM; final int? steps; final double? radiusM; final bool geofence;
  const QuestRequirements({this.distanceM,this.steps,this.radiusM,this.geofence=false});
  factory QuestRequirements.fromMap(Map<String,dynamic>? m)=>QuestRequirements(
    distanceM: (m?['distance_m']??m?['distanceM'])?.toDouble(),
    steps: (m?['steps'] as num?)?.toInt(),
    radiusM: (m?['radius_m']??m?['radiusM'])?.toDouble(),
    geofence: (m?['geofence']??false)==true,
  );
  Map<String,dynamic> toMap()=>{ if(distanceM!=null)'distance_m':distanceM, if(steps!=null)'steps':steps, if(radiusM!=null)'radius_m':radiusM, 'geofence':geofence };
}

class Quest {
  final String id; final String title; final String description; final String type; final int xpReward; final QuestRequirements requirements; final QuestTarget? target; final bool active;
  const Quest({required this.id,required this.title,required this.description,required this.type,required this.xpReward,required this.requirements,this.target,this.active=true});
  factory Quest.fromMap(String id, Map<String,dynamic> m)=>Quest(
    id:id,
    title:(m['title']??id).toString(),
    description:(m['description']??'').toString(),
    type:(m['type']??'run').toString(),
    xpReward:(m['xpReward']??m['xp']??0 as num).toInt(),
    requirements:QuestRequirements.fromMap(Map<String,dynamic>.from(m['requirements']??{})),
    target: m['target']!=null ? QuestTarget.fromMap(Map<String,dynamic>.from(m['target'])) : null,
    active:(m['active']??true)==true,
  );
  Map<String,dynamic> toMap()=>{'title':title,'description':description,'type':type,'xpReward':xpReward,'requirements':requirements.toMap(),'target':target?.toMap(),'active':active};
}
