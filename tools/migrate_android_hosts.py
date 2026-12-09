"""One-time import from two inspected, known-good validation artifacts."""
import hashlib
import os
import shutil
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

if len(sys.argv) != 3:
    raise SystemExit("usage: migrate_android_hosts.py STUDENT_ARTIFACT TEACHER_ARTIFACT")
student, teacher = map(Path, sys.argv[1:])
expected = {
    "student": "188ac12bea8b3d3ecf37eeee1a68953ef7211122662fab28976d34298101fcd7",
    "teacher": "e67020f5e80166b6d5fc7562cedc4333bbd638d95f1bb1ddee62c5d0ae8890be",
}
for name, source in (("student", student), ("teacher", teacher)):
    files = []
    for path in source.rglob("*"):
        if not path.is_file():
            continue
        rel = path.relative_to(source).as_posix()
        if rel.startswith("android/") or rel in ("pubspec.lock", ".metadata", "assets/app_logo.png", "pubspec.yaml"):
            if rel.endswith(("GeneratedPluginRegistrant.java", ".iml")):
                continue
            files.append((rel, path))
    digest = hashlib.sha256()
    for rel, path in sorted(files):
        digest.update(rel.encode() + b"\0" + hashlib.sha256(path.read_bytes()).digest())
    if digest.hexdigest() != expected[name]:
        raise SystemExit(f"{name} artifact differs from the inspected source")
    assert (source / "android/gradle/wrapper/gradle-wrapper.jar").is_file()

assert (student / "pubspec.lock").read_bytes() == (teacher / "pubspec.lock").read_bytes()
assert (student / "pubspec.lock").read_bytes() and hashlib.sha256((student / "pubspec.lock").read_bytes()).hexdigest() == "39dc6481d8d7b628be8cfeb153fc9148ad633de9b0f48ad631a0eb0cedabb8d3"
assert Path("pubspec.yaml").read_bytes() == (teacher / "pubspec.yaml").read_bytes(), "Dependencies changed since validated build"
assert not Path("android").exists() and not Path("android_teacher").exists() and not Path("pubspec.lock").exists()
for source, dest, app_id in ((student, Path("android"), "com.homescibloom.homesci_bloom_net"), (teacher, Path("android_teacher"), "com.simmeeteacher.homesci_bloom_net")):
    shutil.copytree(source / "android", dest, ignore=shutil.ignore_patterns("GeneratedPluginRegistrant.java", "*.iml", "*.jks", "*.keystore", "local.properties", "key.properties", ".gradle", "build"))
    gradle = (dest / "app/build.gradle.kts").read_text()
    assert f'applicationId = "{app_id}"' in gradle
    gitignore = dest / ".gitignore"
    gitignore.write_text("\n".join(line for line in gitignore.read_text().splitlines() if line not in ("gradle-wrapper.jar", "/gradlew", "/gradlew.bat")) + "\n*.iml\n")
    (dest / "gradlew").chmod(0o755)
# Carry the later notification receiver fix into the permanent student manifest.
ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ns)
attr = "{" + ns + "}"
manifest = Path("android/app/src/main/AndroidManifest.xml")
tree = ET.parse(manifest)
root = tree.getroot()
app = root.find("application")
for permission in ("android.permission.POST_NOTIFICATIONS", "android.permission.RECEIVE_BOOT_COMPLETED"):
    if not any(e.get(attr+"name") == permission for e in root.findall("uses-permission")):
        root.insert(0, ET.Element("uses-permission", {attr+"name": permission}))
for name in ("ScheduledNotificationReceiver", "ScheduledNotificationBootReceiver"):
    qualified = "com.dexterous.flutterlocalnotifications." + name
    if not any(e.get(attr+"name") == qualified for e in app.findall("receiver")):
        receiver = ET.SubElement(app, "receiver", {attr+"name": qualified, attr+"exported": "false"})
        if name.endswith("BootReceiver"):
            intent = ET.SubElement(receiver, "intent-filter")
            for action in ("android.intent.action.BOOT_COMPLETED", "android.intent.action.MY_PACKAGE_REPLACED", "android.intent.action.QUICKBOOT_POWERON", "com.htc.intent.action.QUICKBOOT_POWERON"):
                ET.SubElement(intent, "action", {attr+"name": action})
ET.indent(tree, space="    ")
tree.write(manifest, encoding="unicode")
for file in (".metadata", "pubspec.lock", "pubspec.yaml"):
    shutil.copyfile(student / file, file)
Path("assets").mkdir(exist_ok=True)
shutil.copyfile(student / "assets/app_logo.png", "assets/app_logo.png")
print("Both inspected hosts and the identical resolved lockfile imported.")
