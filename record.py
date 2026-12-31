"""Record only the foreground playthrough on the isolated Actions runner."""
import os
import signal
import subprocess
import sys

device = sys.argv[1]
command = ["xcodebuild", "test-without-building", "-project", "DailyDuel.xcodeproj",
           "-scheme", "DailyDuel", "-destination", "platform=iOS Simulator,id=" + device,
           "-derivedDataPath", ".build/Xcode", "-parallel-testing-enabled", "NO",
           "-resultBundlePath", ".build/Practice.xcresult", "CODE_SIGNING_ALLOWED=NO"]
recorder = None
with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                      env=dict(os.environ, NSUnbufferedIO="YES")) as test:
    try:
        for line in test.stdout:
            print(line, end="", flush=True)
            if "DuelRecordingStart" in line and recorder is None:
                recorder = subprocess.Popen(["xcrun", "simctl", "io", device, "recordVideo",
                                             "--codec=h264", "screenshots/DailyDuel.mp4"])
            elif "DuelRecordingFinish" in line and recorder is not None:
                recorder.send_signal(signal.SIGINT)
                recorder.wait(timeout=30)
                recorder = None
    finally:
        if recorder is not None:
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=30)
    sys.exit(test.wait())
