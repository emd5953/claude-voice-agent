#!/bin/bash
# Claude Code "Stop" hook: speak the assistant's latest response via ElevenLabs.
# No Anthropic key needed — Claude Code produced the text; this just voices it.
# Exits 0 quietly on any problem so it never disrupts your session.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$DIR/.last_spoken"   # sha of the last text we spoke (dedupe + race guard)

# --- ElevenLabs API key: from env, else from a key file next to this script ---
KEY="${ELEVENLABS_API_KEY:-}"
if [ -z "$KEY" ] && [ -f "$DIR/elevenlabs.key" ]; then
  KEY="$(tr -d '[:space:]' < "$DIR/elevenlabs.key")"
fi
[ -z "$KEY" ] && exit 0

VOICE_ID="EXAVITQu4vr4xnSDxMaL"      # "Bella" — swap for any voice id
MODEL_ID="eleven_flash_v2_5"          # low-latency model (was multilingual_v2)

# --- transcript path from the hook's stdin JSON ---
INPUT="$(cat)"
TRANSCRIPT="$(printf '%s' "$INPUT" | jq -r '.transcript_path // empty')"
if [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; then exit 0; fi

latest_text() {
  jq -rs '
    [ .[] | select(.type == "assistant") ] | last
    | .message.content[]? | select(.type == "text") | .text
  ' "$TRANSCRIPT" 2>/dev/null | sed -E 's/[*_`#>]//g' | tr '\n' ' '
}

# Race guard: when this hook fires, the newest reply may not be flushed to the
# transcript yet, so "latest" can still be the PREVIOUS response. Poll briefly
# until we see something different from what we last spoke.
PREV="$(cat "$STATE" 2>/dev/null)"
TEXT=""; H=""
for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do   # up to ~3s, only while racing
  TEXT="$(latest_text)"
  H="$(printf '%s' "$TEXT" | shasum | cut -d' ' -f1)"
  if [ -n "${TEXT// /}" ] && [ "$H" != "$PREV" ]; then break; fi
  sleep 0.25
done

# Nothing new (or empty) -> don't repeat the previous response
[ -z "${TEXT// /}" ] && exit 0
[ "$H" = "$PREV" ] && exit 0
printf '%s' "$H" > "$STATE"

TEXT="${TEXT:0:2500}"   # cost/length cap

MP3="$(mktemp).mp3"
curl -sS -X POST \
  "https://api.elevenlabs.io/v1/text-to-speech/${VOICE_ID}?output_format=mp3_44100_128" \
  -H "xi-api-key: ${KEY}" \
  -H "Content-Type: application/json" \
  -d "$(jq -n --arg t "$TEXT" --arg m "$MODEL_ID" '{text: $t, model_id: $m}')" \
  -o "$MP3" 2>/dev/null

afplay "$MP3" 2>/dev/null || true
rm -f "$MP3"
exit 0
