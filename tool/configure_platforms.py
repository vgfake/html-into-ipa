"""Adds photo permissions to the folders made by `flutter create`.

Run from the project folder. Safe to run more than once.
"""
import pathlib
import plistlib

WHY = "Gallery needs your photos to show, share and delete them."

PERMISSIONS = [
    '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>',
    '<uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED"/>',
    '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>',
    '<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>',
]


def android():
    path = pathlib.Path("android/app/src/main/AndroidManifest.xml")
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    missing = [p for p in PERMISSIONS if p not in text]
    if missing:
        block = "".join(f"    {p}\n" for p in missing)
        text = text.replace("<application", block.lstrip() + "    <application", 1)
    text = text.replace('android:label="gallery"', 'android:label="Gallery"')
    path.write_text(text, encoding="utf-8")
    print("Android ready")


def edit_plist(name, values):
    path = pathlib.Path(name)
    if not path.exists():
        return
    data = plistlib.loads(path.read_bytes())
    data.update(values)
    path.write_bytes(plistlib.dumps(data))
    print("Updated", name)


android()
usage = {"NSPhotoLibraryUsageDescription": WHY}
edit_plist("ios/Runner/Info.plist", usage)
edit_plist("macos/Runner/Info.plist", usage)
for entitlements in ("DebugProfile", "Release"):
    edit_plist(
        f"macos/Runner/{entitlements}.entitlements",
        {"com.apple.security.personal-information.photos-library": True},
    )
