import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  Stream<User?> authState() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<User> ensureAnonymous() async {
    final existing = _auth.currentUser;
    if (existing != null) { await _ensureUserDoc(existing.uid); return existing; }
    final cred = await _auth.signInAnonymously();
    final user = cred.user!;
    await _ensureUserDoc(user.uid);
    return user;
  }

  Future<void> _ensureUserDoc(String uid) async {
    final ref = _db.collection('users').doc(uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({'xp':0,'createdAtMs':DateTime.now().millisecondsSinceEpoch,'updatedAtMs':DateTime.now().millisecondsSinceEpoch});
    }
  }
}
