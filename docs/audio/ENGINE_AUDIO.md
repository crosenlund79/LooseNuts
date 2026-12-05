# Engine audio: generation methodology and log

**Status:** methodology agreed by the user (2026-12-05) for the company-car pilot. **No engine
audio has been generated yet** (see the log). Use this procedure for every vehicle class, so
that all engines sound like one game.

## Agreed method (the user's specification)

1. Use **ElevenLabs Sound Effects** to generate **one coherent engine recording** per vehicle,
   not separate unrelated clips. For the pilot, the car is a vintage, air-cooled,
   two-cylinder Italian city car (the company car).
2. The recording follows this sequence:
   1. Starter motor and ignition, immediately flaring to relatively high RPM.
   2. Two distinct pushes on the accelerator, with RPM falling between them.
   3. The engine settles into a steady idle for several seconds.
   4. Gentle acceleration, then several seconds of steady low-speed driving.
   5. Deceleration back to idle.
3. Character for the pilot: rattly, charming, mechanically expressive, authentic.
4. Use a consistent **close exterior microphone** perspective. No music, speech, traffic, horns or
   unrelated background noise.
5. **Extract** matching ignition, rev, idle and driving assets from that recording where possible.
   Generate additional matching **loopable** assets only if necessary.
6. In Godot, **crossfade** the loops and apply **modest pitch variation** so the engine responds
   naturally to the vehicle's movement.
7. Pilot limits: **at most six generations**, and a **hard budget of 1,500 credits**.
8. Document the prompts, methodology, selected assets and actual credit consumption here.

## API facts learned (2026-12-05)

- Endpoint: `POST https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_192`,
  with JSON body `{text, duration_seconds, prompt_influence}`.
- **Prompt limit: 450 characters.** Longer prompts are rejected with `text_too_long`, at no
  charge.
- **Cost observed:** a 22-second request was quoted at **242 credits** (about 11 credits per
  second). The whole pilot (one 22 s recording, plus a possible loop or two) should therefore
  fit well under 1,500 credits.
- **Per-key quota.** The connected API key ("Claude Chicago Audio") has its own 20,000-credit
  quota, separate from the account's monthly allowance. On 2026-12-05 it had **35 credits
  left**, so generation was refused (`quota_exceeded`, at no charge). The account itself still
  had about 98,000 credits. The key's limit is changed in the ElevenLabs dashboard (API keys).
- Measure the real cost by reading `character_count` from `GET /v1/user/subscription` before
  and after each request.

## Pilot prompt (prepared, 433 characters)

```
Close exterior mic, one continuous take of a vintage air-cooled two-cylinder Italian city car: starter cranks, engine catches and flares to high RPM, two distinct throttle blips with revs falling between, steady lumpy idle for several seconds, gentle acceleration into several seconds of steady low-speed driving, then deceleration back to idle. Rattly, eager, tappety, charming. No music, speech, traffic, horns or background noise.
```

Settings: `duration_seconds: 22`, `prompt_influence: 0.6`.

## Planned processing (after a successful generation)

1. Keep the raw recording as the source of truth (for example
   `assets/audio/source/company_car_engine_take1.mp3`) and note its generation number.
2. Find the segment boundaries by listening and by an RMS/pitch envelope (ffmpeg), then cut:
   - `template_engine_company_start.ogg`: starter, catch and flare (one-shot)
   - `template_engine_company_rev.ogg`: one throttle blip (one-shot)
   - `template_engine_company_idle.ogg`: idle loop (cut on matching waveform phase, short crossfade)
   - `template_engine_company_drive.ogg`: steady low-speed driving loop
3. If a loop can't be cut cleanly, spend one extra generation on a matching loopable idle or
   drive clip, with the same prompt wording and the `loop` option if the model offers it.
4. In Godot, an engine-sound component crossfades idle ↔ drive by speed, pitch-scales within
   about ±15 %, and plays the start and rev one-shots on events. Files load through the
   `custom/` override resolver, so the user can replace them.

## Reusing this for other vehicle classes

Swap only the vehicle description and character words, and keep the sequence, microphone
perspective and exclusions identical. For example: "a big-block American V8 muscle car, deep
lumpy burble" (American Muscle) or "a high-revving mid-engine V12 hypercar, shrieking"
(Obscenely Expensive). Set a cap per class in the task, and log every request below.

## Generation log

| # | Date | Prompt | Duration | Result | Credits |
| --- | --- | --- | --- | --- | --- |
| — | 2026-12-05 | First draft (626 characters) | 22 s | Rejected: `text_too_long` (limit 450) | 0 |
| — | 2026-12-05 | Pilot prompt above | 22 s | Rejected: `quota_exceeded` (API key had 35 credits; 242 required) | 0 |

**Generations used: 0 of 6. Credits used: 0 of 1,500.**
