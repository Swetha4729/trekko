# PoGetIt - GPS Quest Validation & Step Counting Prototype

Industry-oriented prototype implementing the PoGetIt spec: Flutter Android app + FastAPI validation backend + Firebase Auth/Firestore.

## What?s implemented
- **Flutter Android app** (`app/`) using **shadcn_ui** components and **Feather icons**.
- **Firebase Anonymous Auth** + unique user identity.
- **Firestore dynamic quest loading** with seeded 4 quests (RUN-01/02, CAFE-01/02).
- **Quest states**: Available / Ongoing / Completed with filters/sections.
- **Quest cards**: title, requirements, 0-100% progress + bar, XP, actions, validation feedback.
- **GPS tracking**: foreground stream, accuracy/jump/speed filtering, distance accumulation.
- **OSM pin picker**: lightweight OpenStreetMap map for pin confirmation; pin saved with coordinates/timestamp/accuracy/quest/user context.
- **Health Connect steps**: reads step count for active quest window; explicit permission handling; unavailable/denied surfaced; no fabricated steps.
- **Fallback finish**: enabled at 85-99% when steps appear unreliable (explicit user action; backend records fallback usage).
- **FastAPI backend** (`backend/`) validates evidence, enforces freshness/radius/thresholds, awards XP **once** atomically with completion transaction.
- **Tests**: pytest backend rule tests.

## Repo structure
- `app/` - Flutter Android app
- `backend/` - FastAPI validation service
- `README.md` - this file

## Prerequisites
- Flutter stable (Dart 3.10+), Android SDK/Studio, real Android device recommended.
- Python 3.11+.
- Firebase project with Anonymous Auth and Firestore enabled.
- Health Connect installed/available on test device (Android 14+ usually built-in; older may require Health Connect app).

## Firebase setup
1. Create Firebase project; enable **Authentication > Anonymous** and **Firestore**.
2. Android app id: `com.pogetit.pogetit`.
3. Add Android app in Firebase console and download `google-services.json` to `app/android/app/google-services.json`.
4. (FlutterFire option) You can run `flutterfire configure` to generate `firebase_options.dart`; current bootstrap uses default `Firebase.initializeApp()` which works with native config files.
5. Create Firestore collections by running app once (it seeds quests if missing) or create manually.
6. Backend: create service account key JSON; place as `backend/serviceAccountKey.json` or set env var.

## Backend setup
```bash
cd backend
python -m venv .venv
# Windows: .venv\Scriptsctivate
pip install -r requirements.txt
copy .env.example .env  # set FIREBASE_CREDENTIALS_PATH / PROJECT_ID
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Health: `GET http://localhost:8000/health`  
Validate: `POST http://localhost:8000/validate`

## App setup
```bash
cd app
flutter pub get
flutter run --dart-define=BACKEND_BASE_URL=http://10.0.2.2:8000
```
- Android emulator uses `10.0.2.2` to reach host machine. For physical device, use your machine LAN IP and run backend on `0.0.0.0`.

## Permissions
- Location: fine/coarse, foreground GPS tracking.
- Activity recognition / Health Connect `READ_STEPS`.
- Internet for Firestore/backend/OSM tiles.

## Quest rules implemented
- **RUN-01**: 1km + 1200 steps. **RUN-02**: 2km + 2500 steps.
- **CAFE-01**: within 50m of seeded cafe + confirmed pin. **CAFE-02**: 500m + pin + within 50m.
- Cafe coordinates seeded in Firestore; reviewer can replace target lat/lng in quest docs.
- **No photo verification** (intentionally omitted per instruction).
- Progress = average of capped requirement ratios * 100. Can reach 100% visually but stays Ongoing until backend validation succeeds.
- 85-99% enables fallback Finish button for step-count issues.
- Pin alone not proof: backend checks fresh current GPS + pin + geofence.

## Validation & XP integrity
- Backend verifies quest active state, time window, fresh/accurate GPS, distance/steps thresholds, geofence radius.
- XP awarded only by backend, once, atomically via Firestore transaction and validation/completion records.
- Duplicate validation returns already-completed/no XP.

## Tests
Backend:
```bash
cd backend
pytest -q
```
App:
```bash
cd app
flutter analyze
flutter test
```

## Known limitations / notes
- This is a functional prototype; production hardening needed (auth rules, App Check, rate limiting, anti-spoof signals, background tracking policy).
- Health Connect availability varies by device/OS; app surfaces unavailable state and allows documented fallback-finish only near completion.
- GPS indoors can be inaccurate; app/backend reject stale/inaccurate samples.
- OSM tiles require internet; pin picker is lightweight and used only for confirmation.
- Firebase config files (`google-services.json`, service account) are not committed; add locally.

## Acceptance checklist mapping
- APK: build with `flutter build apk --release`.
- 4 seeded quests, 3 states, dynamic Firestore load.
- Real device GPS/step demo required on physical device.
- Pass/fail validation examples: out-of-radius cafe, insufficient steps/distance.
- XP persistence across restart via Firestore.
- Duplicate validation grants XP once.
