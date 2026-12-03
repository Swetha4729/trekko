import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quest.dart';

class FirebaseBootstrap {
  static Future<void> init() async {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    await seedQuestsIfMissing();
  }

  static Future<void> seedQuestsIfMissing() async {
    final db = FirebaseFirestore.instance;
    final quests = <Quest>[
      const Quest(id:'RUN-01', title:'Beginner Jog', description:'Jog/walk 1 km AND record at least 1,200 steps during the active quest.', type:'run', xpReward:100, requirements:QuestRequirements(distanceM:1000, steps:1200)),
      const Quest(id:'RUN-02', title:'Step-Up Run', description:'Cover 2 km by jogging/walking AND record at least 2,500 steps during the active quest.', type:'run', xpReward:150, requirements:QuestRequirements(distanceM:2000, steps:2500)),
      Quest(id:'CAFE-01', title:'Local Caf? Stop', description:'Reach a predefined sample caf?, pin and confirm current location within 50 m.', type:'cafe', xpReward:80, requirements:const QuestRequirements(radiusM:50, geofence:true), target:const QuestTarget(lat:12.9716, lng:77.5946)),
      Quest(id:'CAFE-02', title:'Walk for Your Coffee', description:'Walk at least 500 m, then pin and confirm arrival at a predefined sample caf? within 50 m.', type:'cafe', xpReward:120, requirements:const QuestRequirements(distanceM:500, steps:0, radiusM:50, geofence:true), target:const QuestTarget(lat:12.9750, lng:77.5990)),
    ];
    for (final q in quests) {
      final ref = db.collection('quests').doc(q.id);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set(q.toMap());
      } else {
        // merge to ensure required metadata exists, without overwriting reviewer-customized coordinates
        await ref.set({'title':q.title,'description':q.description,'type':q.type,'xpReward':q.xpReward,'requirements':q.requirements.toMap(),'active':true}, SetOptions(merge:true));
      }
    }
  }
}
