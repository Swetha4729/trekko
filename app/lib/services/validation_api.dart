import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/quest.dart';
import '../models/user_quest.dart';

class ValidationApi {
  Future<Map<String,dynamic>> validate({required String userId, required Quest quest, required UserQuest uq, required GpsSample currentGps, bool useFallbackFinish=false}) async {
    final uri = Uri.parse('${AppConfig.backendBaseUrl}/validate');
    final body = {
      'user_id': userId,
      'quest_id': quest.id,
      'client_progress_percent': uq.progressPercent,
      'current_gps': currentGps.toMap(),
      'pin': uq.pin?.toMap(),
      'route_points': uq.route.map((e)=>e.toMap()).toList(),
      'distance_m': uq.distanceM,
      'steps': uq.steps,
      'step_source': uq.stepSource ?? 'health_connect',
      'quest_start_ms': uq.startedAtMs,
      'quest_end_ms': DateTime.now().millisecondsSinceEpoch,
      'idempotency_key': '$userId:${quest.id}:${uq.startedAtMs ?? 'na'}',
      'use_fallback_finish': useFallbackFinish,
    };
    try {
      final resp = await http.post(uri, headers: {'Content-Type':'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 90));
      Map<String,dynamic> data;
      try {
        data = jsonDecode(resp.body) as Map<String,dynamic>;
      } catch (_) {
        data = {'detail': resp.body};
      }
      if (resp.statusCode >= 200 && resp.statusCode < 300) return data;
      return {'ok': false, 'status':'error', 'message': data['detail']?.toString() ?? 'Validation failed', 'details': data};
    } catch (e) {
      return {'ok': false, 'status':'error', 'message':'Cannot reach validation server. Check internet and try again. ($e)', 'details': <String,dynamic>{}};
    }
  }
}
