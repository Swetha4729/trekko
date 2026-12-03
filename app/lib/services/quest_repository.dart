import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';

class QuestRepository {
  final _db = FirebaseFirestore.instance;
  Stream<List<Quest>> watchQuests() => _db.collection('quests').where('active', isEqualTo: true).snapshots().map(
    (s)=>s.docs.map((d)=>Quest.fromMap(d.id, d.data())).toList()..sort((a,b)=>a.id.compareTo(b.id))
  );

  Stream<Map<String, UserQuest>> watchUserQuests(String uid) => _db.collection('users').doc(uid).collection('userQuests').snapshots().map(
    (s)=>{for (final d in s.docs) d.id: UserQuest.fromMap(d.id, d.data())}
  );

  Stream<int> watchXp(String uid)=>_db.collection('users').doc(uid).snapshots().map((s)=>((s.data()?['xp']??0) as num).toInt());

  Future<UserQuest?> getUserQuest(String uid, String questId) async {
    final snap = await _db.collection('users').doc(uid).collection('userQuests').doc(questId).get();
    if (!snap.exists) return null;
    return UserQuest.fromMap(questId, snap.data() as Map<String,dynamic>);
  }

  Future<void> acceptQuest(String uid, Quest quest) async {
    final ref = _db.collection('users').doc(uid).collection('userQuests').doc(quest.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      final status = data?['status'];
      if (status == 'completed') return;
      if (status == 'ongoing') return;
      tx.set(ref, {
        'status':'ongoing','progressPercent':0,'startedAtMs':DateTime.now().millisecondsSinceEpoch,
        'distanceM':0,'steps':0,'route':[],'pin':null,'lastMessage':'Quest started. Track progress and validate when ready.',
        'fallbackFinishUsed':false,'updatedAtMs':DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge:true));
    });
  }

  Future<void> saveActiveSnapshot(String uid, UserQuest uq) async {
    final ref = _db.collection('users').doc(uid).collection('userQuests').doc(uq.questId);
    await ref.set(uq.toMap(), SetOptions(merge:true));
  }

  Future<void> stopQuest(String uid, String questId) async {
    final ref = _db.collection('users').doc(uid).collection('userQuests').doc(questId);
    await ref.set({
      'status':'available','progressPercent':0,'startedAtMs':null,
      'completedAtMs':null,'distanceM':0,'steps':0,'stepSource':null,
      'pin':null,'route':[],'lastMessage':'Quest stopped. You can start it again anytime.',
      'fallbackFinishUsed':false,'updatedAtMs':DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge:true));
  }
}
