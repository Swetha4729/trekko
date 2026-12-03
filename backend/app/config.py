from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    firebase_credentials_path: str = "serviceAccountKey.json"
    firebase_credentials_b64: str | None = None
    firebase_credentials_json: str | None = None
    firebase_project_id: str | None = None
    allowed_origins: str = "*"
    gps_max_accuracy_m: float = 50.0
    gps_max_jump_m: float = 150.0
    gps_max_speed_mps: float = 8.0
    gps_fix_max_age_seconds: int = 120
    default_geofence_radius_m: float = 50.0

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

settings = Settings()
