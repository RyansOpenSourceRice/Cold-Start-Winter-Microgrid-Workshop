#!/usr/bin/env python3
"""Generate and process Cold Start's original music and SFX.

Runware (MiniMax Music 2.6) creates the three instrumental tracks; Replicate
(Stability AI Stable Audio 2.5) creates the seven interface sound effects.
Keys are read only from RUNWARE_API_KEY and REPLICATE_API_TOKEN (or
REPLICATE_API_KEY), passed to curl through stdin, and never written to files.

Usage:
  RUNWARE_API_KEY=... REPLICATE_API_TOKEN=... python3 tools/audio/generate_audio.py
  python3 tools/audio/generate_audio.py --music
  python3 tools/audio/generate_audio.py --sfx --only ui_ok --force
  python3 tools/audio/generate_audio.py --verify
"""
from __future__ import annotations

import argparse
import array
import datetime as dt
import hashlib
import json
import math
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import wave

ROOT = pathlib.Path(__file__).resolve().parents[2]
PROMPTS_PATH = ROOT / "tools" / "audio" / "prompts.json"
MANIFEST_PATH = ROOT / "tools" / "audio" / "audio_manifest.json"
MUSIC_DIR = ROOT / "game" / "assets" / "audio" / "music"
SFX_DIR = ROOT / "game" / "assets" / "audio" / "sfx"
DEFAULT_STAGE = pathlib.Path("/tmp/kilo/audio-staging")
MAX_MUSIC_BYTES = 1024 * 1024
TARGET_SFX_BYTES = 150 * 1024
MAX_SFX_BYTES = 1024 * 1024
RUNWARE_URL = "https://api.runware.ai/v1"
REPLICATE_BASE = "https://api.replicate.com/v1"
REPLICATE_MODEL = "stability-ai/stable-audio-2.5"
REPLICATE_VERSION = "a61ac8edbb27cd2eda1b2eff2bbc03dcff1131f5560836ff77a052df05b77491"


class AudioError(RuntimeError):
    pass


def log(message: str) -> None:
    print(message, flush=True)


def sha256_file(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def run_ffmpeg(args: list[str], description: str) -> None:
    proc = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args], capture_output=True, text=True)
    if proc.returncode != 0:
        raise AudioError(f"ffmpeg failed ({description}): {proc.stderr.strip()[:500]}")


def probe_duration(path: pathlib.Path) -> float:
    proc = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", str(path)],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        return 0.0
    try:
        return float(proc.stdout.strip())
    except ValueError:
        return 0.0


def curl_json(method: str, url: str, headers: dict[str, str], payload: object | None = None, timeout: int = 300) -> object:
    """Call a JSON endpoint with curl; secrets stay in stdin config, not argv."""
    lines = ["silent", "show-error", f"request = \"{method}\"", f"url = \"{url}\"", f"max-time = {timeout}"]
    for name, value in headers.items():
        lines.append(f"header = \"{name}: {value}\"")
    payload_path = None
    if payload is not None:
        handle = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8")
        try:
            json.dump(payload, handle)
            payload_path = handle.name
        finally:
            handle.close()
        lines.append("header = \"Content-Type: application/json\"")
        lines.append(f"data-binary = \"@{payload_path}\"")
    config = "\n".join(lines) + "\n"
    try:
        proc = subprocess.run(["curl", "-K", "-"], input=config.encode("utf-8"), capture_output=True)
    finally:
        if payload_path:
            try:
                os.unlink(payload_path)
            except OSError:
                pass
    if proc.returncode != 0:
        detail = proc.stderr.decode("utf-8", "replace").strip()[:400]
        raise AudioError(f"HTTP {method} {url.split('?')[0]} failed: {detail}")
    try:
        return json.loads(proc.stdout.decode("utf-8"))
    except json.JSONDecodeError as exc:
        raise AudioError(f"HTTP {method} {url.split('?')[0]} returned non-JSON: {exc}") from exc


