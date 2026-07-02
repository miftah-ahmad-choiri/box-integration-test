from box_sdk_gen import (
    BoxClient, BoxDeveloperTokenAuth,
    CreateFolderParent,
    UploadFileAttributes, UploadFileAttributesParentField,
)
from box_sdk_gen.box.errors import BoxAPIError

TOKEN = "z8Yv9pwluewzBADWyDhgTHPFmHox6XHL"

auth = BoxDeveloperTokenAuth(token=TOKEN)
client = BoxClient(auth=auth)

user = client.users.get_user_me()

print("Connected Successfully")
print("Name:", user.name)
print("ID:", user.id)


items = client.folders.get_folder_items("0")

for item in items.entries:
    print(f"{item.type}: {item.name} ({item.id})")


try:
    folder = client.folders.create_folder(
        name="Lenovo Ticket Test",
        parent=CreateFolderParent(id="0"),
    )
    print("Folder Created")
except BoxAPIError as e:
    if e.response_info.status_code == 409:
        folder_id = e.response_info.body["context_info"]["conflicts"][0]["id"]
        folder = client.folders.get_folder_by_id(folder_id)
        print("Folder already exists, reusing it")
    else:
        raise

print("Folder ID:", folder.id)


file = client.uploads.upload_file(
    attributes=UploadFileAttributes(
        name="test.txt",
        parent=UploadFileAttributesParentField(id="395095955339"),
    ),
    file=open(r"C:\temp\test.txt", "rb"),
)

print("Uploaded")
print(file.entries[0].id)
