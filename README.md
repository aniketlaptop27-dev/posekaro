# PoseKaro (personal build)

Copy any pose with a see-through camera overlay. Everything is unlocked: no paywall, no ads,
no login, no internet needed. All poses are packed inside the app.

**Features:** pose overlay (drag, pinch to resize, transparency slider, mirror) · live AI match score
with tips ("Raise your left arm") · auto-capture when you match · self-timer 3s/10s · flash, zoom,
tap to focus, front/back camera · grid + level · 120 Pinterest-style poses (60 men, 60 women,
10 categories) · search, Men/Women filter, bookmarks · copy poses from your own gallery photos
(Pinterest screenshots work great) · photos save to a "PoseKaro" album.

---

## Step 1: Make the pose images with Gemini

1. Open `tools/PROMPTS.md` (or the PoseKaro Prompts page Claude shared, which has copy buttons).
2. Go to https://gemini.google.com, paste one prompt, and download the image.
3. Rename it to the exact file name shown above the prompt (e.g. `m_old_money_01.png`) and put it in
   **`tools/raw/`**.
4. Regenerate if hands look wrong, feet are cut off, or the image has text.

You don't need all 120: the app includes whatever images you've added.

## Step 2: Build the APK for free on GitHub (nothing to install except GitHub Desktop)

1. Create a free account at https://github.com, then install **GitHub Desktop**
   (https://desktop.github.com) and sign in.
2. GitHub Desktop → **File → Add local repository** → choose this `posekaro` folder → it offers to
   "create a repository" → click it → **Publish repository** (keep "private" ticked).
3. GitHub builds the APK automatically (about 10–15 min). Watch it on github.com → your repo → **Actions**.
4. When it's green ✅: repo page → **Releases** (right side) → **PoseKaro build N** → download **PoseKaro.apk**.
5. Send `PoseKaro.apk` to yourself on WhatsApp as a **Document**. On your phone, tap it → allow
   "Install unknown apps" for WhatsApp/Files when Android asks → Install.

**Added more images later?** Put them in `tools/raw/`, then in GitHub Desktop write a summary
("more poses") → **Commit** → **Push origin**. A new APK appears in Releases. It installs over the
old one, so your bookmarks are kept.

> The APK is built for 64-bit phones (any Android phone from roughly 2017 onwards).

## Option: build on your own PC instead

Install Flutter + Android Studio (https://docs.flutter.dev/get-started/install/windows/mobile), then
from this folder:
```
pip install pillow
python tools\build_library.py process
flutter create --org com.posekaro --project-name posekaro --platforms android .
python tools\patch_platform.py
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release --target-platform android-arm64
```
The APK will be at `build\app\outputs\flutter-apk\app-release.apk`.

## Notes
- `tools/signing/debug.keystore` signs every build with the same key, so updates install over each
  other. It's a throwaway key for personal sideloading. Don't use it for a Play Store app.
- Android may show a "Play Protect" warning for apps installed outside the Play Store. Tap
  **More details → Install anyway**.
- To change or add poses, edit `tools/poses_data.py`, then run `python tools/build_library.py prompts`.
