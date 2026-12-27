# Gallery

A photo gallery for Android, iOS, Windows, macOS and Linux, written in Flutter.

**Status: not compiled yet.** Expect to fix some errors on the first build.

## Get the apps without installing anything (GitHub)

1. Make a free account on github.com and create a new repository.
2. Upload everything in this folder, including the hidden `.github` folder.
   GitHub Desktop is the easiest way to keep it.
3. Open the **Actions** tab. The "iOS IPA" workflow runs on each upload.
4. When it finishes, open the run and download from **Artifacts**.

If a job is red, open it, copy the error text and send it to me.

The APK can be installed on an Android phone.

## iPhone

The "iOS IPA" workflow makes `gallery-unsigned.ipa` (artifact `gallery-ios-ipa`).
An iPhone will not install it until it is signed. With a free Apple ID, a tool
such as Sideloadly or AltStore can sign and install it from a Windows PC or Mac.
Free signing expires after 7 days, then you install again. Private repositories have a
limited number of free build minutes, and macOS builds use them fastest.

## Run on your own computer

Install Flutter, then in this folder:

    flutter create --project-name gallery .
    python tool/configure_platforms.py
    flutter pub get
    flutter run

## What works where

| | Android / iOS | macOS | Windows | Linux |
|---|---|---|---|---|
| Photos come from | phone library | Photos library | a folder | a folder |
| Share | yes | yes | yes | no |
| Delete | yes | yes | permanent | permanent |

On Windows and Linux, photos are dated by file modified time, and HEIC is not shown.

## Not built yet

Videos, search, editing (crop, filters), cloud backup, hidden or locked album,
trash bin, web version.
