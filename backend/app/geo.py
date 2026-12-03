import math
from .models import GpsPoint
from .config import settings

def haversine_m(lat1, lon1, lat2, lon2):
    R = 6371000.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dphi/2)**2 + math.cos(phi1)*math.cos(phi2)*math.sin(dl/2)**2
    return 2*R*math.atan2(math.sqrt(a), math.sqrt(1-a))

def is_fix_fresh(point: GpsPoint, now_ms: int) -> bool:
    age = (now_ms - point.timestamp_ms) / 1000.0
    return age <= settings.gps_fix_max_age_seconds and point.timestamp_ms <= now_ms + 30000

def is_fix_accurate(point: GpsPoint, max_accuracy_m: float | None = None) -> bool:
    limit = max_accuracy_m if max_accuracy_m is not None else settings.gps_max_accuracy_m
    return point.accuracy_m <= limit

def calculate_route_distance_m(points: list[GpsPoint]) -> tuple[float, list[str]]:
    if len(points) < 2:
        return 0.0, []
    pts = sorted(points, key=lambda p: p.timestamp_ms)
    dist = 0.0
    warnings = []
    for a, b in zip(pts, pts[1:]):
        dt = (b.timestamp_ms - a.timestamp_ms) / 1000.0
        if dt <= 0:
            warnings.append("Non-increasing GPS timestamps ignored")
            continue
        d = haversine_m(a.lat, a.lng, b.lat, b.lng)
        speed = d / dt
        if a.accuracy_m > settings.gps_max_accuracy_m or b.accuracy_m > settings.gps_max_accuracy_m:
            warnings.append("Low-accuracy GPS sample excluded")
            continue
        if d > settings.gps_max_jump_m and speed > settings.gps_max_speed_mps:
            warnings.append("Implausible GPS jump excluded")
            continue
        if speed > settings.gps_max_speed_mps * 2:
            warnings.append("Implausible GPS speed excluded")
            continue
        dist += d
    return dist, warnings
