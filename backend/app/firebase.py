import base64
import json

import firebase_admin
from firebase_admin import credentials, firestore
from .config import settings

_app = None

def _build_credentials():
    if settings.firebase_credentials_b64:
        raw = base64.b64decode(settings.firebase_credentials_b64.strip()).decode("utf-8")
        return credentials.Certificate(json.loads(raw))
    if settings.firebase_credentials_json:
        return credentials.Certificate(json.loads(settings.firebase_credentials_json))
    return credentials.Certificate(settings.firebase_credentials_path)

def get_app():
    global _app
    if _app:
        return _app
    if firebase_admin._apps:
        _app = firebase_admin.get_app()
        return _app
    cred = _build_credentials()
    options = {}
    if settings.firebase_project_id:
        options["projectId"] = settings.firebase_project_id
    _app = firebase_admin.initialize_app(cred, options or None)
    return _app

def get_db():
    get_app()
    return firestore.client()
