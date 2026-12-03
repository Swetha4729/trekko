from pydantic import BaseModel, Field
from typing import Optional, Literal, Any

class GpsPoint(BaseModel):
    lat: float
    lng: float
    accuracy_m: float = Field(ge=0)
    timestamp_ms: int
    speed_mps: Optional[float] = None

class PinEvidence(BaseModel):
    lat: float
    lng: float
    accuracy_m: float = Field(ge=0)
    timestamp_ms: int

class ValidationRequest(BaseModel):
    user_id: str
    quest_id: str
    client_progress_percent: Optional[int] = None
    current_gps: GpsPoint
    pin: Optional[PinEvidence] = None
    route_points: list[GpsPoint] = Field(default_factory=list)
    distance_m: Optional[float] = None
    steps: Optional[int] = None
    step_source: Optional[Literal["health_connect", "native_sensor", "unknown"]] = None
    quest_start_ms: Optional[int] = None
    quest_end_ms: Optional[int] = None
    idempotency_key: Optional[str] = None
    use_fallback_finish: bool = False

class ValidationResponse(BaseModel):
    ok: bool
    status: Literal["completed", "rejected", "already_completed", "error"]
    awarded_xp: int = 0
    total_xp: Optional[int] = None
    message: str
    details: dict[str, Any] = Field(default_factory=dict)
