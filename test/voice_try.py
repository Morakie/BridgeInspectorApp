"""Voice notes in the installed app, in real Microsoft Edge: the one-time download, a recording from a (pretend) microphone
and an iPhone-style M4A file."""
import os, subprocess, sys, time, wave
import imageio_ffmpeg
from playwright.sync_api import sync_playwright

bad = 0
def check(name, ok, more=""):
    global bad; bad += not ok; print("PASS" if ok else "FAIL", "", name, "", more, flush=True)

subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-y", "-i", "phone.wav", "-c:a", "aac", "-b:a", "64k", "phone.m4a"], check=True)
secs = wave.open("mic.wav").getnframes() / 48000
with sync_playwright() as p:
    b = p.chromium.launch(channel="msedge", args=["--use-fake-ui-for-media-stream", "--use-fake-device-for-media-stream", "--use-file-for-fake-audio-capture=" + os.path.abspath("mic.wav") + "%noloop"])
    g = b.new_page(viewport={"width": 1180, "height": 820}); errs = []; g.on("pageerror", lambda e: errs.append(str(e)))
    g.goto("http://127.0.0.1:8766/"); g.click("#vnBtn"); g.click("text=Start a note"); g.fill("#vn_title", "4120 Sample Creek Ave")
    t = time.time(); g.click("text=Download it"); g.wait_for_function("VN.speech.ready||VN.speech.state=='error'", timeout=400000)
    check("Speech program downloads and is checked", g.evaluate("VN.speech.ready"), f"{time.time() - t:.0f}s {g.evaluate('VN.speech.error')}")
    g.click("text=● Record"); g.wait_for_timeout(int(secs * 1000) + 2500); g.click("text=■ Stop"); t = time.time()
    done = "document.querySelector('#vn_text') && VN.note.audio.length==%d && !vnBusy() && !VN.rec && VN.note.audio.every(a=>a.state=='done'||a.state=='error')"
    g.wait_for_function(done % 1, timeout=400000); a = g.input_value("#vn_text"); check("Microphone recording is typed out", all(w in a.lower() for w in ("cracked tiles", "seismic straps", "p-trap", "bradford white")), f"{secs:.0f}s of talking took {time.time() - t:.0f}s: {a!r}")
    t = time.time(); g.set_input_files("#vn_file", "phone.m4a"); g.wait_for_function(done % 2, timeout=400000); c = g.input_value("#vn_text")
    check("Phone recording (M4A) is typed out below it", c.startswith(a) and all(w in c.lower() for w in ("jammed", "burner", "gfci", "goodman")), f"{time.time() - t:.0f}s: {c[len(a):]!r} {g.evaluate('VN.note.audio[1].error')}")
    # a whole walkthrough: nothing may go missing
    t = time.time(); g.click("#vn .side > button"); g.wait_for_function("VN.note.audio.length==0"); g.set_input_files("#vn_file", "long.wav"); g.wait_for_function(done % 1, timeout=600000)
    open("long-out.txt", "w", encoding="utf-8").write(g.input_value("#vn_text")); r = subprocess.run([sys.executable, "test/score.py", "long-out.txt"], capture_output=True, text=True).stdout
    check("A whole walkthrough loses nothing", "LOST: nothing; ADDED: nothing" in r and "Not clear" not in g.input_value("#vn_text"), f"{wave.open('long.wav').getnframes() / 48000:.0f}s of talking took {time.time() - t:.0f}s; " + r)
    check("No errors on the page", not errs, str(errs)); g.screenshot(path=os.path.join(os.environ["RUNNER_TEMP"], "out", "voice.png")); b.close()
sys.exit(bad)
