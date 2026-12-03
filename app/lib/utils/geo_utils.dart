import 'dart:math';
import '../models/user_quest.dart';
import '../config/app_config.dart';

class GeoUtils {
  static double haversineM(double lat1,double lon1,double lat2,double lon2){
    const r=6371000.0; final dLat=_deg(lat2-lat1); final dLon=_deg(lon2-lon1);
    final a=sin(dLat/2)*sin(dLat/2)+cos(_deg(lat1))*cos(_deg(lat2))*sin(dLon/2)*sin(dLon/2);
    return 2*r*atan2(sqrt(a), sqrt(1-a));
  }
  static double _deg(double d)=>d*pi/180.0;

  static bool isFresh(GpsSample s, {int? nowMs, int maxAgeSeconds = AppConfig.gpsFixMaxAgeSeconds}) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final age=(now-s.timestampMs)/1000.0;
    return age<=maxAgeSeconds && s.timestampMs <= now + 30000;
  }
  static bool isAccurate(GpsSample s,{double maxAccuracy=AppConfig.gpsMaxAccuracyM})=>s.accuracyM<=maxAccuracy;

  static double computeRouteDistanceM(List<GpsSample> points){
    if(points.length<2) return 0; final pts=[...points]..sort((a,b)=>a.timestampMs.compareTo(b.timestampMs));
    double dist=0;
    for(var i=0;i<pts.length-1;i++){ final a=pts[i], b=pts[i+1]; final dt=(b.timestampMs-a.timestampMs)/1000.0; if(dt<=0) continue;
      final d=haversineM(a.lat,a.lng,b.lat,b.lng); final speed=d/dt;
      if(a.accuracyM>AppConfig.gpsMaxAccuracyM || b.accuracyM>AppConfig.gpsMaxAccuracyM) continue;
      if(d>AppConfig.gpsMaxJumpM && speed>AppConfig.gpsMaxSpeedMps) continue;
      if(speed>AppConfig.gpsMaxSpeedMps*2) continue;
      dist+=d;
    }
    return dist;
  }
}
