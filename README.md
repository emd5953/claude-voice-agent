# Claude Code Voice Output (ElevenLabs)

Speaks **every Claude Code response aloud** using ElevenLabs, so you can listen
instead of read. It works as a Claude Code **Stop hook**: when a response
finishes, `speak.sh` grabs the text and sends it to ElevenLabs.

**No Anthropic API key needed** — Claude Code already generates the responses
(your subscription covers that). The only credential is your ElevenLabs key.

## Setup (one time)

1. Get an ElevenLabs API key: https://elevenlabs.io/app/settings/api-keys
2. Save it next to the script:
   ```sh
   cd ~/Documents/github/claude-voice-agent
   cp elevenlabs.key.example elevenlabs.key
   # edit elevenlabs.key and paste your key (this file is gitignored)
   ```
3. The hook is already registered in `~/.claude/settings.json`. Open the
   `/hooks` menu once (or restart Claude Code) so it picks up the change.

That's it — the next response Claude finishes will play through your speakers.

## How it works

- `speak.sh` is wired to the **Stop** hook in `~/.claude/settings.json`.
- On each finished response it reads the session transcript, pulls the last
  assistant message, strips markdown, and POSTs it to ElevenLabs `/text-to-speech`.
- The returned MP3 plays via macOS `afplay` (built in — no ffmpeg/mpv).
- It runs `async`, so your session is never blocked waiting on audio.
- Any missing key / error exits quietly, so it can't disrupt Claude Code.

## Customizing

Edit `speak.sh`:
- **Voice:** change `VOICE_ID` (browse https://elevenlabs.io/app/voice-library).
- **Length cap:** change the `2500` character limit (controls cost per response).

## Turn it off

Delete the `"hooks"` block from `~/.claude/settings.json`, or run `/hooks` and
remove the Stop hook. (You can also delete `elevenlabs.key` — with no key, the
hook just stays silent.)
