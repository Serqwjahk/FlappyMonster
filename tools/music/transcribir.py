#!/usr/bin/env python3
# tools/music/transcribir.py — GRABACIÓN → MIDI lo más fiel posible (una pieza tocada por el usuario: teclado y un
# colchón de cuerdas, p. ej. ~/Descargas/him.m4a). Es el método que el usuario aprobó (2026-12-17) después de dos
# intentos rechazados (basic-pitch + leer el espectrograma a ojo: faltaban trozos y el trémolo de las cuerdas salía
# como notas rápidas de piano). Documentado en docs/audio/transcription.md. No toca assets/.
#
#   1. SEPARAR con Demucs de 6 pistas (htdemucs_6s). El teclado puede caer repartido entre las pistas guitar y piano
#      (Demucs cambia de una a otra): se suman (--teclado guitar,piano). Las cuerdas / colchones caen en other.
#   2. AFINACIÓN: se mide en el teclado (librosa.estimate_tuning, en centésimas) y se lleva el audio a La 440 antes
#      de transcribir (los modelos esperan esa afinación); el MIDI la devuelve con un pitch bend en cada canal.
#   3. TRANSCRIBIR el teclado con DOS modelos de piano que se comprueban uno al otro: Transkun y el de ByteDance (alta
#      resolución). Se queda lo que dicen los dos (misma nota, ataques a menos de 70 ms) y lo que solo vio uno si es
#      fuerte; fuera las dudosas muy agudas o larguísimas (fugas del colchón).
#   4. COMPROBAR CADA NOTA contra el espectro del teclado afinado: si el semitono de al lado suena mucho más fuerte al
#      atacar (y no es otra nota que ya suena), se corrige a ese semitono.
#   5. REJILLA que sigue el rubato: pulso de corcheas con librosa (beat_track, tightness alto) extendido a todo el
#      audio; cada nota a la semicorchea más cercana.
#   6. PISTAS: mano derecha (desde --corte, por defecto Sol3), mano izquierda, y CUERDAS (acordes por medio compás
#      según la armonía del teclado, desde que el stem de cuerdas suena; ese stem es demasiado borroso para leer
#      notas sueltas). VOLÚMENES: las velocidades de los modelos; el volumen (CC7) de cada pista se ajusta para que la
#      relación teclado / cuerdas sea la del original.
#   7. PREVIAS con el soundfont GM: todo, solo mano derecha, el original separado, original-izquierda / MIDI-derecha,
#      y los números (parecido por compás, afinación, notas corregidas) en <salida>/informe.txt.
#
#   ~/.venvs/fm-transcribe/bin/python tools/music/transcribir.py AUDIO SALIDA [--nombre him_v5] [--teclado guitar,piano]
#                                                                        [--corte 55] [--sin-cuerdas]
#   Entorno (una vez): uv venv --python 3.11 ~/.venvs/fm-transcribe; con VIRTUAL_ENV=~/.venvs/fm-transcribe:
#     uv pip install torch torchaudio --index-url https://download.pytorch.org/whl/cu128
#     uv pip install transkun piano_transcription_inference essentia demucs librosa mido pretty_midi soundfile
#   (los modelos se bajan solos la primera vez; con GPU NVIDIA tarda < 1 min por minuto de audio)
import argparse, os, subprocess, sys, json
import numpy as np

SF2 = os.path.expanduser('~/.local/share/soundfonts/GeneralUser-GS.sf2')
NOMBRES = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B']
ACORDES = {'F': [5, 9, 0], 'Bb': [10, 2, 5], 'Bbm': [10, 1, 5], 'Gm7': [7, 10, 2, 5], 'Bbm6': [10, 1, 5, 7],
           'C': [0, 4, 7], 'C7': [0, 4, 7, 10], 'Dm': [2, 5, 9], 'Am': [9, 0, 4], 'G': [7, 11, 2], 'Em': [4, 7, 11],
           'D': [2, 6, 9], 'A': [9, 1, 4], 'Eb': [3, 7, 10], 'Ab': [8, 0, 3], 'Db': [1, 5, 8], 'Gm': [7, 10, 2],
           'Cm': [0, 3, 7], 'Fm': [5, 8, 0], 'E': [4, 8, 11], 'B': [11, 3, 6], 'Bm': [11, 2, 6], 'F#m': [6, 9, 1]}


