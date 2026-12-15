#!/usr/bin/env python3
"""
Gera os áudios do Norte com o VoiceStudio (a correr no teu Mac).

  1. Abre o VoiceStudio e cria/escolhe uma voz (perfil). Dá-lhe um nome, ex: "Norte".
  2. Ver vozes:      python3 scripts/gen_voices.py --list
  3. Testar 3:       python3 scripts/gen_voices.py --voice Norte --kinds drift --limit 3
  4. Gerar tudo:     python3 scripts/gen_voices.py --voice Norte
  5. Copiar p/ apps: sh scripts/sync.sh

Lê shared/voice-lines.json, escreve shared/voice/<tipo>/NN.wav e shared/voice/manifest.json.
Não volta a gerar o que já existe com o mesmo texto (usa --force para refazer).
Só usa a biblioteca padrão do Python.
"""
import argparse, json, struct, sys, time, urllib.request, urllib.error
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINES = ROOT / "shared" / "voice-lines.json"
OUT = ROOT / "shared" / "voice"
MANIFEST = OUT / "manifest.json"


def http(method, url, body=None, timeout=30):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method,
                                 headers={"Content-Type": "application/json"} if data else {})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.status, r.read(), r.headers.get("Content-Type", "")


def wav_seconds(b):
    """Duração de um WAV PCM; None se não for WAV válido."""
    if len(b) < 44 or b[:4] != b"RIFF" or b[8:12] != b"WAVE":
        return None
    i, rate, block, size = 12, None, None, None
    while i + 8 <= len(b):
        cid, clen = b[i:i + 4], struct.unpack("<I", b[i + 4:i + 8])[0]
        if cid == b"fmt ":
            _, ch, rate, _, block, _ = struct.unpack("<HHIIHH", b[i + 8:i + 24])
        elif cid == b"data":
            size = min(clen, len(b) - i - 8)
            break
        i += 8 + clen + (clen & 1)
    if not rate or not block or size is None:
        return None
    return size / (rate * block)


def main():
    ap = argparse.ArgumentParser(description="Gera os áudios do Norte com o VoiceStudio.")
    ap.add_argument("--host", default="http://localhost:3900")
    ap.add_argument("--voice", help="ID ou nome do perfil de voz no VoiceStudio")
    ap.add_argument("--list", action="store_true", help="lista as vozes disponíveis e sai")
    ap.add_argument("--kinds", help="só estes tipos, separados por vírgula (ex: drift,stuck)")
    ap.add_argument("--limit", type=int, default=0, help="no máximo N frases por tipo (para testar)")
    ap.add_argument("--force", action="store_true", help="refaz mesmo o que já existe")
    ap.add_argument("--language", default=None, help="código de língua (por defeito o do voice-lines.json)")
    ap.add_argument("--speed", type=float, default=1.0)
    ap.add_argument("--num-step", type=int, default=32, help="qualidade OmniVoice (16 rápido, 32 qualidade)")
    ap.add_argument("--seed", type=int, default=7, help="semente base; cada frase usa uma diferente")
    ap.add_argument("--instruct", default=None, help="instrução de estilo, se o motor suportar")
    a = ap.parse_args()
    host = a.host.rstrip("/")

    try:
        http("GET", f"{host}/health", timeout=5)
    except Exception as e:
        sys.exit(f"Não encontro o VoiceStudio em {host} ({e}). Abre a app e tenta de novo.")

    _, raw, _ = http("GET", f"{host}/v1/audio/voices")
    voices = json.loads(raw)
    voices = voices.get("data", voices.get("voices", voices)) if isinstance(voices, dict) else voices
    profiles = [v for v in voices if v.get("type") == "profile"]

    if a.list or not a.voice:
        print("Perfis de voz:" if profiles else "Ainda não tens perfis de voz. Cria um no VoiceStudio.")
        for v in profiles:
            print(f"  {v.get('voice_id')}  {v.get('name')}  ({v.get('language') or '?'})")
        if not a.voice:
            print("\nUsa --voice <nome ou id>.")
        return

    known = {str(v.get("voice_id")) for v in profiles} | {str(v.get("name", "")).lower() for v in profiles}
    if a.voice not in known and a.voice.lower() not in known:
        print(f"Aviso: '{a.voice}' não aparece nos perfis. Vou tentar na mesma.")

    spec = json.loads(LINES.read_text(encoding="utf-8"))
    lang = a.language or spec.get("language")
    kinds = spec["kinds"]
    if a.kinds:
        wanted = [k.strip() for k in a.kinds.split(",")]
        kinds = {k: kinds[k] for k in wanted if k in kinds}

    old = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}
    old_clips = {(k, c["file"]): c for k, cs in old.get("kinds", {}).items() for c in cs}
    manifest = {"voice": a.voice, "language": lang, "generatedAt": None,
                "kinds": {k: v for k, v in old.get("kinds", {}).items() if k not in kinds}}

    made = skipped = failed = 0
    t0 = time.time()
    for kind, lines in kinds.items():
        (OUT / kind).mkdir(parents=True, exist_ok=True)
        clips = []
        for i, text in enumerate(lines[: a.limit or None], start=1):
            rel = f"{kind}/{i:02d}.wav"
            path = OUT / rel
            prev = old_clips.get((kind, rel))
            if path.exists() and prev and prev.get("text") == text and prev.get("voice") == a.voice and not a.force:
                clips.append(prev); skipped += 1
                continue
            body = {"model": "tts-1", "voice": a.voice, "input": text, "response_format": "wav",
                    "speed": a.speed, "num_step": a.num_step, "seed": a.seed + i * 101 + len(kind)}
            if lang: body["language"] = lang
            if a.instruct: body["instruct"] = a.instruct
            for attempt in (1, 2):
                try:
                    status, audio, _ = http("POST", f"{host}/v1/audio/speech", body, timeout=300)
                    secs = wav_seconds(audio)
                    if status != 200 or not secs or secs < 0.3:
                        raise ValueError(f"resposta inválida ({status}, {len(audio)} bytes)")
                    path.write_bytes(audio)
                    clips.append({"file": rel, "text": text, "seconds": round(secs, 2), "voice": a.voice})
                    made += 1
                    print(f"  ok  {rel}  {secs:4.1f}s  {text}")
                    break
                except urllib.error.HTTPError as e:
                    msg = e.read().decode(errors="replace")[:300]
                    print(f"  erro {rel}: HTTP {e.code} {msg}")
                    if e.code in (400, 401, 403, 404, 409): failed += 1; break
                except Exception as e:
                    print(f"  erro {rel} (tentativa {attempt}): {e}")
                    if attempt == 2: failed += 1
        manifest["kinds"][kind] = clips

    manifest["generatedAt"] = datetime.now(timezone.utc).isoformat(timespec="seconds")
    OUT.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    total = sum(len(v) for v in manifest["kinds"].values())
    print(f"\nFeito em {time.time() - t0:.0f}s: {made} novos, {skipped} já existiam, {failed} falharam. "
          f"Manifesto com {total} clips.\nAgora: sh scripts/sync.sh")


if __name__ == "__main__":
    main()
