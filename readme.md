# Box File Uploader

A minimal Flutter mobile app that lets users pick any file and upload it directly to **Box** through a lightweight **Flask** backend.

```
Mobile App (Flutter)  →  POST /upload (multipart)  →  Flask  →  Box SDK  →  Box Cloud
```

---

## Project Structure

```
box-integration-test/
├── flask_backend/
│   ├── app.py              ← Flask API server
│   └── requirements.txt
└── flutter_app/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── screens/
        │   └── upload_screen.dart   ← UI
        └── services/
            └── api_service.dart     ← HTTP layer (Dio)
```

---

## 1 — Flask Backend Setup

```bash
cd flask_backend

# Create virtual environment (optional but recommended)
python -m venv .venv
.venv\Scripts\activate          # Windows
# source .venv/bin/activate     # macOS/Linux

pip install -r requirements.txt
```

Edit **`app.py`** and set your credentials:

```python
BOX_TOKEN     = "YOUR_BOX_DEVELOPER_TOKEN"   # from developer.box.com
BOX_FOLDER_ID = "0"                          # "0" = Box root; change to target folder ID
```

Or set them as environment variables:

```bash
set BOX_TOKEN=your_token_here        # Windows
set BOX_FOLDER_ID=395095955339

# macOS/Linux
export BOX_TOKEN=your_token_here
export BOX_FOLDER_ID=395095955339
```

Start the server:

```bash
python app.py
# → Running on http://0.0.0.0:5000
```

### API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| `GET`  | `/health` | Liveness check — returns `{"status":"ok"}` |
| `POST` | `/upload` | Upload file to Box (`multipart/form-data`, field name: `file`) |

---

## 2 — Flutter App Setup

### Prerequisites
- Flutter SDK ≥ 3.0  ([flutter.dev](https://flutter.dev))
- Android Studio / Xcode for emulator or physical device

### Install dependencies

```bash
cd flutter_app
flutter pub get
```

### Configure the backend URL

Open [`lib/services/api_service.dart`](flutter_app/lib/services/api_service.dart) and update `_baseUrl`:

| Scenario | Value |
|----------|-------|
| Android emulator | `http://10.0.2.2:5000` *(default)* |
| iOS simulator | `http://127.0.0.1:5000` |
| Physical device (same Wi-Fi) | `http://192.168.x.x:5000` |

### Run

```bash
flutter run
```

---

## 3 — How It Works

1. User taps the dotted card → system file picker opens.
2. User taps **Upload to Box** → app sends a `multipart/form-data` POST to `/upload`.
3. Flask saves the file to a temp location, calls `box_sdk_gen` to upload it, then deletes the temp file.
4. Flutter shows a progress bar during upload and a success/error banner when done.

---

## Notes

- The Android manifest includes `android:usesCleartextTraffic="true"` to allow plain HTTP to the local dev server. **Remove this when deploying with HTTPS.**
- Developer tokens expire after 60 minutes. Use OAuth 2.0 or JWT auth for production.