def nm(p):
    return NOMBRES[p % 12] + str(p // 12 - 1)


def sh(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        print(r.stdout[-2000:], r.stderr[-2000:]); raise SystemExit(f'falló: {cmd[0]}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('audio'); ap.add_argument('salida')
    ap.add_argument('--nombre', default='transcripcion')
    ap.add_argument('--teclado', default='guitar,piano', help='stems de Demucs que forman el instrumento principal')
    ap.add_argument('--corte', type=int, default=55, help='nota MIDI que separa mano derecha / izquierda')
    ap.add_argument('--sin-cuerdas', action='store_true')
    a = ap.parse_args()
    import librosa, soundfile as sf, mido, pretty_midi as P, torch
    dev = 'cuda' if torch.cuda.is_available() else 'cpu'
    out = os.path.abspath(a.salida); os.makedirs(out, exist_ok=True)
    tmp = os.path.join(out, '_trabajo'); os.makedirs(tmp, exist_ok=True)
    py = sys.executable
    inf = []

    def log(s):
        print(s); inf.append(s)

    # 1. separar ────────────────────────────────────────────────────────────────────────────────────────────────
    mix = os.path.join(tmp, 'mezcla.wav')
    sh(['ffmpeg', '-v', 'quiet', '-y', '-i', a.audio, '-ar', '44100', mix])
    stems = os.path.join(tmp, 'sep', 'htdemucs_6s', 'mezcla')
    if not os.path.exists(os.path.join(stems, 'other.wav')):                # (se reutiliza si ya está)
        sh([py, '-m', 'demucs', '-n', 'htdemucs_6s', '-d', dev, '-o', os.path.join(tmp, 'sep'), mix])
    y_mix, sr = sf.read(mix)
    tec = sum(sf.read(os.path.join(stems, s + '.wav'))[0] for s in a.teclado.split(','))
    cue = sf.read(os.path.join(stems, 'other.wav'))[0]
    rms = lambda x: float(np.sqrt(np.mean(np.asarray(x) ** 2)))
    log(f'energía de los stems: ' + ' '.join(f'{s} {rms(sf.read(os.path.join(stems, s + ".wav"))[0]):.4f}'
                                          for s in ('guitar', 'piano', 'other', 'bass', 'drums', 'vocals')))

    # 2. afinación ──────────────────────────────────────────────────────────────────────────────────────────────
    tm = tec.mean(1) if tec.ndim == 2 else tec
    tuning = float(librosa.estimate_tuning(y=librosa.resample(tm, orig_sr=sr, target_sr=22050), sr=22050,
                                           bins_per_octave=60))           # en semitonos (−0,5 … 0,5)
    log(f'afinación del original: {tuning * 100:+.0f} centésimas respecto a La 440')
    tec440 = np.stack([librosa.effects.pitch_shift(c, sr=sr, n_steps=-tuning) for c in np.atleast_2d(tec.T)], 1)
    cue440 = np.stack([librosa.effects.pitch_shift(c, sr=sr, n_steps=-tuning) for c in np.atleast_2d(cue.T)], 1)
    f_tec, f_cue = os.path.join(tmp, 'teclado.wav'), os.path.join(tmp, 'cuerdas.wav')
    sf.write(f_tec, tec440, sr); sf.write(f_cue, cue440, sr)

    # 3. dos transcriptores ─────────────────────────────────────────────────────────────────────────────────────
    f_tk, f_bd = os.path.join(tmp, 'transkun.mid'), os.path.join(tmp, 'bytedance.mid')
    sh([os.path.join(os.path.dirname(py), 'transkun'), f_tec, f_tk, '--device', dev])
    from piano_transcription_inference import PianoTranscription, sample_rate
    au, _ = librosa.load(f_tec, sr=sample_rate, mono=True)
    PianoTranscription(device=dev).transcribe(au, f_bd)
    def rd(f):
        """notas con el PEDAL de resonancia aplicado (los dos modelos lo detectan: alarga la nota hasta soltarlo)"""
        out = []
        for i in P.PrettyMIDI(f).instruments:
            cc = sorted((c.time, c.value >= 64) for c in i.control_changes if c.number == 64)
            ups = []; down = None
            for t_, d_ in cc:
                if d_ and down is None: down = t_
                elif not d_ and down is not None: ups.append((down, t_)); down = None
            if down is not None: ups.append((down, 1e9))
            for n in i.notes:
                e_ = n.end
                for d0, d1 in ups:
                    if d0 <= n.end < d1: e_ = max(e_, d1)
                out.append((n.start, min(e_, n.start + 8.0), n.pitch, n.velocity))
        return sorted(out)
    tk, bd = rd(f_tk), rd(f_bd)
    same = lambda n, l: any(abs(n[0] - m[0]) < 0.07 and n[2] == m[2] for m in l)
    notes = []
    for n in tk:
        ok = same(n, bd)
        if not ok and (n[2] >= 79 or n[1] - n[0] > 6):
            continue                                                        # dudosa: fuga del colchón
        notes.append(list(n))
    extra = [list(n) for n in bd if not same(n, tk) and n[3] >= 60]
    log(f'Transkun {len(tk)} notas, ByteDance {len(bd)}; coinciden {sum(same(n, bd) for n in tk)} '
        f'({100 * sum(same(n, bd) for n in tk) // max(1, len(tk))} % de Transkun); + {len(extra)} fuertes de ByteDance')
    notes += extra

    # 4. cada nota contra el espectro ───────────────────────────────────────────────────────────────────────────
    y22 = librosa.resample(tec440.mean(1), orig_sr=sr, target_sr=22050)
    hop = 256
    lo = 21
    C = np.abs(librosa.cqt(y22, sr=22050, hop_length=hop, fmin=librosa.midi_to_hz(lo), n_bins=88))
    fixes = 0
    pc = np.zeros(12)                                                       # las alturas de la pieza (por duración)
    for n in notes:
        pc[n[2] % 12] += n[1] - n[0]
    allowed = {i for i in range(12) if pc[i] >= 0.01 * pc.sum()}
    log('alturas de la pieza: ' + ' '.join(NOMBRES[i] for i in sorted(allowed)))
    for n in notes:
        f0 = int(n[0] * 22050 / hop); f1 = max(f0 + 2, min(int(min(n[1], n[0] + 0.25) * 22050 / hop), C.shape[1]))
        e = lambda p: C[p - lo, f0:f1].mean() if lo <= p < lo + 88 else 0
        here = e(n[2])
        for q in (n[2] - 1, n[2] + 1):
            other_sounds = any(abs(m[0] - n[0]) < 0.1 and m[2] == q for m in notes if m is not n)
            if q % 12 in allowed and e(q) > 2.5 * here and not other_sounds:
                log(f'  corregida {nm(n[2])} → {nm(q)} a {n[0]:.2f} s'); n[2] = q; fixes += 1
                break
    log(f'notas corregidas al semitono de al lado: {fixes}')

    # 5. rejilla con rubato ─────────────────────────────────────────────────────────────────────────────────────
    ym = librosa.resample(y_mix.mean(1) if y_mix.ndim == 2 else y_mix, orig_sr=sr, target_sr=22050)
    o = librosa.onset.onset_strength(y=ym, sr=22050, hop_length=128)
    _, bf = librosa.beat.beat_track(onset_envelope=o, sr=22050, hop_length=128, start_bpm=140, tightness=400)
    bt = librosa.frames_to_time(bf, sr=22050, hop_length=128)
    per = float(np.median(np.diff(bt)))
    while bt[0] - per > -0.05: bt = np.r_[bt[0] - per, bt]
    while bt[-1] < len(ym) / 22050 + per: bt = np.r_[bt, bt[-1] + per]
    idx = np.arange(len(bt)) * 2.0
    q = lambda t: int(round(np.interp(t, bt, idx)))
    bpm = 60 / per / 2
    log(f'pulso: corcheas a {60 / per:.1f} → negra a {bpm:.2f} BPM (con rubato: la rejilla lo sigue)')
    qn = sorted({(q(s), max(1, min(48, q(e) - q(s))), p, int(v)) for s, e, p, v in notes})

    # 6. pistas y volúmenes ─────────────────────────────────────────────────────────────────────────────────────
    rh = [n for n in qn if n[2] >= a.corte]; lh = [n for n in qn if n[2] < a.corte]
    strings = []
    cr = librosa.feature.rms(y=librosa.resample(cue440.mean(1), orig_sr=sr, target_sr=22050), hop_length=512)[0]
    tr_ = librosa.feature.rms(y=y22, hop_length=512)[0]
    if not a.sin_cuerdas:
        for h in range(len(bt) // 4):
            t0, t1 = bt[h * 4], bt[min(h * 4 + 4, len(bt) - 1)]
            f0, f1 = int(t0 * 22050 / 512), int(t1 * 22050 / 512)
            if f1 <= f0 or cr[f0:f1].mean() < 0.12 * np.percentile(cr, 95):
                continue
            c = np.zeros(12)
            for k, d, p, v in qn:
                ov = max(0, min(k + d, h * 8 + 8) - max(k, h * 8)); c[p % 12] += ov * v * (2 if p < 50 else 1)
            if not c.any():
                continue
            best = max(ACORDES, key=lambda n: sum(c[i] for i in ACORDES[n]) / len(ACORDES[n]) ** .6)
            # su dinámica: la del stem de cuerdas en ese medio compás (velocidad GM ≈ 40·log10 en dB)
            ddb = 20 * np.log10(cr[f0:f1].mean() / np.median(cr[cr > 0.12 * np.percentile(cr, 95)]))
            vel = int(np.clip(64 * 10 ** (ddb / 40), 20, 127))
            for pc in ACORDES[best][:3]:
                strings.append((h * 8, 8, 69 + (pc - 69) % 12 - (12 if (pc - 69) % 12 > 8 else 0), vel))
    bend = int(round(8192 * tuning / 2))                                     # rango de pitch bend: ±2 semitonos

    def write(path, tracks, vols):
        mf = mido.MidiFile(type=1, ticks_per_beat=480); T = 120
        t0 = mido.MidiTrack(); mf.tracks.append(t0)
        t0 += [mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(bpm)),
               mido.MetaMessage('time_signature', numerator=4, denominator=4),
               mido.MetaMessage('text', text=f'afinacion {tuning * 100:+.0f} cents (pitch bend en cada canal)')]
        for ch, (name, lst, prog) in enumerate(tracks):
            tr = mido.MidiTrack(); mf.tracks.append(tr)
            tr += [mido.MetaMessage('track_name', name=name), mido.Message('program_change', program=prog, channel=ch),
                   mido.Message('control_change', channel=ch, control=7, value=int(np.clip(vols[ch], 1, 127))),
                   mido.Message('pitchwheel', channel=ch, pitch=bend)]
            ev = []
            for k, d, p, v in lst:
                ev += [((k + d) * T - 1, 0, p, 0), (k * T, 1, p, int(np.clip(v, 1, 127)))]
            t = 0
            for tt, on, p, v in sorted(ev):
                tr.append(mido.Message('note_on' if on else 'note_off', channel=ch, note=p, velocity=v if on else 0,
                                       time=tt - t)); t = tt
        mf.save(path)

    def render(mid, wav):
        sh(['fluidsynth', '-ni', '-R', '0', '-C', '0', '-g', '0.8', '-r', '44100', '-F', wav, SF2, mid])
        return librosa.load(wav, sr=22050)[0]

    tracks = [('Mano derecha', rh, 0), ('Mano izquierda', lh, 0)] + ([('Cuerdas', strings, 48)] if strings else [])
    vols = [100, 100, 100]
    # volumen: cada pista sola, medida donde suena, contra su parte del original (teclado y cuerdas separados)
    def level(ch_):
        mid = os.path.join(tmp, f'solo{ch_}.mid')
        write(mid, [(n_, l_ if i == ch_ else [], p_) for i, (n_, l_, p_) in enumerate(tracks)], vols)
        x = render(mid, os.path.join(tmp, f'solo{ch_}.wav'))
        x = x[np.abs(x) > 1e-3]
        return rms(x) if len(x) else 0
    if strings:
        on = lambda x: x[np.abs(x) > 1e-3]
        want = rms(on(librosa.resample(cue440.mean(1), orig_sr=sr, target_sr=22050))) / rms(on(y22))
        got = level(2) / max(1e-9, (level(0) + level(1)) / 2)
        vols[2] = int(np.clip(100 * np.sqrt(want / max(got, 1e-9)), 10, 127))   # (CC7 va al cuadrado: amplitud ∝ (cc/127)²)
        log(f'volumen de las cuerdas (CC7): {vols[2]} (relación cuerdas/teclado del original {want:.2f})')
    midi = os.path.join(out, a.nombre + '.mid')
    write(midi, tracks, vols)
    log(f'MIDI: {midi}  ({len(rh)} notas mano derecha, {len(lh)} izquierda, {len(strings)} de cuerdas)')

    # 7. previas y números ──────────────────────────────────────────────────────────────────────────────────────
    full = render(midi, os.path.join(tmp, 'todo.wav'))
    write(os.path.join(tmp, 'rh.mid'), [tracks[0]] + [(n_, [], p_) for n_, _, p_ in tracks[1:]], vols)
    render(os.path.join(tmp, 'rh.mid'), os.path.join(tmp, 'rh.wav'))
    sf.write(os.path.join(tmp, 'teclado_orig.wav'), tec, sr); sf.write(os.path.join(tmp, 'cuerdas_orig.wav'), cue, sr)
    enc = lambda src, dst, af='loudnorm': sh(['ffmpeg', '-v', 'quiet', '-y', '-i', src, '-af', af, os.path.join(out, dst)])
    enc(os.path.join(tmp, 'todo.wav'), a.nombre + '_piano.ogg')
    enc(os.path.join(tmp, 'rh.wav'), a.nombre + '_solo_mano_derecha.ogg')
    enc(os.path.join(tmp, 'teclado_orig.wav'), 'original_solo_teclado.ogg')
    enc(os.path.join(tmp, 'cuerdas_orig.wav'), 'original_solo_cuerdas.ogg')
    sh(['ffmpeg', '-v', 'quiet', '-y', '-i', mix, '-i', os.path.join(tmp, 'todo.wav'), '-filter_complex',
        '[0]aformat=channel_layouts=mono,loudnorm,aresample=44100[a];[1]aformat=channel_layouts=mono,loudnorm,'
        'aresample=44100[b];[a][b]join=inputs=2:channel_layout=stereo[o]', '-map', '[o]',
        os.path.join(out, a.nombre + '_comparar_original_izq_midi_der.ogg')])
    ch = lambda x: librosa.feature.chroma_cqt(y=x, sr=22050, hop_length=512)
    ref = librosa.feature.chroma_cqt(y=ym, sr=22050, hop_length=512)          # (el original con su afinación)
    got = ch(full)
    sims = []
    for k in range(len(bt) // 8):
        f0, f1 = int(bt[k * 8] * 22050 / 512), int(bt[min(k * 8 + 8, len(bt) - 1)] * 22050 / 512)
        if f1 > min(ref.shape[1], got.shape[1]): break
        x, y = ref[:, f0:f1].mean(1), got[:, f0:f1].mean(1)
        if np.linalg.norm(x) < 1e-6 or np.linalg.norm(y) < 1e-6: continue
        sims.append(x @ y / np.linalg.norm(x) / np.linalg.norm(y))
    log('parecido por compás con el original (croma): ' + ' '.join(f'{s:.2f}' for s in sims) +
        f'  media {np.mean(sims):.3f}')
    open(os.path.join(out, 'informe.txt'), 'w').write('\n'.join(inf) + '\n')


if __name__ == '__main__':
    main()