def download(url: str, destination: pathlib.Path, timeout: int = 300) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    proc = subprocess.run(
        ["curl", "-sS", "-L", "--fail", "--max-time", str(timeout), "-o", str(destination), url],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise AudioError(f"download failed for {destination.name}: {proc.stderr.strip()[:300]}")


def read_prompts() -> dict:
    with PROMPTS_PATH.open("r", encoding="utf-8") as handle:
        data = json.load(handle)
    if not isinstance(data.get("music"), list) or not isinstance(data.get("sfx"), list):
        raise AudioError("prompts.json must contain music and sfx arrays")
    return data


def selection(items: list[dict], only: list[str], force: bool, output_dir: pathlib.Path, ext: str) -> list[dict]:
    wanted = set(only)
    chosen = []
    for item in items:
        if wanted and item["id"] not in wanted:
            continue
        final = output_dir / f"{item['id']}.{ext}"
        if final.exists() and not force:
            log(f"skip {item['id']} (already exists; use --force to regenerate)")
            continue
        chosen.append(item)
    if wanted:
        missing = wanted - {item["id"] for item in items}
        if missing:
            raise AudioError(f"unknown id(s): {', '.join(sorted(missing))}")
    return chosen


def generate_runware(track: dict, stage: pathlib.Path) -> dict:
    key = os.environ.get("RUNWARE_API_KEY", "").strip()
    if not key:
        raise AudioError("RUNWARE_API_KEY is not set")
    task_uuid = str(__import__("uuid").uuid4())
    task = {
        "taskType": "audioInference",
        "taskUUID": task_uuid,
        "model": track["model"],
        "positivePrompt": track["prompt"],
        "settings": {"instrumental": True},
        "outputFormat": "FLAC",
        "outputType": "URL",
        "seed": int(track["seed"]),
    }
    response = curl_json("POST", RUNWARE_URL, {"Authorization": f"Bearer {key}"}, [task], timeout=420)
    if isinstance(response, dict) and response.get("errors"):
        raise AudioError(f"Runware error for {track['id']}: {str(response['errors'])[:300]}")
    rows = response.get("data", []) if isinstance(response, dict) else []
    row = next((r for r in rows if isinstance(r, dict) and r.get("taskUUID") == task_uuid), rows[0] if rows else None)
    deadline = time.time() + 420
    poll_delay = 5
    while isinstance(row, dict) and row.get("status") in ("processing", "pending") and time.time() < deadline:
        time.sleep(poll_delay)
        poll_delay = min(15, poll_delay + 2)
        polled = curl_json(
            "POST",
            RUNWARE_URL,
            {"Authorization": f"Bearer {key}"},
            [{"taskType": "getResponse", "taskUUID": task_uuid}],
            timeout=90,
        )
        if isinstance(polled, dict) and polled.get("errors"):
            raise AudioError(f"Runware error for {track['id']}: {str(polled['errors'])[:300]}")
        poll_rows = polled.get("data", []) if isinstance(polled, dict) else []
        row = next((r for r in poll_rows if isinstance(r, dict) and r.get("taskUUID") == task_uuid), poll_rows[0] if poll_rows else None)
    if not isinstance(row, dict) or not row.get("audioURL"):
        status = row.get("status") if isinstance(row, dict) else "missing"
        raise AudioError(f"Runware returned no audio URL for {track['id']} (status={status})")
    raw = stage / f"{track['id']}_runware.flac"
    download(str(row["audioURL"]), raw)
    meta = {
        "provider": "Runware",
        "model": track["model"],
        "seed": row.get("seed", track["seed"]),
        "taskUUID": task_uuid,
        "audioUUID": row.get("audioUUID", ""),
        "cost_usd": row.get("cost"),
        "raw_duration_s": round(probe_duration(raw), 3),
    }
    log(f"generated music {track['id']} ({meta['raw_duration_s']}s raw)")
    return {"raw": raw, "meta": meta}


def loop_music(track: dict, raw: pathlib.Path, stage: pathlib.Path) -> pathlib.Path:
    decoded = stage / f"{track['id']}_decoded.wav"
    run_ffmpeg(["-i", str(raw), "-ar", "44100", "-ac", "2", "-c:a", "pcm_s16le", str(decoded)], "decode music")
    with wave.open(str(decoded), "rb") as reader:
        channels = reader.getnchannels()
        rate = reader.getframerate()
        frames = reader.getnframes()
        samples = array.array("h")
        samples.frombytes(reader.readframes(frames))
    if channels != 2 or rate != 44100:
        raise AudioError(f"unexpected decoded music format for {track['id']}")
    start = int(float(track["start_s"]) * rate)
    loop = int(float(track["loop_s"]) * rate)
    xfade = int(float(track["xfade_s"]) * rate)
    if start + loop + xfade >= frames:
        loop = frames - start - xfade - 1
        if loop < 30 * rate:
            raise AudioError(f"raw music too short for loop edit: {track['id']} ({frames / rate:.1f}s)")
        log(f"shortened loop for {track['id']} to {loop / rate:.1f}s")
    out = array.array("h", [0]) * (loop * 2)
    for i in range(xfade):
        u = i / max(1, xfade - 1)
        tail_w = math.cos(u * math.pi * 0.5)
        head_w = math.sin(u * math.pi * 0.5)
        tail_base = (start + loop + i) * 2
        head_base = (start + i) * 2
        out[i * 2] = int(round(samples[tail_base] * tail_w + samples[head_base] * head_w))
        out[i * 2 + 1] = int(round(samples[tail_base + 1] * tail_w + samples[head_base + 1] * head_w))
    out[xfade * 2:] = samples[(start + xfade) * 2:(start + loop) * 2]
    loop_wav = stage / f"{track['id']}_loop.wav"
    with wave.open(str(loop_wav), "wb") as writer:
        writer.setnchannels(2)
        writer.setsampwidth(2)
        writer.setframerate(rate)
        writer.writeframes(out.tobytes())
    return loop_wav


def encode_music(track: dict, loop_wav: pathlib.Path, stage: pathlib.Path) -> tuple[pathlib.Path, int]:
    final = MUSIC_DIR / f"{track['id']}.ogg"
    final.parent.mkdir(parents=True, exist_ok=True)
    target_kbps = 96
    for bitrate in (96, 88, 80, 72, 64):
        target_kbps = bitrate
        run_ffmpeg(
            [
                "-i", str(loop_wav),
                "-af", "loudnorm=I=-20:TP=-1.5:LRA=7",
                "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-b:a", f"{bitrate}k",
                str(final),
            ],
            f"encode music {track['id']}",
        )
        if final.stat().st_size <= MAX_MUSIC_BYTES:
            break
    if final.stat().st_size > MAX_MUSIC_BYTES:
        raise AudioError(f"music {track['id']} exceeds 1 MiB after encoding ({final.stat().st_size} bytes)")
    return final, target_kbps


def generate_replicate(item: dict, stage: pathlib.Path) -> dict:
    key = os.environ.get("REPLICATE_API_TOKEN", "").strip() or os.environ.get("REPLICATE_API_KEY", "").strip()
    if not key:
        raise AudioError("REPLICATE_API_TOKEN (or REPLICATE_API_KEY) is not set")
    payload = {
        "version": REPLICATE_VERSION,
        "input": {
            "prompt": item["prompt"],
            "duration": int(item.get("duration", 1)),
            "steps": int(item.get("steps", 8)),
            "cfg_scale": float(item.get("cfg_scale", 3.0)),
            "seed": int(item["seed"]),
        },
    }
    url = f"{REPLICATE_BASE}/predictions"
    prediction: dict = {}
    for attempt in range(6):
        try:
            response = curl_json("POST", url, {"Authorization": f"Bearer {key}", "Prefer": "wait=60"}, payload, timeout=180)
        except AudioError as exc:
            if attempt == 5 or "429" not in str(exc):
                raise
            time.sleep(15 * (attempt + 1))
            continue
        if not isinstance(response, dict):
            raise AudioError(f"Replicate returned unexpected response for {item['id']}")
        prediction = response
        if prediction.get("status") in ("starting", "processing", "succeeded", "failed", "canceled"):
            break
        detail = str(prediction.get("detail") or prediction.get("error") or prediction.get("status") or "unknown")
        if attempt < 5 and ("429" in detail or "rate" in detail.lower() or "throttl" in detail.lower()):
            wait_s = 15 * (attempt + 1)
            log(f"Replicate rate limited on {item['id']}; retrying in {wait_s}s")
            time.sleep(wait_s)
            continue
        raise AudioError(f"Replicate error for {item['id']}: {detail[:300]}")
    deadline = time.time() + 300
    rate_retries = 0
    while prediction.get("status") in ("starting", "processing") and time.time() < deadline:
        time.sleep(3)
        poll_url = str((prediction.get("urls") or {}).get("get", ""))
        if not poll_url:
            break
        try:
            next_prediction = curl_json("GET", poll_url, {"Authorization": f"Bearer {key}"}, None, timeout=60)
        except AudioError as exc:
            if "429" in str(exc) and rate_retries < 4:
                rate_retries += 1
                time.sleep(15 * rate_retries)
                continue
            raise
        if isinstance(next_prediction, dict):
            prediction = next_prediction
    if prediction.get("status") != "succeeded":
        detail = prediction.get("error") or prediction.get("status") or "unknown"
        raise AudioError(f"Replicate prediction failed for {item['id']}: {str(detail)[:300]}")
    output = prediction.get("output")
    if isinstance(output, list):
        audio_url = next((str(x) for x in output if isinstance(x, str)), "")
    else:
        audio_url = str(output or "")
    if not audio_url:
        raise AudioError(f"Replicate returned no audio output for {item['id']}")
    raw = stage / f"{item['id']}_replicate"
    download(audio_url, raw)
    resolved_version = prediction.get("version")
    if not resolved_version or resolved_version == "hidden":
        resolved_version = REPLICATE_VERSION
    meta = {
        "provider": "Replicate",
        "model": item["model"],
        "version": resolved_version,
        "prediction_id": prediction.get("id", ""),
        "seed": item["seed"],
        "raw_duration_s": round(probe_duration(raw), 3),
    }
    log(f"generated sfx {item['id']} ({meta['raw_duration_s']}s raw)")
    return {"raw": raw, "meta": meta}


def process_sfx(item: dict, raw: pathlib.Path, stage: pathlib.Path) -> pathlib.Path:
    decoded = stage / f"{item['id']}_decoded.wav"
    run_ffmpeg(["-i", str(raw), "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(decoded)], "decode sfx")
    with wave.open(str(decoded), "rb") as reader:
        rate = reader.getframerate()
        frames = reader.getnframes()
        samples = array.array("h")
        samples.frombytes(reader.readframes(frames))
    if rate != 44100:
        raise AudioError(f"unexpected sfx sample rate for {item['id']}")
    threshold = 300
    first = next((i for i, v in enumerate(samples) if abs(v) > threshold), None)
    last = next((i for i in range(frames - 1, -1, -1) if abs(samples[i]) > threshold), None)
    if first is None or last is None:
        raise AudioError(f"sfx {item['id']} is silent")
    pad_start = int(0.005 * rate)
    pad_end = int(0.025 * rate)
    start = max(0, first - pad_start)
    end = min(frames, last + pad_end + 1)
    max_frames = int(float(item.get("max_output_s", 1.0)) * rate)
    if end - start > max_frames:
        end = start + max_frames
    clip = samples[start:end]
    total = len(clip)
    fade_in = min(int(0.006 * rate), total // 4)
    fade_out = min(int(0.04 * rate), total // 2)
    for i in range(fade_in):
        clip[i] = int(clip[i] * (i / max(1, fade_in)))
    for i in range(fade_out):
        idx = total - 1 - i
        clip[idx] = int(clip[idx] * (i / max(1, fade_out)))
    trimmed = stage / f"{item['id']}_trim.wav"
    with wave.open(str(trimmed), "wb") as writer:
        writer.setnchannels(1)
        writer.setsampwidth(2)
        writer.setframerate(rate)
        writer.writeframes(clip.tobytes())
    final = SFX_DIR / f"{item['id']}.wav"
    final.parent.mkdir(parents=True, exist_ok=True)
    run_ffmpeg(
        [
            "-i", str(trimmed),
            "-af", "loudnorm=I=-16:TP=-1.0:LRA=7",
            "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(final),
        ],
        f"encode sfx {item['id']}",
    )
    if final.stat().st_size > TARGET_SFX_BYTES:
        raise AudioError(f"sfx {item['id']} exceeds target size ({final.stat().st_size} bytes)")
    return final


def build_manifest(prompts: dict, stage: pathlib.Path) -> dict:
    manifest = {
        "generated_for": "Cold Start: Winter Microgrid Workshop",
        "note": "AI-generated original audio. No pre-made samples. API keys are never stored here.",
        "music": [],
        "sfx": [],
    }
    for track in prompts["music"]:
        final = MUSIC_DIR / f"{track['id']}.ogg"
        if not final.exists():
            continue
        meta_path = stage / f"{track['id']}_meta.json"
        meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
        manifest["music"].append(
            {
                "id": track["id"],
                "title": track["title"],
                "file": f"game/assets/audio/music/{track['id']}.ogg",
                "provider": meta.get("provider", "Runware"),
                "model": track["model"],
                "seed": meta.get("seed", track["seed"]),
                "taskUUID": meta.get("taskUUID", ""),
                "audioUUID": meta.get("audioUUID", ""),
                "prompt": track["prompt"],
                "raw_duration_s": meta.get("raw_duration_s", 0),
                "loop_start_s": track["start_s"],
                "loop_length_s": track["loop_s"],
                "loop_xfade_s": track["xfade_s"],
                "final_duration_s": round(probe_duration(final), 3),
                "bytes": final.stat().st_size,
                "sha256": sha256_file(final),
                "edit_note": "Trimmed to a seamless loop using an equal-power tail/head crossfade; loudness normalized to about -20 LUFS; OGG Vorbis stereo 44.1 kHz.",
            }
        )
    for item in prompts["sfx"]:
        final = SFX_DIR / f"{item['id']}.wav"
        if not final.exists():
            continue
        meta_path = stage / f"{item['id']}_meta.json"
        meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
        manifest["sfx"].append(
            {
                "id": item["id"],
                "file": f"game/assets/audio/sfx/{item['id']}.wav",
                "provider": meta.get("provider", "Replicate"),
                "model": item["model"],
                "version": meta.get("version", REPLICATE_VERSION),
                "prediction_id": meta.get("prediction_id", ""),
                "seed": meta.get("seed", item["seed"]),
                "prompt": item["prompt"],
                "raw_duration_s": meta.get("raw_duration_s", 0),
                "max_output_s": item.get("max_output_s", 1.0),
                "final_duration_s": round(probe_duration(final), 3),
                "bytes": final.stat().st_size,
                "sha256": sha256_file(final),
                "edit_note": "Trimmed to the usable effect with short fades; loudness normalized to about -16 LUFS; mono 44.1 kHz 16-bit WAV.",
            }
        )
    manifest["updated_utc"] = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return manifest


def verify(prompts: dict) -> int:
    errors: list[str] = []
    for track in prompts["music"]:
        path = MUSIC_DIR / f"{track['id']}.ogg"
        if not path.exists():
            errors.append(f"missing music {path.relative_to(ROOT)}")
            continue
        size = path.stat().st_size
        if size > MAX_MUSIC_BYTES:
            errors.append(f"music {track['id']} too large: {size} bytes")
        if path.read_bytes()[:4] != b"OggS":
            errors.append(f"music {track['id']} is not OGG")
        dur = probe_duration(path)
        if dur < 30:
            errors.append(f"music {track['id']} too short: {dur:.1f}s")
        log(f"music {track['id']}: {size} bytes, {dur:.2f}s")
    for item in prompts["sfx"]:
        path = SFX_DIR / f"{item['id']}.wav"
        if not path.exists():
            errors.append(f"missing sfx {path.relative_to(ROOT)}")
            continue
        size = path.stat().st_size
        if size > MAX_SFX_BYTES:
            errors.append(f"sfx {item['id']} too large: {size} bytes")
        with path.open("rb") as handle:
            header = handle.read(12)
        if header[:4] != b"RIFF" or header[8:12] != b"WAVE":
            errors.append(f"sfx {item['id']} is not WAV")
        dur = probe_duration(path)
        if dur <= 0 or dur > float(item.get("max_output_s", 1.0)) + 0.05:
            errors.append(f"sfx {item['id']} bad duration: {dur:.2f}s")
        log(f"sfx {item['id']}: {size} bytes, {dur:.2f}s")
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8")) if MANIFEST_PATH.exists() else {}
    raw_keys = json.dumps(manifest)
    if re.search(r"rw_[A-Za-z0-9]{12,}|r8_[A-Za-z0-9]{12,}|Authorization|Bearer", raw_keys):
        errors.append("manifest contains a key-like value or auth header")
    if errors:
        for error in errors:
            print(f"VERIFY FAILED: {error}", file=sys.stderr)
        return 1
    log("AUDIO_VERIFY_OK")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--music", action="store_true", help="generate/process music only")
    parser.add_argument("--sfx", action="store_true", help="generate/process sfx only")
    parser.add_argument("--only", nargs="*", default=[], help="limit to specific ids")
    parser.add_argument("--force", action="store_true", help="regenerate even if final asset exists")
    parser.add_argument("--stage-dir", default=str(DEFAULT_STAGE), help="ignored staging directory for raw downloads")
    parser.add_argument("--verify", action="store_true", help="verify existing final assets and manifest only")
    args = parser.parse_args()
    prompts = read_prompts()
    if args.verify:
        return verify(prompts)
    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        raise AudioError("ffmpeg and ffprobe are required")
    stage = pathlib.Path(args.stage_dir)
    stage.mkdir(parents=True, exist_ok=True)
    do_music = args.music or not args.sfx
    do_sfx = args.sfx or not args.music
    if do_music:
        for track in selection(prompts["music"], args.only, args.force, MUSIC_DIR, "ogg"):
            result = generate_runware(track, stage)
            loop_wav = loop_music(track, result["raw"], stage)
            final, kbps = encode_music(track, loop_wav, stage)
            result["meta"]["encoded_kbps"] = kbps
            (stage / f"{track['id']}_meta.json").write_text(json.dumps(result["meta"], indent=2) + "\n", encoding="utf-8")
            log(f"wrote {final.relative_to(ROOT)} ({final.stat().st_size} bytes, {kbps} kbps)")
    if do_sfx:
        sfx_items = selection(prompts["sfx"], args.only, args.force, SFX_DIR, "wav")
        for idx, item in enumerate(sfx_items):
            result = generate_replicate(item, stage)
            final = process_sfx(item, result["raw"], stage)
            (stage / f"{item['id']}_meta.json").write_text(json.dumps(result["meta"], indent=2) + "\n", encoding="utf-8")
            log(f"wrote {final.relative_to(ROOT)} ({final.stat().st_size} bytes)")
            if idx < len(sfx_items) - 1:
                time.sleep(8)
    build_manifest(prompts, stage)
    return verify(prompts)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except AudioError as exc:
        print(f"AUDIO_ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
