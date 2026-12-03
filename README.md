# 🚀 PoseKaro

A pose-guide camera app for Android. Pick a Pinterest-style pose, see it float over your live camera as a see-through guide, line up with it, and let on-device AI tell you when you've nailed it.

**📥 Download the APK:** [Latest release](https://github.com/aniketlaptop27-dev/posekaro/releases/latest) → `PoseKaro.apk`

---

## 📌 Overview

Most people know the photo they want ("that Pinterest pose") but can't recreate it on the spot. They guess, take 40 shots and still get it wrong.

**PoseKaro** ("do the pose") solves that:

1. Pick a pose from a library of **120 Pinterest-style poses** (60 men, 60 women), or use **any photo from your gallery**.
2. The pose appears as a **see-through overlay on the live camera**. You can move it, resize it, mirror it and change its transparency.
3. **Google ML Kit pose detection** runs on the phone and compares your body to the reference: a **live match %**, coaching tips like *"Raise your left arm"*, and **auto-capture** when you match.

It was created as a personal project, free and offline, with no ads, no sign-up and no paywall. All pose images are bundled inside the app, and the APK is built automatically in the cloud by GitHub Actions.

## ✨ Features

* 👻 **Pose overlay:** see-through reference on the live camera. Drag to move, pinch to resize, transparency slider (10–90%), mirror button
* 🤖 **Smart match (on-device AI):** live match score, a coaching tip for the joint that's most off, and **auto-capture** when you hold the pose (adjustable strictness)
* 📚 **120 built-in poses** in 10 categories: Old Money, Streetwear, Candid Walk, Mirror Selfie, Sitting & Stairs, Cafe & City, Travel & Nature, Desi, Night & Flash, Moody Aesthetic
* 🖼️ **Use any gallery photo as the reference:** a one-tap 🖼+ button on the camera. Pinterest screenshots work great
* 🔍 **Search, Men/Women filter and bookmarks** in the pose library
* ⏱️ **Self-timer** (3s / 10s), **flash** (off / auto / on), **zoom** (slider + pinch), **tap to focus**, **front/back camera**
* 📐 **Grid** (rule of thirds) and **horizon level** guides that aren't saved into your photo
* 💾 Photos save straight to a **"PoseKaro" album** in your gallery, with a preview and share sheet
* 📴 **Works fully offline:** no account, no ads, no tracking, and the camera feed never leaves the phone
* 📱 **Responsive user interface:** a dark, one-handed camera UI
* 🔒 **Secure and efficient functionality:** pose detection runs on the device (ML Kit), with frame throttling and image streaming only while a pose is active

## 🖥️ Screenshots

<!--
  To show screenshots: create a `screenshots/` folder, add phone screenshots named
  overlay.png, library.png and match.png, then replace the line below with:

  | Camera + overlay | Pose library | Live match |
  |---|---|---|
  | <img src="screenshots/overlay.png" width="240"> | <img src="screenshots/library.png" width="240"> | <img src="screenshots/match.png" width="240"> |
-->

*Screenshots coming soon.*

## 🛠️ Tech Stack

* **App:** Flutter (Dart 3.6+), Material 3, Provider (state management)
* **Camera:** `camera` (CameraX on Android)
* **On-device AI:** Google ML Kit Pose Detection (`google_mlkit_pose_detection`), with joint-angle matching written in Dart
* **Sensors & storage:** `sensors_plus` (horizon level), `shared_preferences`, `path_provider`
* **Photos:** `image_picker` (gallery references), `gal` (save to gallery), `share_plus`
* **Pose images:** AI-generated with Google Gemini from the prompts in `tools/PROMPTS.md`, processed with Python + Pillow
* **Backend / Database:** none. Everything runs on the phone
* **Other tools:** Git, GitHub, GitHub Actions (cloud APK builds), GitHub Releases

## 📋 Prerequisites

**To just use the app:** an Android phone (Android 6.0 or newer). Nothing else.

**To build it yourself:**

* Git
* *Either* a GitHub account (the cloud build needs no local setup) *or* locally:
  * [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
  * Android Studio (for the Android SDK) and Java 17
  * Python 3 with Pillow (`pip install pillow`) to process pose images
* A code editor (VS Code, Cursor or Antigravity recommended)

No database or API keys are needed.

## ⚙️ Installation & Setup

### Option A: Install the ready-made APK (easiest)

1. On your phone, open the [latest release](https://github.com/aniketlaptop27-dev/posekaro/releases/latest) and download **PoseKaro.apk**.
2. Tap the downloaded file → **Install**. If Android asks, allow **Install unknown apps** for your browser or Files app.
3. If **Play Protect** warns you: tap **More details → Install anyway**. It does this for any app installed outside the Play Store.
4. Open PoseKaro and allow **Camera** access.

### Option B: Build it yourself

1. **Clone the repository**

```bash
git clone https://github.com/aniketlaptop27-dev/posekaro.git
```

2. **Navigate to the project**

```bash
cd posekaro
```

3. **Install dependencies and generate the Android project**

```bash
pip install pillow
python tools/build_library.py process          # turns tools/raw/*.png into app images + manifest
flutter create --org com.posekaro --project-name posekaro --platforms android .
python tools/patch_platform.py                 # camera permission, app name, minSdk 23, build settings
flutter pub get
dart run flutter_launcher_icons
```

4. **Configuration** (no `.env` needed)

PoseKaro has no server, so there are **no environment variables or secrets** to set. App settings live in `lib/config.dart` (app name, auto-capture strictness and hold time). The pose library is defined in `tools/poses_data.py`.

5. **Build / run the application**

```bash
flutter run                                     # run on a phone connected by USB
flutter build apk --release                     # APK at build/app/outputs/flutter-apk/app-release.apk
```

### Option C: Cloud build with GitHub Actions (no local setup)

Every push to this repository runs [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml). It processes the pose images, builds the APK, and publishes it as a new **Release** (`PoseKaro build N`) in about 10–15 minutes. Fork the repo, push a change, then download the APK from your fork's **Releases**.

## 📖 How to Use

1. Open PoseKaro and tap **Get started**, then allow camera access.
2. Pick a reference:
   * **Pose library** (the 🖼 button left of the shutter): browse by category, search (e.g. *"stairs"*, *"saree"*, *"flash"*), filter Men/Women, bookmark favourites.
   * **Your own photo** (the 🖼+ button at the top): choose any image from your gallery.
3. The pose floats over the camera. **Drag** it into place, **pinch** to resize, use the **slider** on the right for transparency, and **⇄** to mirror it.
4. Step into frame and copy the pose. The badge at the top shows your **match %** and a tip for what to fix.
5. Take the shot with the **shutter**, use the **timer** for solo shots, or let **auto-capture** fire when you match (on by default; strictness is in Settings).
6. Photos save to the **PoseKaro** album. Tap the thumbnail at the bottom left to preview or share.
7. **Settings** (⚙️): grid, level, smart match, auto-capture strictness and library filter.

## 📂 Project Structure

```
posekaro/
├── .github/
│   └── workflows/
│       └── build-apk.yml           # cloud build → GitHub Release with PoseKaro.apk
├── assets/
│   ├── brand/                      # app icon (generated by tools/make_icon.py)
│   └── pose_library/
│       ├── manifest.json           # pose list the app reads (generated)
│       └── images/                 # processed pose images (generated in CI)
├── lib/
│   ├── main.dart                   # app start + on-screen error view
│   ├── config.dart                 # app name and smart-match settings
│   ├── theme.dart                  # colours and buttons
│   ├── models/pose.dart            # pose + category model
│   ├── screens/
│   │   ├── camera_screen.dart      # camera, overlay, timer, flash, zoom, smart match, capture
│   │   ├── library_screen.dart     # pose library, search, filters, bookmarks, My photos
│   │   ├── onboarding_screen.dart
│   │   ├── photo_preview_screen.dart
│   │   └── settings_sheet.dart
│   ├── services/
│   │   ├── pose_matcher.dart       # joint-angle scoring, tips, reference pose analysis
│   │   ├── pose_repository.dart    # loads the bundled pose library
│   │   └── settings_service.dart   # preferences, bookmarks, gallery references
│   ├── utils/camera_input_image.dart  # camera frames → ML Kit input (NV21/YUV handling)
│   └── widgets/camera_widgets.dart    # overlay, sliders, grid, level, match badge, zoom
├── test/
│   └── pose_matcher_test.dart      # unit tests for the matching logic
├── tools/
│   ├── poses_data.py               # the 120 poses (titles, poses, outfits, settings, camera)
│   ├── PROMPTS.md                  # ready-to-paste Gemini prompts with file names
│   ├── build_library.py            # prompts → PROMPTS.md; raw images → app images + manifest
│   ├── patch_platform.py           # Android manifest/Gradle setup after `flutter create`
│   ├── make_icon.py                # generates the app icon
│   ├── raw/                        # original AI-generated pose images
│   └── signing/debug.keystore      # throwaway signing key so updates install over each other
├── analysis_options.yaml
├── pubspec.yaml
├── LICENSE
└── README.md
```

## 🔌 API Documentation

PoseKaro has **no server API**. Two internal pieces are worth documenting.

**Pose library manifest** (`assets/pose_library/manifest.json`)

```json
{
  "categories": [{ "id": "street", "name": "Streetwear" }],
  "poses": [{
    "id": "m_street_01",
    "title": "Low squat, forearms on knees",
    "category": "street",
    "gender": "male",
    "tags": ["chunky", "hoodie", "squat"],
    "image": "images/m_street_01.webp",
    "thumb": "images/m_street_01_t.webp"
  }]
}
```

**Pose matching** (`lib/services/pose_matcher.dart`)

* ML Kit returns 33 body landmarks. PoseKaro turns them into **8 joint angles** (both elbows, shoulders, hips and knees).
* Angles don't change with distance or position in the frame, so you don't need to stand exactly where the model stood.
* Score per joint = `max(0, 1 − |angle difference| / 70°)`, averaged across the joints visible in both images (at least 4).
* The pose is also compared **mirrored**, and the better score is used, so copying it either way round works.
* The joint with the biggest difference (over 18°) becomes the tip, e.g. *"Bend your right knee more"*.
* Auto-capture fires when the score stays above the threshold (default 85%) for 0.7 s.

**Adding or changing poses**

```bash
# 1. edit tools/poses_data.py
python tools/build_library.py prompts    # regenerates tools/PROMPTS.md with file names
# 2. generate images (e.g. in Gemini) and save them as tools/raw/<id>.png
# 3. commit & push → the cloud build bundles them into a new APK
```

## 🐛 Troubleshooting

| Problem | Cause | Solution |
|---|---|---|
| "App not installed" | An older PoseKaro signed with a different key is already on the phone | Uninstall the old PoseKaro, then install again |
| Play Protect blocks the install | It's installed outside the Play Store | Tap **More details → Install anyway** |
| App opens, then closes immediately | Very old phone or GPU driver issue | Use the latest release (it includes the startup fixes); if it still happens, open an issue with your phone model |
| Black camera screen | Camera permission was denied | Phone Settings → Apps → PoseKaro → Permissions → allow **Camera** |
| Match badge says "Step into frame" | Your full body isn't visible, or the light is too dark | Step back so head to feet are in frame, and add light |
| No match score for a gallery photo | ML Kit couldn't find a full body in the reference | Use a photo where one person is clearly visible head to toe |
| Photos not in the gallery | Photo permission was denied | Allow **Photos/Media** for PoseKaro in phone Settings |
| A pose is missing from the library | Its image name didn't match a pose ID | Name files exactly like `m_old_money_01.png`, then push again |
| Cloud build fails (red ✗) | Build error | Open **Actions** → the failed run → **Build APK** step, and read the last lines |
| `flutter` not recognized (local build) | Flutter isn't installed or isn't on PATH | Install Flutter, restart the terminal, run `flutter doctor` |

## 🗺️ Roadmap

* Outline mode: show only the reference's body outline instead of the full photo
* Multi-person matching for couple and group poses
* Video poses and pose sequences ("photo dump" packs)
* Download extra pose packs inside the app
* iOS build
* Performance optimization: lighter models and lower battery use during smart match

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-idea`
3. Commit your changes: `git commit -m "Add my idea"`
4. Push the branch: `git push origin feature/my-idea`
5. Open a **Pull Request**. The cloud build will produce a test APK for it.

New pose ideas are welcome too: add them to `tools/poses_data.py` with a clear pose description.

## 📄 License

The code is licensed under the **MIT License**. See the [LICENSE](LICENSE) file.
The pose reference images were generated with AI (Google Gemini) for this project.

## 👨‍💻 Author

**Aniket Durve**

* GitHub: [@aniketlaptop27-dev](https://github.com/aniketlaptop27-dev)

---

⭐ If you find this project useful, consider giving it a star!
