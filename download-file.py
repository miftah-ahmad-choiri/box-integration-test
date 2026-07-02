from box_sdk_gen import BoxClient, BoxDeveloperTokenAuth
import os

# ==========================================
# CONFIGURATION
# ==========================================

TOKEN = "iIJDRmfJbFLurXt3z0dY5mEWps3bOrqm"

BOX_FOLDER_PATH = "/Lenovo-Ticketing-System-Development/Lenovo-Apps/Download"
EXCEL_FILE_NAME = "test-dashboard-file2.xlsx"

DOWNLOAD_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "downloads")

# ==========================================
# CONNECT TO BOX
# ==========================================

auth = BoxDeveloperTokenAuth(token=TOKEN)
client = BoxClient(auth=auth)

user = client.users.get_user_me()

print(f"Connected as: {user.name}")
print(f"User ID: {user.id}")

# ==========================================
# GET FOLDER ID FROM PATH
# ==========================================

def get_folder_id_by_path(client, path):

    current_folder_id = "0"  # Box root folder

    folders = [x for x in path.strip("/").split("/") if x]

    for folder_name in folders:

        items = client.folders.get_folder_items(current_folder_id)

        found = None

        for item in items.entries:

            if (
                str(item.type).lower().find("folder") >= 0
                and item.name == folder_name
            ):
                found = item.id
                break

        if not found:
            raise Exception(
                f"Folder not found: {folder_name}"
            )

        current_folder_id = found

    return current_folder_id

# ==========================================
# FIND TARGET FOLDER
# ==========================================

folder_id = get_folder_id_by_path(
    client,
    BOX_FOLDER_PATH
)

print(f"Folder ID: {folder_id}")

# ==========================================
# FIND EXCEL FILE
# ==========================================

items = client.folders.get_folder_items(folder_id)

target_file = None

for item in items.entries:

    if (
        str(item.type).lower().find("file") >= 0
        and item.name == EXCEL_FILE_NAME
    ):
        target_file = item
        break

if target_file is None:
    raise Exception(
        f"File not found: {EXCEL_FILE_NAME}"
    )

print(f"Found file: {target_file.name}")
print(f"File ID: {target_file.id}")

# ==========================================
# DOWNLOAD FILE
# ==========================================

os.makedirs(DOWNLOAD_DIR, exist_ok=True)

content = client.downloads.download_file(
    target_file.id
)

local_file = os.path.join(
    DOWNLOAD_DIR,
    target_file.name
)

with open(local_file, "wb") as f:
    for chunk in content:
        f.write(chunk)

print()
print("Download completed")
print("Saved to:")
print(local_file)