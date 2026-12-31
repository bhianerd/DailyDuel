"""Record only the foreground playthrough on the isolated Actions runner."""
import os
import signal
import socket
import re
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
            start = re.search(r"DuelRecordingStart (\d+)", line)
            if start and recorder is None:
                recorder = subprocess.Popen(["xcrun", "simctl", "io", device, "recordVideo",
                                             "--codec=h264", "screenshots/DailyDuel.mp4"],
                                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
                for event in recorder.stdout:
                    print(event, end="", flush=True)
                    if "Recording started" in event:
                        port = int(start[1])
                        if 49152 <= port <= 65535:
                            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
                                sock.sendto(bytes([1]), ("127.0.0.1", port))
                        break
            elif "DuelRecordingFinish" in line and recorder is not None:
                recorder.send_signal(signal.SIGINT)
                recorder.wait(timeout=30)
                recorder = None
    finally:
        if recorder is not None:
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=30)
    sys.exit(test.wait())
