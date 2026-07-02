"""
Flask backend — receives a file from the Flutter app and uploads it to Box.

Usage:
    pip install -r requirements.txt
    python app.py

Credentials are loaded from flask_backend/.env — never hard-code them here.
"""

import os
from pathlib import Path

from dotenv import load_dotenv
from flask import Flask, request, jsonify
from flask_cors import CORS
from box_sdk_gen import (
    BoxClient,
    BoxDeveloperTokenAuth,
    CreateFolderParent,
    UploadFileAttributes,
    UploadFileAttributesParentField,
)
from box_sdk_gen.box.errors import BoxAPIError

# ─────────────────────────────────────────────────────────────────────────────
# CONFIG — loaded from .env, no secrets in source code
# ─────────────────────────────────────────────────────────────────────────────

load_dotenv(Path(__file__).parent / ".env")

BOX_TOKEN     = os.environ["BOX_TOKEN"]           # required — fails fast if missing
BOX_FOLDER_ID = os.getenv("BOX_FOLDER_ID", "0")   # "0" = Box root

# Local folder where received files are kept (flask_backend/uploads/)
UPLOAD_DIR = Path(__file__).parent / "uploads"

# ─────────────────────────────────────────────────────────────────────────────
# FLASK APP
# ─────────────────────────────────────────────────────────────────────────────

app = Flask(__name__)
CORS(app)   # allow requests from the Flutter web app (localhost)

# ── Box client (lazy-initialised once per process) ───────────────────────────
_box_client: BoxClient | None = None


def get_box_client() -> BoxClient:
    global _box_client
    if _box_client is None:
        auth = BoxDeveloperTokenAuth(token=BOX_TOKEN)
        _box_client = BoxClient(auth=auth)
    return _box_client


# ─────────────────────────────────────────────────────────────────────────────
# ROUTES
# ─────────────────────────────────────────────────────────────────────────────

@app.route("/health", methods=["GET"])
def health():
    """Simple liveness check — Flutter app can ping this first."""
    return jsonify({"status": "ok"}), 200


def get_or_create_folder(client: BoxClient, folder_name: str, parent_id: str) -> str:
    """
    Create a Box folder named `folder_name` inside `parent_id`.
    If it already exists (HTTP 409), reuse it.
    Returns the folder ID.
    """
    try:
        folder = client.folders.create_folder(
            name=folder_name,
            parent=CreateFolderParent(id=parent_id),
        )
        return folder.id
    except BoxAPIError as e:
        if e.response_info.status_code == 409:
            # Folder already exists — extract its ID from the conflict info.
            folder_id = e.response_info.body["context_info"]["conflicts"][0]["id"]
            return folder_id
        raise


@app.route("/upload", methods=["POST"])
def upload():
    """
    Expects a multipart/form-data POST with:
      - file        (required) – the file to upload
      - folder_name (optional) – name of a sub-folder to create/reuse both
                                  locally (uploads/<folder_name>/) and on Box

    Local save path:   flask_backend/uploads/<folder_name>/<filename>
    Box destination:   BOX_FOLDER_ID / <folder_name> / <filename>
    """
    if "file" not in request.files:
        return jsonify({"error": "No file field in request"}), 400

    uploaded = request.files["file"]

    if uploaded.filename == "":
        return jsonify({"error": "Empty filename"}), 400

    # werkzeug guarantees filename is a non-empty str at this point.
    safe_filename: str = uploaded.filename  # type: ignore[assignment]
    folder_name = request.form.get("folder_name", "").strip()

    # ── Save file locally ────────────────────────────────────────────────────
    if folder_name:
        local_dir = UPLOAD_DIR / folder_name
    else:
        local_dir = UPLOAD_DIR

    local_dir.mkdir(parents=True, exist_ok=True)
    local_path = local_dir / safe_filename
    uploaded.save(local_path)

    # ── Upload to Box ────────────────────────────────────────────────────────
    try:
        client = get_box_client()

        if folder_name:
            target_folder_id = get_or_create_folder(client, folder_name, BOX_FOLDER_ID)
            folder_info = f'"{folder_name}"'
        else:
            target_folder_id = BOX_FOLDER_ID
            folder_info = "root folder"

        with open(local_path, "rb") as f:
            result = client.uploads.upload_file(
                attributes=UploadFileAttributes(
                    name=safe_filename,
                    parent=UploadFileAttributesParentField(id=target_folder_id),
                ),
                file=f,
            )

        assert result.entries is not None
        box_file = result.entries[0]

        return jsonify(
            {
                "message": f'"{box_file.name}" saved locally and uploaded to Box folder {folder_info}.',
                "box_file_id": box_file.id,
                "box_file_name": box_file.name,
                "box_folder_id": target_folder_id,
                "box_folder_name": folder_name or None,
                "local_path": str(local_path),
            }
        ), 200

    except BoxAPIError as e:
        return jsonify({"error": f"Box API error: {e.message}"}), 500

    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ─────────────────────────────────────────────────────────────────────────────
# ENTRY POINT
# ─────────────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    # host="0.0.0.0" → reachable from a physical device on the same network.
    app.run(host="0.0.0.0", port=5000, debug=True)
