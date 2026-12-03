import time
from typing import Any
from .models import ValidationRequest
from .geo import haversine_m, is_fix_fresh, is_fix_accurate, calculate_route_distance_m
from .config import settings

class ValidationError(Exception):
    def __init__(self, message: str, details: dict[str, Any] | None = None):
        super().__init__(message)
        self.details = details or {}

def _req(quest: dict, key: str, default=None):
    req = quest.get("requirements", {}) or {}
    return req.get(key, default)

def validate_request(req: ValidationRequest, quest: dict, user_quest: dict | None) -> dict[str, Any]:
    now_ms = int(time.time() * 1000)
    details: dict[str, Any] = {"warnings": []}

    if not quest:
        raise ValidationError("Quest not found")
    if not user_quest:
        raise ValidationError("Quest has not been started")
    status = user_quest.get("status")
    if status == "completed":
        return {"already_completed": True, "details": {"status": status}}
    if status != "ongoing":
        raise ValidationError(f"Quest is not active (status={status})")

    if not is_fix_fresh(req.current_gps, now_ms):
        raise ValidationError("Current GPS fix is stale or invalid")
    if not is_fix_accurate(req.current_gps):
        raise ValidationError("Current GPS accuracy is too low", {"accuracy_m": req.current_gps.accuracy_m})

    start_ms = req.quest_start_ms or user_quest.get("startedAtMs")
    end_ms = req.quest_end_ms or now_ms
    if not start_ms:
        raise ValidationError("Missing quest start time")
    if end_ms < start_ms:
        raise ValidationError("Invalid quest time window")
    details["time_window_ms"] = {"start": start_ms, "end": end_ms}

    req_type = (quest.get("type") or "").lower()
    requirements = quest.get("requirements", {}) or {}
    result_requirements = {}

    route_dist, warnings = calculate_route_distance_m(req.route_points)
    details["warnings"].extend(warnings)
    client_dist = req.distance_m or 0.0
    distance_m = max(route_dist, client_dist) if req.route_points else client_dist
    details["computed_distance_m"] = round(distance_m, 2)

    if "distance_m" in requirements:
        target = float(requirements.get("distance_m") or 0)
        ok = distance_m >= target - 1.0
        result_requirements["distance_m"] = {"target": target, "actual": distance_m, "ok": ok}
        if not ok:
            raise ValidationError("Distance requirement not met", result_requirements["distance_m"])

    if "steps" in requirements:
        target = int(requirements.get("steps") or 0)
        steps = int(req.steps or 0)
        source = req.step_source or "unknown"
        if source == "unknown":
            details["warnings"].append("Step source unknown")
        # Fallback finish allowed only near completion and only for step-count issues
        client_progress = req.client_progress_percent or 0
        fallback_allowed = bool(req.use_fallback_finish and 85 <= client_progress < 100)
        ok = steps >= target
        if not ok and fallback_allowed:
            details["warnings"].append("Fallback finish used due to step counting issue; steps requirement waived by explicit user action")
            ok = True
        result_requirements["steps"] = {"target": target, "actual": steps, "ok": ok, "source": source, "fallback_used": bool((not steps >= target) and fallback_allowed)}
        if not ok:
            raise ValidationError("Step requirement not met", result_requirements["steps"])

    if req_type == "cafe" or requirements.get("geofence"):
        target = quest.get("target", {}) or {}
        tlat, tlng = target.get("lat"), target.get("lng")
        if tlat is None or tlng is None:
            raise ValidationError("Quest target coordinates missing")
        radius = float(requirements.get("radius_m") or settings.default_geofence_radius_m)
        if not req.pin:
            raise ValidationError("Pin confirmation required")
        if not is_fix_fresh(req.pin, now_ms):
            raise ValidationError("Pin timestamp is stale")
        # Pin alone is not proof: compare pin and fresh current GPS to target
        pin_dist = haversine_m(req.pin.lat, req.pin.lng, float(tlat), float(tlng))
        gps_dist = haversine_m(req.current_gps.lat, req.current_gps.lng, float(tlat), float(tlng))
        pin_gps_dist = haversine_m(req.pin.lat, req.pin.lng, req.current_gps.lat, req.current_gps.lng)
        pin_ok = pin_dist <= radius and gps_dist <= radius and pin_gps_dist <= max(100.0, req.current_gps.accuracy_m + req.pin.accuracy_m + 25)
        result_requirements["geofence"] = {
            "target": {"lat": tlat, "lng": tlng, "radius_m": radius},
            "pin_distance_m": round(pin_dist,2), "gps_distance_m": round(gps_dist,2),
            "pin_gps_distance_m": round(pin_gps_dist,2), "ok": pin_ok
        }
        if not pin_ok:
            raise ValidationError("Location check-in failed: must be within geofence with fresh GPS and confirmed pin", result_requirements["geofence"])

    details["requirements"] = result_requirements
    details["validated_at_ms"] = now_ms
    return {"already_completed": False, "details": details}
