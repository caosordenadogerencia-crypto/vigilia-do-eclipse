r"""
Gera todas as vozes da Cha Hae-In e o rugido monstruoso do Igris via API ElevenLabs
e converte automaticamente para .ogg em H:\Vigilia\Vigilia\audio\voice\<banco>\.
"""
import os
import subprocess
import urllib.request
import urllib.error
import json
from pathlib import Path

API_KEY = os.environ.get("ELEVENLABS_API_KEY", "").strip()
if not API_KEY:
    raise SystemExit("Defina ELEVENLABS_API_KEY antes de rodar este script.")

FFMPEG = r"E:\tools\ffmpeg\bin\ffmpeg.exe"
OUT_ROOT = Path(r"H:\Vigilia\Vigilia\audio\voice")

def pick_voices():
    try:
        req = urllib.request.Request("https://api.elevenlabs.io/v1/voices", headers={"xi-api-key": API_KEY})
        data = json.loads(urllib.request.urlopen(req, timeout=20).read())
        voices = data.get("voices", [])
        female = next((v["voice_id"] for v in voices if v.get("labels", {}).get("gender") == "female"), None)
        male = next((v["voice_id"] for v in voices if v.get("labels", {}).get("gender") == "male"), None)
        if female and male:
            print("Selected voices -> Cha:", female, "Igris:", male)
            return female, male
    except Exception as ex:
        print("Voices list fallback (using default voice IDs):", ex)
    return "EXAVITQu4vr4xnSDxMaL", "VR6AewLTigWG4xSOukaG"

def synth_tts(voice_id: str, text: str, mp3_path: Path):
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}"
    payload = json.dumps({
        "text": text,
        "model_id": "eleven_multilingual_v2",
        "voice_settings": {"stability": 0.25, "similarity_boost": 0.82, "style": 0.90, "use_speaker_boost": True}
    }).encode("utf-8")
    req = urllib.request.Request(url, data=payload, headers={
        "xi-api-key": API_KEY,
        "Content-Type": "application/json",
        "Accept": "audio/mpeg",
    })
    with urllib.request.urlopen(req, timeout=35) as resp:
        mp3_path.write_bytes(resp.read())

def synth_sfx(prompt: str, mp3_path: Path, duration: float = 2.6):
    url = "https://api.elevenlabs.io/v1/sound-generation"
    payload = json.dumps({
        "text": prompt,
        "duration_seconds": duration,
        "prompt_influence": 0.45
    }).encode("utf-8")
    req = urllib.request.Request(url, data=payload, headers={
        "xi-api-key": API_KEY,
        "Content-Type": "application/json",
        "Accept": "audio/mpeg",
    })
    with urllib.request.urlopen(req, timeout=40) as resp:
        mp3_path.write_bytes(resp.read())

cha_vid, igris_vid = pick_voices()

CHA_CLIPS = {
    "cha_hurt": ["Agh!", "Ngh! Ah!", "Tch... agh!"],
    "cha_light": ["Hah!", "Hup!", "Yah!"],
    "cha_heavy": ["Hyaaaah!", "Raaah! Toma isso!"],
    "cha_solar": ["Corte Solar! Hyaaah!"],
    "cha_rain": ["Chuva de Espadas! Caiam!"],
}

for bank, texts in CHA_CLIPS.items():
    bdir = OUT_ROOT / bank
    bdir.mkdir(parents=True, exist_ok=True)
    for idx, txt in enumerate(texts, 1):
        mp3 = bdir / f"take_{idx:02d}.mp3"
        ogg = bdir / f"take_{idx:02d}.ogg"
        synth_tts(cha_vid, txt, mp3)
        subprocess.run([FFMPEG, "-y", "-i", str(mp3), "-ac", "1", "-ar", "44100", "-af", "silenceremove=start_periods=1:start_threshold=-40dB,loudnorm=I=-13:TP=-1.5", "-c:a", "libvorbis", "-q:a", "5", str(ogg)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        mp3.unlink(missing_ok=True)
        print("OK", bank, ogg.name, ogg.stat().st_size)

# Rugido monstruoso do Igris via ElevenLabs Sound Generation (com fallback TTS monstruoso)
rdir = OUT_ROOT / "igris_roar"
rdir.mkdir(parents=True, exist_ok=True)
rmp3 = rdir / "take_01.mp3"
rogg = rdir / "take_01.ogg"
try:
    synth_sfx("Terrifying monstrous armored dark knight demonic battle roar echoing in a vast ancient stone temple, deep guttural metallic resonance, anime boss awakening", rmp3, 2.8)
    af = "loudnorm=I=-12:TP=-1.2"
    print("Igris roar via ElevenLabs Sound Generation!")
except Exception as ex:
    print("SFX fallback to TTS:", ex)
    synth_tts(igris_vid, "RROOOOOAAAAARRRRRR!!", rmp3)
    af = "asetrate=44100*0.68,aresample=44100,lowpass=f=3000,aecho=0.8:0.88:95:0.48,loudnorm=I=-12:TP=-1.2"
subprocess.run([FFMPEG, "-y", "-i", str(rmp3), "-ac", "1", "-ar", "44100", "-af", af, "-c:a", "libvorbis", "-q:a", "5", str(rogg)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
rmp3.unlink(missing_ok=True)
print("OK igris_roar", rogg.name, rogg.stat().st_size)
