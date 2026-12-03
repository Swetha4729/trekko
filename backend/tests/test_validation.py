import time
from app.models import ValidationRequest, GpsPoint, PinEvidence
from app.validation import validate_request, ValidationError

NOW=int(time.time()*1000)

def mk_req(**kw):
    base=dict(user_id='u1',quest_id='RUN-01',current_gps=GpsPoint(lat=12.0,lng=77.0,accuracy_m=10,timestamp_ms=NOW),route_points=[],distance_m=0,steps=0,step_source='health_connect',quest_start_ms=NOW-600000,quest_end_ms=NOW,client_progress_percent=0)
    base.update(kw)
    return ValidationRequest(**base)

def test_run_quest_pass():
    quest={"type":"run","xpReward":100,"requirements":{"distance_m":1000,"steps":1200}}
    uq={"status":"ongoing","startedAtMs":NOW-600000}
    req=mk_req(distance_m=1200, steps=1300, client_progress_percent=100)
    res=validate_request(req, quest, uq)
    assert res["already_completed"] is False

def test_run_quest_insufficient_steps_fails():
    quest={"type":"run","xpReward":100,"requirements":{"distance_m":1000,"steps":1200}}
    uq={"status":"ongoing","startedAtMs":NOW-600000}
    req=mk_req(distance_m=1200, steps=900, client_progress_percent=95)
    try:
        validate_request(req, quest, uq)
        assert False, "should fail"
    except ValidationError as e:
        assert "Step requirement" in str(e)

def test_fallback_finish_allows_step_issue_near_completion():
    quest={"type":"run","xpReward":100,"requirements":{"distance_m":1000,"steps":1200}}
    uq={"status":"ongoing","startedAtMs":NOW-600000}
    req=mk_req(distance_m=1200, steps=0, client_progress_percent=90, use_fallback_finish=True)
    res=validate_request(req, quest, uq)
    assert res["details"]["requirements"]["steps"]["fallback_used"] is True

def test_cafe_geofence_pass():
    quest={"type":"cafe","xpReward":80,"target":{"lat":12.0,"lng":77.0},"requirements":{"radius_m":50}}
    uq={"status":"ongoing","startedAtMs":NOW-600000}
    req=mk_req(pin=PinEvidence(lat=12.0001,lng=77.0001,accuracy_m=10,timestamp_ms=NOW), current_gps=GpsPoint(lat=12.0001,lng=77.0001,accuracy_m=10,timestamp_ms=NOW))
    res=validate_request(req, quest, uq)
    assert res["already_completed"] is False

def test_cafe_out_of_radius_fails():
    quest={"type":"cafe","xpReward":80,"target":{"lat":12.0,"lng":77.0},"requirements":{"radius_m":50}}
    uq={"status":"ongoing","startedAtMs":NOW-600000}
    req=mk_req(pin=PinEvidence(lat=12.01,lng=77.01,accuracy_m=10,timestamp_ms=NOW), current_gps=GpsPoint(lat=12.01,lng=77.01,accuracy_m=10,timestamp_ms=NOW))
    try:
        validate_request(req, quest, uq)
        assert False
    except ValidationError as e:
        assert "geofence" in str(e).lower() or "Location check-in" in str(e)
