"""
Downloads 4 authentic Adhan MP3 recordings from abodehq/Athan-MP3 (to pair with
the existing adhan_madina.mp3 for 5 total selectable Adhan voices) and encodes
each cleanly via ffmpeg (mono 48kbps, 28s with smooth fade-out, ~165 KB each)
so APK size stays compact while notification playback is crisp and loud.
"""

import os
import subprocess
import tempfile
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res", "raw")
BASE_URL = "https://raw.githubusercontent.com/abodehq/Athan-MP3/master/Sounds/"

VOICES = {
    "adhan_makkah.mp3": "Athan Makkah.mp3",
    "adhan_alafasy.mp3": "Athan Mishary Alafasi.mp3",
    "adhan_abdulbasit.mp3": "Athan Abed Albase6.mp3",
    "adhan_qatami.mp3": "Athan Nasser Alqatami.mp3",
}


def main() -> None:
    os.makedirs(RAW_DIR, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for dest_name, remote_name in VOICES.items():
            url = BASE_URL + urllib.parse.quote(remote_name)
            tmp_in = os.path.join(tmp, dest_name)
            dest_out = os.path.join(RAW_DIR, dest_name)

            print(f"Downloading {remote_name} -> {dest_name} ...")
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                with open(tmp_in, "wb") as f:
                    f.write(resp.read())

            subprocess.run(
                [
                    "ffmpeg",
                    "-y",
                    "-i",
                    tmp_in,
                    "-vn",
                    "-t",
                    "28",
                    "-ac",
                    "1",
                    "-ar",
                    "24000",
                    "-b:a",
                    "48k",
                    "-af",
                    "afade=t=out:st=26:d=2",
                    dest_out,
                ],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            size_kb = os.path.getsize(dest_out) / 1024
            print(f"  Saved {dest_name} ({size_kb:.1f} KB)")


if __name__ == "__main__":
    main()
