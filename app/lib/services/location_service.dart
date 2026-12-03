import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/user_quest.dart';

class LocationService {

  Future<bool> ensurePermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return false;

    // Notification (Android 13+) so the foreground-service notice is visible,
    // and best-effort upgrade to background location.
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      if (permission == LocationPermission.whileInUse) {
        await Permission.locationAlways.request();
      }
    } catch (_) {}

    return true;
  }

  Future<GpsSample?> getCurrentFix() async {
    final ok = await ensurePermission();
    if (!ok) return null;
    final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.best));
    return GpsSample(lat: pos.latitude, lng: pos.longitude, accuracyM: pos.accuracy, timestampMs: pos.timestamp.millisecondsSinceEpoch, speedMps: pos.speed);
  }

  Stream<GpsSample> trackStream() {
    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Trekko is tracking your quest',
          notificationText: 'Recording your GPS route and steps in the background.',
          notificationChannelName: 'Quest tracking',
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
    ).map(
      (p)=>GpsSample(lat:p.latitude,lng:p.longitude,accuracyM:p.accuracy,timestampMs:p.timestamp.millisecondsSinceEpoch,speedMps:p.speed)
    );
  }
}
