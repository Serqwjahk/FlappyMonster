# Transcribing a recording to MIDI

How to turn a short recording the user plays (keyboard, maybe with a pad or strings) into a MIDI faithful enough to
compose a track on. **The track can only be as good as the transcription**: when the transcription is wrong, the track
built on it is wrong too (the user, 2026-12-17). Get the transcription approved BEFORE composing on it.

## What · files

- `tools/music/transcribir.py AUDIO SALIDA [--nombre X] [--teclado guitar,piano] [--corte 55] [--sin-cuerdas]`:
  the whole pipeline. It writes `<SALIDA>/<X>.mid`, previews (`_piano.ogg`, `_solo_mano_derecha.ogg`,
  `_comparar_original_izq_midi_der.ogg`, the original separated into keyboard and strings), `informe.txt` (the numbers)
  and `_trabajo/` (stems, each model's raw MIDI). It never touches `assets/`. Outputs go to
  `~/FlappyMonster_pruebas/…`.
- Environment `~/.venvs/fm-transcribe` (Python 3.11, outside the repo; uses an NVIDIA GPU, otherwise the CPU). Its
  install commands are in the script header. The models download themselves the first time.

## The method (each step fixes a failure that really happened)

1. **Separate** with Demucs 6 stems (`htdemucs_6s`). The keyboard can end up split between the `guitar` and `piano`
   stems (Demucs switches mid-piece), so they are summed. A strings pad ends up alone in `other`.
   *Before:* transcribing the full mix turned the pad's tremolo into "fast piano notes", and pad notes were taken for
   melody.
2. **Tuning**: measured on the keyboard stem (`librosa.estimate_tuning`). The audio is moved to A440 before
   transcribing, and the MIDI gets the offset back as a pitch bend on every channel. *Before:* the MIDI was correct
   but sounded "out of tune" next to the recording (him.m4a is +31 cents).
3. **Two piano models check each other**: Transkun and ByteDance high-resolution. The script keeps the notes both
   detect (same pitch, attacks under 70 ms apart) and the strong notes only one of them caught. It drops a doubtful
   note when it is very high or very long, because that is the pad leaking into the keyboard stem. On him.m4a they
   agreed on 92 % of the notes after retuning (84 % before). Both models detect the **sustain pedal**, and note ends
   are extended to the pedal release. *Before:* the final chord stopped early.
4. **Semitone check**: a note moves to the neighbouring semitone only if that semitone is much stronger in the
   spectrum at the attack, is not another sounding note, AND is one of the piece's own pitch classes. *Before:*
   leakage "corrected" notes to F♯, A♭ and B, which do not occur in an F-major piece.
5. **A beat grid that follows the rubato**: librosa beat tracking on 8th notes with high tightness, extended over the
   whole file. Every note snaps to the nearest 16th on that grid.
6. **Tracks and levels**: the right hand (from `--corte` up), the left hand, and the strings. The pad's stem is too
   blurred to read single notes, so its notes are chords per half bar following the keyboard's harmony. Each chord
   takes its velocity from the pad stem's level (the pad swells at the end of him.m4a). The strings' CC7 is set so
   that the strings-to-keyboard ratio matches the original's. CC7 acts on a squared amplitude curve, so the script
   uses the square root of the ratio.
7. **Numbers in `informe.txt`**: chroma similarity per bar against the original and the corrected notes. The tuning
   and the per-bar level difference are measured separately, as below.

## Checks that do not need ears

- Similarity per bar (chroma): him.m4a v5 scored 0.97 on average. The bars of the final fade score lower.
- Level per bar, normalised: the render against the original within ±1.5 dB, except the natural ringing at the end.
- Tuning of the render vs the original, as the median pyin deviation (v5: +27 vs +31 cents).
- **None of this is listening.** The user compares `…_comparar_original_izq_midi_der.ogg` and names the seconds that
  are wrong.

## History (the user's verdicts)

- v1-v2 (basic-pitch + reading the spectrogram by eye): "almost, it is missing pieces", then "from 0:21 the melody
  gets dirty: you read a strings effect as small fast piano notes". In bars 4-6 the melody had also been written an
  octave too high.
- v4 (this method without retuning): "almost right, some detuning, and the volume mix may be a bit off". Fixed in v5
  by steps 2, 3 (pedal), 4 (pitch classes) and 6 (levels).
- Rejected approaches: basic-pitch on the mix, a hand-made "melody tracker" from CQT onsets, and choosing notes or
  octaves by eye. Each one confused harmonics, the octave doubling and the pad with melody.

## Related

[music-guide](music-guide.md) (composing on the transcription: keep the user's melody, chords and form,
"remake keeps the prototype") · [music-catalog](music-catalog.md) (older notes on basic-pitch and demucs).
