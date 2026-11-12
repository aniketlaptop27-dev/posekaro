#!/usr/bin/env python3
"""
Run ONCE after `flutter create` has generated the android/ folder.
Adds camera permission, sets the app name to PoseKaro, minSdk 23, portrait only.
Safe to run more than once.   python tools/patch_platform.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
    if not manifest.exists():
        sys.exit("android/ not found - run: flutter create --org com.posekaro --project-name posekaro --platforms android .")
    xml = manifest.read_text()
    for p in ['<uses-permission android:name="android.permission.CAMERA"/>',
              '<uses-feature android:name="android.hardware.camera" android:required="false"/>']:
        if p not in xml:
            xml = xml.replace("<application", f"{p}\n    <application", 1)
    xml = re.sub(r'android:label="[^"]*"', 'android:label="PoseKaro"', xml, count=1)
    impeller = ('<meta-data android:name="io.flutter.embedding.android.EnableImpeller" '
                'android:value="false" />')
    if "EnableImpeller" not in xml:
        xml = xml.replace("</application>", f"    {impeller}\n    </application>", 1)
    if "android:screenOrientation" not in xml:
        xml = xml.replace('android:name=".MainActivity"',
                          'android:name=".MainActivity"\n            android:screenOrientation="portrait"', 1)
    manifest.write_text(xml)
    print("patched AndroidManifest.xml")

    # Keep R8 (release shrinker) quiet about optional ML Kit classes.
    (ROOT / "android/app/proguard-rules.pro").write_text(
        "-dontwarn com.google.mlkit.**\n-keep class com.google.mlkit.** { *; }\n"
        "-dontwarn com.google.android.gms.**\n")
    print("wrote proguard-rules.pro")

    for name in ("build.gradle.kts", "build.gradle"):
        g = ROOT / "android/app" / name
        if g.exists():
            t = g.read_text()
            t = re.sub(r"minSdk\s*=\s*[\w.]+", "minSdk = 23", t)
            t = re.sub(r"minSdkVersion\s+[\w.]+", "minSdkVersion 23", t)
            t = re.sub(r"minSdk\s+flutter\.minSdkVersion", "minSdk 23", t)
            # Skip Android lint on release builds (it can crash on third-party plugins;
            # not needed for a personal sideloaded app).
            if "isMinifyEnabled" not in t and "minifyEnabled" not in t:
                if name.endswith(".kts"):
                    t = t.replace('signingConfig = signingConfigs.getByName("debug")',
                                  'signingConfig = signingConfigs.getByName("debug")\n'
                                  '            isMinifyEnabled = false\n            isShrinkResources = false', 1)
                else:
                    t = t.replace("signingConfig signingConfigs.debug",
                                  "signingConfig signingConfigs.debug\n"
                                  "            minifyEnabled false\n            shrinkResources false", 1)
            if "checkReleaseBuilds" not in t:
                block = ("\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n"
                         if name.endswith(".kts") else
                         "\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n")
                t = re.sub(r"^android\s*\{", lambda m: m.group(0) + block, t, count=1, flags=re.M)
            g.write_text(t)
            print(f"patched {name} (minSdk 23)")


if __name__ == "__main__":
    main()
