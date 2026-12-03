import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/quest_repository.dart';
import '../services/location_service.dart';
import '../services/health_service.dart';
import '../services/validation_api.dart';
import '../services/tracking_service.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';

final authServiceProvider = Provider((ref)=>AuthService());
final questRepositoryProvider = Provider((ref)=>QuestRepository());
final locationServiceProvider = Provider((ref)=>LocationService());
final healthServiceProvider = Provider((ref)=>HealthService());
final validationApiProvider = Provider((ref)=>ValidationApi());
final trackingServiceProvider = ChangeNotifierProvider((ref)=>TrackingService(
  repo: ref.watch(questRepositoryProvider),
  location: ref.watch(locationServiceProvider),
  health: ref.watch(healthServiceProvider),
));

final authStateProvider = StreamProvider<User?>((ref)=>ref.watch(authServiceProvider).authState());
final questsProvider = StreamProvider<List<Quest>>((ref)=>ref.watch(questRepositoryProvider).watchQuests());
final userQuestsProvider = StreamProvider<Map<String,UserQuest>>((ref){
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user==null) return const Stream.empty();
  return ref.watch(questRepositoryProvider).watchUserQuests(user.uid);
});
final xpProvider = StreamProvider<int>((ref){
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user==null) return const Stream.empty();
  return ref.watch(questRepositoryProvider).watchXp(user.uid);
});
