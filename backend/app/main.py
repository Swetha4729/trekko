import os, time
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from firebase_admin import firestore
from .models import ValidationRequest, ValidationResponse
from .validation import validate_request, ValidationError
from .config import settings

app = FastAPI(title="PoGetIt Validation API", version="0.1.0")
origins = [o.strip() for o in settings.allowed_origins.split(",")] if settings.allowed_origins else ["*"]
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

def get_db_or_503():
    try:
        from .firebase import get_db
        return get_db()
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"Backend/Firebase unavailable: {e}")

@app.get("/health")
def health():
    return {"ok": True, "service": "pogetit-backend"}

@app.post("/validate", response_model=ValidationResponse)
def validate(req: ValidationRequest):
    db = get_db_or_503()
    user_ref = db.collection("users").document(req.user_id)
    quest_ref = db.collection("quests").document(req.quest_id)
    uq_ref = user_ref.collection("userQuests").document(req.quest_id)
    validation_id = req.idempotency_key or f"{req.user_id}:{req.quest_id}:{req.quest_start_ms or 'na'}"
    v_ref = user_ref.collection("validations").document(validation_id)

    @firestore.transactional
    def _tx(transaction):
        quest_snap = quest_ref.get(transaction=transaction)
        user_snap = user_ref.get(transaction=transaction)
        uq_snap = uq_ref.get(transaction=transaction)
        v_snap = v_ref.get(transaction=transaction)

        quest = quest_snap.to_dict() if quest_snap.exists else None
        user = user_snap.to_dict() if user_snap.exists else {"xp": 0}
        uq = uq_snap.to_dict() if uq_snap.exists else None

        if v_snap.exists:
            v = v_snap.to_dict() or {}
            if v.get("status") == "completed":
                return ValidationResponse(ok=True, status="already_completed", awarded_xp=0, total_xp=user.get("xp",0), message="Quest already validated; XP not awarded again.", details=v.get("details",{}))
        if uq and uq.get("status") == "completed":
            return ValidationResponse(ok=True, status="already_completed", awarded_xp=0, total_xp=user.get("xp",0), message="Quest already completed.", details={"completion": uq.get("completionRecord")})

        try:
            result = validate_request(req, quest or {}, uq)
        except ValidationError as e:
            vr = {
                "status": "rejected", "message": str(e), "details": e.details,
                "questId": req.quest_id, "userId": req.user_id, "updatedAtMs": int(time.time()*1000),
                "evidence": req.model_dump(),
            }
            transaction.set(v_ref, vr, merge=True)
            if uq_snap.exists:
                transaction.set(uq_ref, {"lastValidation": vr, "status": "ongoing"}, merge=True)
            return ValidationResponse(ok=False, status="rejected", awarded_xp=0, total_xp=user.get("xp",0), message=str(e), details=e.details)

        if result.get("already_completed"):
            return ValidationResponse(ok=True, status="already_completed", awarded_xp=0, total_xp=user.get("xp",0), message="Quest already completed.", details=result.get("details",{}))

        xp_reward = int((quest or {}).get("xpReward", 0))
        now_ms = int(time.time()*1000)
        completion_record = {
            "questId": req.quest_id, "userId": req.user_id, "completedAtMs": now_ms,
            "awardedXp": xp_reward, "validationId": validation_id, "evidenceSummary": {
                "distance_m": result["details"].get("computed_distance_m"),
                "steps": req.steps, "step_source": req.step_source,
                "pin": req.pin.model_dump() if req.pin else None,
                "current_gps": req.current_gps.model_dump(),
            }, "details": result["details"],
        }
        new_total_xp = int(user.get("xp", 0)) + xp_reward
        transaction.set(user_ref, {"xp": new_total_xp, "updatedAtMs": now_ms}, merge=True)
        transaction.set(uq_ref, {
            "status": "completed", "progressPercent": 100, "completedAtMs": now_ms,
            "awardedXp": xp_reward, "completionRecord": completion_record, "lastValidation": {"status":"completed","message":"Validated"},
        }, merge=True)
        transaction.set(v_ref, {"status":"completed","message":"Quest validated","details":result["details"],"awardedXp":xp_reward,"questId":req.quest_id,"userId":req.user_id,"completedAtMs":now_ms,"evidence":req.model_dump()}, merge=True)
        return ValidationResponse(ok=True, status="completed", awarded_xp=xp_reward, total_xp=new_total_xp, message="Quest validated and XP awarded.", details=result["details"])

    transaction = db.transaction()
    try:
        return _tx(transaction)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Validation failed: {e}")
