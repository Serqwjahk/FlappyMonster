# Music history: every track, version by version, with the user's verdicts

A chronological log. It exists because composing here is done blind (by measurement), so what the user accepted and
rejected — and why — is the most valuable knowledge for the next change. **It is history, not a description of the
current files**: several entries describe arrangements that were later replaced (the borrowed-tune arrangements
`tentacle_*`, `winter_nes`, `melody_nes`, `tentacle_chip`, `menus_chip` are retired and archived outside the repo).
Current state: [reference/music](../reference/music.md) and [music-catalog](music-catalog.md).

Status: **the soundtrack is complete (2026-10-03)**. No borrowed tune ships except the samples the user asked for
(Tentacle Tantrum cells in the Crab Tantrums, the Winter Fallympics motif and 1:48 phrase in the snow set, 8 bars of
the old level tune in the final boss, Verity's hook).

## The reorganisation of 3.48.0 and the island sets

- Renames (old → id/file now): classic / level_nes → `pradera_1`; dark_cave → `cuevas_oscuras`; boss / boss_nes →
  `boss_generic` (intro + loop); tentacle_nes → `crab_tantrum_normal`; tentacle_winter → `crab_tantrum_icy`;
  tentacle_gloomy → `crab_tantrum_gloomy`; winter_nes → `snowball_boss`; tentacle_chip(_instrumental) →
  `crab_tantrum_chip(_instrumental)` (extras); youWin → `victory`. Old ids still work: `"aliases"` in index.json →
  `Music.id(id)` (levels, zones, old rooms).

- PENDING SLOTS (`"pending": true`, file path already set, `fallback` id plays meanwhile via `Music.playable` in
  `Sound.resolve`; a listed file that doesn't exist also counts as pending): pradera_2, costa_1/2, fortaleza_1/2,
  nieve_1/2, cuevas_1, volcan_1/2 (fallback pradera_1; cuevas_1 → cuevas_oscuras) and `victory` (no fallback: silent).
  To fill a slot: drop the file at that path and remove `pending`/`fallback`.

- The BORROWED placeholder tracks the user removed (flying_machine, hidro_city, labyrinth intro/loop, boss_battle
  intro/loop, TentacleTantrum.ogg, winter.ogg, victory.ogg, and the old level.ogg) are archived OUTSIDE the repo:
  `FlappyMonster_originals/music/placeholders/` (generators read their references from there: `famicom.ref(name)`).

- User renames after the reorg: the level tune is `fortaleza_1` (never meant for the meadow; `pradera_1` is a pending slot, default fallback = fortaleza_1) and the chip tracks are `mirror_boss` / `mirror_boss_inst` (the Mirror fight).

- ISLAND LEVEL MUSIC = `tools/music/worlds_nes.py` (follows the guide: intro 4 · A · A' · B · A'', 3+3+2 kick, the
  game motif "la llamada" closing phrase B). MEADOW done (3.49.0, verified by numbers only): `pradera_1` (G major,
  136 BPM, pulse lead + echo, hopping bass, offbeat chords, bird trill; 3 variants for the user to pick: `previas` →
  `FlappyMonster_pruebas/musica/pradera_1_{A,B,C}.ogg`, A installed), `pradera_2` (v3 "Galope": C MAJOR, 144, galop rhythm
  dotted-8th + 16th in melody, bass and kick, flute lead — v1 was pradera_1 transposed to E minor (too similar,
  harmonic rubs), v2 its own E-minor tune (the user: melody and instrumentation didn't fit each other): a minor tune
  over the meadow's happy hopping arrangement doesn't work; the 'second face' changes KEY, RHYTHM and TIMBRE, not mode), `pradera_bonus` (152, four-on-the-floor + an 8-bar
  PERCUSSION SOLO before the last pass: snare/tom call and response, running toms, growing roll; isla_flotante). The
  user approved pradera_1 (variant A) and pradera_bonus. Other islands: add their melody + arrangement there.
  User's decisions: the island table of the guide is approved; arrangements of borrowed tunes stay FOR NOW but get
  replacements with a similar vibe that keep a motif or a recognizable element as a "sample", never a copy.

- FORTRESS (3.51.0, all new; verified by numbers only): the old `fortaleza_1` (level_nes, an arrangement of a
  BORROWED tune) was removed from the game → `FlappyMonster_originals/music/placeholders/fortaleza_1_level_nes.ogg`
  (`melody_nes.py`'s level output now goes there too). New set in `worlds_nes.py`: `fortaleza_1` "Marcha de hierro"
  (C minor, 140: VRC6 saw an octave down + pulse, march rhythm tan · ta-ta in melody, fifth stabs and snare, octave
  bass, metal noise offbeats, triplet FANFARE motif), `fortaleza_2` "Engranajes" (G minor, 126: thin staccato pulse,
  fifth/root tick-tock, locomotive bass, metallic 16th noise, anvil motif — factories, quarry, the train),
  `fortaleza_bonus` (the march at 156 + percussion solo; ciudadela_alterna). `boss_generic` still uses the borrowed
  tune (pending replacement, like the Crab Tantrums and snowball_boss).

- ISLAND BOSS THEMES (3.52.0, `worlds_nes.py`, `boss=True` = crash every 2 bars + snare fill every 4; intro + loop;
  verified by numbers only): `gummy_king_boss` "Su Majestad Gummy" (G major like the meadow, 152: dotted pompous
  fanfare, pulse + its octave, jelly bass hopping to the octave, timpani + the meadow trill; B in E minor;
  reino_gummy + jefe_gummy arena) and `evil_ship_boss` "Persecución" (C minor like the fortress, 160: the march as a
  chase — driving 8ths, saw, non-stop bass, 3+3+2 fifth stabs, metallic 16ths, ALARM motif; fortaleza_malvada).
  `boss_generic` (the borrowed tune) is OUT of the repo (`FlappyMonster_originals/music/placeholders/`); ids boss /
  boss_nes / boss_generic are aliases of `evil_ship_boss`, which is also `BossZones.DEFAULT_MUSIC`.

- SUMMITS (3.55.0, `worlds_nes.py`, all new, intro + loop; verified by numbers only): `nieve_1` "Cumbres de cristal"
  (F major, 148: the melody on the MUSIC BOX an octave up over a soft pulse, half-note bass, 8th "snowflake" chord
  notes, sleigh bells, brushed snare; island motif = falling bells), `nieve_2` "Ventisca" (D natural minor, 156: pulse
  lead with bell sparkles on long notes, 16th wind arpeggio, 8th bass, backbeat — fabrica_criogenica, torre_viento),
  `nieve_bonus` (nieve_1 at 166 + percussion solo; lago_de_cristal), and the new `snowball_boss` "La Gran Bola" (F
  minor, 168, `boss=True`: hopping mocking tune, bass ROLLING in 16ths, rolling toms, sleigh bells, bell doubling). The
  Winter Fallympics CHRISTMAS MOTIF is a sample used SPARINGLY (user: "without abusing"): once per loop, the first 4
  bars of phrase B over its own harmony — nieve_1/bonus in F (IV IV V V) and the boss a minor third up (♭VI ♭VI ♭VII
  ♭VII of F minor); nieve_2 has none (`wmotif(up)`, `MOTIF_THEMES`). The old `snowball_boss` (the Winter Fallympics
  arrangement, winter_nes.py) is outside the repo (`placeholders/snowball_boss_winter_nes.ogg`). Only the two
  `mirror_boss` tracks still carry a borrowed tune.

- SUMMITS v2 (3.56.0): the user found nieve_1/2 (hence the bonus and the boss) "very much like pradera_1/2" — v1 reused
  the meadow's rhythmic mould (dotted 3+3+2 hits, the same B phrase shape) — and asked for a SECOND Winter Fallympics
  sample: the phrase of 1:48-2:08 (Smooth Synth, bars 85-92; `W148` + `W148_END`), the "calm part that loses no energy"
  and BRIDGE to the final chorus. Melodies rewritten with the samples' own vocabulary (three rising 8ths + an offbeat
  quarter, 2-2-2-4 · 2-2-4→; quarter-note leaps like the motif) so own tune and samples are one family; phrases as
  text (`P` / `PH`: "0:Bb4/2 2:C5/2"). Form of nieve_1 and the boss: intro · A · A' · B (bridge = the 1:48 sample:
  its bars 1-4 and its repeated-note build 7-8, two own bars between) · C (chorus = the Christmas motif + answer + la
  llamada; `song()` optional `pc, cc`, tag 'C') · A''. nieve_2: no chorus; its bridge quotes only the first two bars of
  1:48 over the relative minor. Boss: both samples a minor third up (A♭ = relative of F minor). Each sample once per
  loop. `SAMPLE_BARS` = bars excluded from the chord-tone check. Lesson: a new island must not reuse another island's
  rhythmic template — measure attack-position overlap of phrase A against the other themes (now 33-35 % vs pradera).

- 3.57.0 (verified by numbers only): (1) `snowball_boss` phrase A remade — v2 had nieve_1's rhythm bar by bar in minor
  ("not convinced; more distinct from nieve_1, built from the established samples"): its riff is now the 1:48 phrase's
  closing cell (three repeated notes + a leap, `W148_END`), answered by a stepwise descent like the motif's 2nd bar, and
  the motif's octave leap ends the phrase; bridge and chorus unchanged. (2) `gummy_king_boss` REMADE to be regal and
  not meadow-like (v1: G major, hopping bass, offbeat plucks, bird trill): B♭ major, 148, trumpet fanfare ON the beat
  with a "ta-ta taa" call, horns an octave below, held chords, march bass (root/fifth in quarters), military snare
  with drags, timpani, bugle call as its motif; B = a court dance in G minor, baroque stepwise sequence over a 16th
  harpsichord (Alberti). (3) STEMS: `python tools/music/worlds_nes.py <track> --capas` writes every layer as WAV to
  `FlappyMonster_pruebas/musica/<track>_capas/` (each layer gets the master's per-sample gain, so they sum EXACTLY to
  the track; `STEM_NAMES`). Made for pradera_1 because the user hears "little bell-like sounds every 2 beats" in the
  meadow, coast, fortress and summits tracks and wants to point at the layer before anything is changed — WAITING for
  them to say which (candidates: the offbeat chord plucks, the island motif on long tails, the melody echo).

- ACCENTS PER PLACE (3.58.0): with the stems the user identified the `trino_adorno` layer: nearly every level and boss
  theme had "a few high pulse notes in 16ths in the same slot" (the meadow trill adapted), and since the meadow is heard
  first, everything sounded like a meadow remix. The decorative accent stays (same slot: where the melody rests, and in
  the intro) but each is now its own thing — other timbre, rhythm, register, often UNPITCHED (noise channel `fx`,
  helper `swell`): pradera_1/bonus the bird trill (ONLY there); pradera_2 horse hooves (clip-clop); costa_1/bonus a
  WAVE breaking (noise swell); costa_2 bubbles; fortaleza_1/bonus a LOW horn answer (fifth → root) + snare roll;
  fortaleza_2 steam + two unpitched anvil hits; nieve_1/bonus a sleigh shake + ONE ringing bell; nieve_2 a wind gust;
  snowball_boss rolling toms + a low two-note "laugh"; gummy_king_boss a growing timpani roll + cymbal swell;
  evil_ship_boss a low wailing SIREN (one note, ±2 semitones). Stem name: `acento_del_sitio`. Rule for new themes:
  never reuse another place's accent; give each its own sound.

- CAVES (3.59.0, `worlds_nes.py`, intro + loop; verified by numbers only): `cuevas_1` "Ecos de cristal" (D DORIAN —
  B natural, the G major chord —, 104 BPM half time: melody on the music box with a sample-domain cave ECHO, long notes
  with gaps for the echo, pad, whole-note bass, deep kick + one clack, no hats; accent = two falling DRIPS, every other
  bar; cavernas_cristal, nivel01), `cuevas_2` "Laberinto sumergido" (A minor, 92: hollow flute voice with echo moving
  by step, harp 8ths, almost no drums; accent = a SONAR ping and its fainter repeat; laberinto_submarino),
  `cuevas_bonus` (cuevas_1 at 132 + percussion solo; cripta_del_silencio). `cuevas_oscuras` (dark levels) stays.
  Also: the accents of the MEADOW and COAST tracks were "very loud" → 5 dB quieter (fortress and snow were fine).

- VOLCANO (3.60.0, `worlds_nes.py`, intro + loop; verified by numbers only): `volcan_1` "Sendero de ceniza" (E
  PHRYGIAN — F natural, the F major chord —, 164: melody in SNAPS, a 16th then a dotted 8th (attacks 0-1 · 4-5 · 8-9 ·
  12; two earlier rhythms were dropped for sharing 71 % of attack positions with nieve_1 / 58 % with pradera_1), on a harsh
  N163 wave with horns below; 16th tremolo fifths, 8th bass, double kick; accent = ERUPTION: a deep boom + a noise
  swell), `volcan_2` "Lluvia de fuego" (A phrygian — B♭ —, 172: whip-like 16th phrygian runs ending on a long note,
  bass and kick GALLOPING, held fifths; accent = a fireball falling and bursting; the auto-scroll level), `volcan_bonus`
  (volcan_1 at 178 + percussion solo; cantera_real). With this every island has its set; all pending slots are filled
  except `victory`; the only borrowed tune left is in `mirror_boss` / `mirror_boss_inst`.

- VOLCANO v2 (3.60.1): the user had `volcan_1` (and so the bonus) remade completely and the volcano ACCENTS made
  melodic (the noise eruption / fireball "didn't sit well"). volcan_1 is now a singable heroic tune: quarter, two 16ths
  and the long note pushed an 8th early (taa ta-ta-TAAA), 2-bar phrases that climb and answer; E minor with F natural
  (♭II) mid-phrase and at the cadence; B opens to the relative major; lead = warm N163 brass (was a harsh wave) with
  horns below; tremolo fifths, 8th bass and double kick stay. Accents = a plucked figure (`I_GTR`): volcan_1/bonus a
  flourish (fifth, its upper scale neighbour, fifth → root); volcan_2 the chord climbing in 8ths. The snap-rhythm
  version (16th + dotted 8th) is gone.

- 3.60.2: the user wants ALL accents MELODIC — the unpitched ones "didn't sit well" (the volcano set is now approved).
  Changed: costa_1/bonus the marimba answering SYNCOPATED (steps 9 · 11-12 · 14; not a run, not a wave), nieve_2 three
  bells falling, one every three 16ths (not a wind gust), fortaleza_2 a clock chime, fifth-third twice (not steam +
  anvil), gummy_king_boss a trumpet answer climbing the chord in dotted rhythm + one timpani hit (not a timpani roll +
  cymbal swell). Rule: an accent is a short pitched figure in the track's own instrument, with its own rhythm — never
  noise only, never the meadow trill. Left to do: the Mirror boss theme and the `victory` jingle.

- `victory` (3.62.0, `worlds_nes.py victory`; verified by numbers only): the results-screen music, the LAST empty slot.
  Intro = a FANFARE that plays once (the whole "llamada" G-C-E-G on trumpet with timpani on every note, cymbal, a roll
  into the cadence; 7.3 s) + a light celebration LOOP for as long as the screen lasts (C major, 132: trumpet + octave,
  bass walking through the chord, claps on 2 and 4, tambourine, accent "ta-da"; 58 s; the borrowed track it replaces
  was 85 s and simply ended). `song()` themes may now give the intro its own melody and chords (`pi`, `ci`).
  **THE SOUNDTRACK IS COMPLETE (2026-10-03)**: every island has `_1`, `_2`, bonus; every boss its own theme; map,
  menus, results. Nothing pending in `index.json`; no borrowed tune ships except the two samples the user asked for
  (Tentacle Tantrum cells in the Crab Tantrums, Winter Fallympics motif + 1:48 phrase in the snow set and the icy
  crab, the old level tune's 8 bars in the final boss). Retired audio lives in `FlappyMonster_originals/music/placeholders/`.

- 3.66.2 (accents of `evil_ship_boss` and `snowball_boss`): they were "very loud, as if they were the main melody" and
  out of harmony — a wailing siren (±2 semitones of vibrato) and a low "laugh" with a pitch drop. Now both are a quiet
  ACCOMPANIMENT made only of CHORD TONES, no bends (`I_SOFTACC`): the ship alternates fifth and root in 8ths; the
  snowball has three chord notes stepping down (its tom roll halved). Level −15 / −14 dB vs the lead (≈1 % of the
  energy, was 6 %). Rule: an accent is never louder than a backing layer and never leaves the chord.

- `flappy` "Aleteo" (3.97.0, `worlds_nes.py flappy`, theme `aleteo`, arrangement `cielo`, intro + loop; verified by
  numbers only, waiting for the user's verdict): the Flappy mode's OWN track — until now it played `pradera_1`
  (`Music.DEFAULT`). D major (no island uses it), 150 BPM, 36 bars (57.6 s; loop 51.2 s). The idea is the FLAP: the
  monster climbs in little hops (a rest on beat 1 = the push, two offbeat 16ths and the note that lands: ta-ta-TA)
  and glides down by step (gravity), in 2-bar phrases; bar 8 of A' is the 3+3+2. Thin 12.5 % pulse lead with a small
  upward scoop on attack (`I_SKY`), bass root-octave-fifth-octave in 8ths (half notes in B), third + fifth "pushes" on
  the 4th and 7th 16th of every half bar, kick 1 · 3 · 3-and-a (step 11), 16th hats. Dark turn: G MINOR (iv) in bar
  6 of B. Accent (own, melodic, chord tones only): the HOP — root + its octave, fifth + its octave in 16ths. "La
  llamada" in D closes B (A-D-F#-A). Measured: 55 % of melody notes off the beat, lead 17 % of the energy; phrase A's
  attack positions overlap pradera_1 49 % / pradera_2 55 % (between existing themes it is 50-100 %).

- **LONGER TRACKS, NO LLAMADA (3.98.0, `worlds_nes.py`; verified by numbers only).** The user: most level themes
  (and `evil_ship_boss`, `snowball_boss`) don't reach a minute and get repetitive and tiring; and the motif at 0:38-0:40
  of `pradera_2_loop` — LA LLAMADA closing phrase B, in nearly every song with the same rhythm — "fits in some songs,
  but forcing almost ALL melodies to contain it is too much". (1) La llamada was removed from every `worlds_nes.py`
  track except `victory`; each B now closes with its own cadence (bar 8 of B; for nieve_1 / the snowball, bar 8 of the
  chorus C). It stays in the map, the films, the Mirror boss and the victory fanfare; the crab themes still close
  their coda with it (untouched: approved tracks). (2) Every track (the 18 island tracks, the three island bosses and
  `flappy`; not `victory`) got the long form: intro · A · A' · B · [C] · **D** · **E** · A'' · B' · [solo] · A'''
  (64 bars; 56-60 where B/C carry a borrowed sample, which still sounds once per loop). D = DEVELOPMENT, new 8 bars per
  theme built from A's rhythm and contour in another key area (relative minor / major, IV), ending on the chord that
  opens E; E = BREATHER, new 8 bars of long notes in B's arrangement, bass in half notes, kick on 1 + loose hats (caves
  and the reef keep their own sparse drums), a snare that comes back in bar 7 and a roll in bar 8 → crash into A''.
  A'' and B' add a COUNTER-MELODY (N163 pad wave, one chord tone per half bar between A3 and A4, nearest to the last,
  moves if it repeated three times, thirds filled with a scale passing tone; stem `contracanto`), A''' also doubles the
  melody an octave up where the arrangement doesn't already. All new long notes are chord tones and all notes are in
  the scale (checked). Lengths now 92-177 s (were 45-84). Section loudness vs A: E −0.1 to −2.2 dB, A''/B' +0.4 to
  +0.9, A''' +0.5 to +1.4. Melody off-beat share fell to ~40-45 % in the busy tracks (E is long notes on the beat).
  Waiting for the user's verdict on each D and E.

- **3.99.0 — the user's verdict on 3.98.0 and what changed (`worlds_nes.py`; verified by numbers only).** (1) "Bring la
  llamada back where it was: I've heard it so long that it's odd without it" → restored exactly as in 3.97.0 (bar 8 of B;
  nieve_1 / snowball: bar 8 of the chorus); the guide's rule is back. (2) "Make each extension original, not like the
  others: they follow the same logic and flow" → no more shared D·E·A''·B'·A''' recipe: `FORMS` gives each theme its
  own continuation after A·A'·B[·C], from new material (`DEV` D/E where they fit + `EXTRA`) and per-section devices
  (`var`: `cm` counter-melody, `dbl` octave, `thin` breakdown, `stop` stop-time, `swap` melody to another instrument
  while the voice sings the counter-melody, `dial` the accent answers every bar, a transposition):
  pradera_1 new 3+3+2 CHORUS · DIALOGUE with the bird (thin) · chorus + cm · PIVOT bar · A a tone UP (A major) + octave
  · TURN bar back to G; pradera_2 D (A minor) · A stop-time on the gallop · B + cm · A + octave; costa_1 a steel-drum
  SOLO · A on MARIMBA (the steel sings the counter-melody) · B + cm · A + octave; costa_2 E breather (thin) · A + cm;
  fortaleza_1 the DRILL (repeated march notes, stop-time) · D · B + cm · A + cm; fortaleza_2 the MACHINE alone (4,
  thin) · D · A + cm · A + octave; nieve_1 D · A thin (music box and bells) · A + cm; nieve_2 the STORM (16th gusts)
  · D · A stop-time · A + octave; cuevas_1 E · A thin · B + cm · A; cuevas_2 D · A on a fading BELL (swap) · A + cm;
  volcan_1 D · E thin (ends on ♭II) · A + cm · A; volcan_2 the LAVA SOLO (boiling arpeggios) · D · B + cm · A + cm;
  snowball D · A stop-time · A + cm; evil_ship the ALARM alone (4, thin) · D · A + cm · B + cm · A; gummy_king D · E
  (court dance) · PIVOT · A a tone UP (C major) + cm · TURN; flappy D · GLIDE (4, thin) · A + cm · A + octave.
  Loops now 84-138 s. (3) Transitions: entering every new section, a held note that reaches the end of the bar is cut
  at the 15th 16th and two scale 16ths lead into the section's first note (`song.linked`; in the key of the bar
  where they sound); key changes have a pivot bar (the new key's dominant) and a turn bar (home dominant) before the
  loop; the accent is silent in linked, stop-time and swap bars. (4) BONUS: back to the old length (intro · A · A' · B ·
  SOLO · A'', 40-bar loop, 59-80 s; "the bonus zones last a bit over a minute and the solo was the special part —
  now it's never heard") and each is an ORIGINAL bonus tune of its world (`BONUS`), closing B with la llamada:
  pradera "Carrera" (A major 152, two repeated 16ths and the note that leaps), costa "Regata" (C major 138 with a B♭
  in B, a rowing ta · ta-ta · TAA), fortaleza "Asalto" (A minor 156, three repeated hits and the falling note; dotted
  answer), nieve "Descenso" (G major 166, a ski run of two falling 16ths + long note, and the JUMP: three offbeat
  notes), cuevas "Estampida" (E dorian 132, note + long anticipated note), volcan "Erupción" (D phrygian 178, octave
  leap, dotted 8th and its upper neighbour). A DIFFERENT PERCUSSION SOLO per world (`solo_bar(style=)`; the old one,
  the same everywhere, stays only in the meadow): costa congas + 3-2 clave + marimba + timbales and cowbell; fortaleza
  military snare rudiments with flams, orchestral timpani, anvils, a closed buzz roll; nieve sleigh bells, timpani,
  falling and rising bells; cuevas deep drums with echo, wood clacks, drips, a quickening heartbeat; volcan double
  kick, falling tom rolls, blast beat, eruption hits. Pitched solo notes are tonic-chord tones (stem `solo_afinado`).
  Phrase-A attack overlap with the world's siblings: 27-67 %.

- **3.99.1 — repair of 3.98/3.99, track by track with the user's ears (`worlds_nes.py`; audits `revisar.py`, A/B
  previews `previas_ab.py`).** The user: some extensions sounded forced, harmonically wrong or dissonant; some loop
  endings broke. Root causes found: (code) the automatic two-16th PICKUP before every new section (a formula, and it
  silenced the accent in that bar) — removed; 1-bar pivot / turn bars counted as section starts (a crash on the
  dominant bar, no fill into the loop); the counter-melody chose chord tones ignoring the melody, its passing notes
  made m2 / tritones with the chord, and in 'swap' the voice sang it in the melody's register (costa_1 A4 vs B♭4).
  (composition) the D "developments" were the theme's head replayed in another key — the user heard gummy_king's as
  "a remix that sounds bad"; the key changes of pradera_1 (G → E major pivot → A) and gummy_king (→ C) made the seam
  sound broken; a few new melody notes were unprepared 7ths (pradera_1 chorus bar 2: B5 over C). Repairs: no key
  changes; D removed in every track that had one (pradera_2 also because the meadow in minor was already rejected);
  `cmx` = counter-melody whose passing notes don't clash, under the melody in 'swap'; pradera_1 chorus bar 2 → C6 G5 E5 ·
  G5 A5; flappy's glide, cuevas_1's and costa_2's breathers end descending into A; bonus notes fixed (pradera G#→E on
  beat 3 over A, cuevas C#→B over D). Forms now (after A · A' · B [· C]): pradera_1 chorus · dialogue with the bird ·
  chorus + cm · A + octave; pradera_2 A stop-time · B + cm · A + octave; costa_1 steel solo · A on marimba · B + cm · A +
  octave; costa_2 breather · A + cm; fortaleza_1 drill · B + cm · A + cm; fortaleza_2 machine alone · A + cm · A + octave;
  nieve_1 A without drums · A + cm; nieve_2 storm · A stop-time · A + octave; cuevas_1 breather · A without drums · B +
  cm · A; volcan_1 breather · A + cm · A; snowball A stop-time · A + cm; evil_ship alarm alone · A' + cm · B + cm · A';
  gummy_king A + cm · court dance · A; flappy glide · A + cm · A + octave. APPROVED by the user after listening (A/B
  previews): all of these and the pradera / cuevas / volcan bonus. Adjusted afterwards: fortaleza / nieve / costa bonus tunes, the nieve solo, volcan_2's lava solo, cuevas_2's
  sonar accent (see 3.99.2).

- **3.99.2 (user's requests after listening; all approved from A/B previews).** fortaleza_bonus "Asalto": the repeated
  notes an octave higher (the saw, an octave down, played them as a muddy A3) and with more contour (E-E-E → A · C-C-C
  → A); B no longer goes through C major (F · G · Am · E). nieve_bonus "Descenso": no C over B minor in B; its SOLO's
  bells were "small melodic fragments, very loud, combining oddly" → ONE phrase (falling in quarters in bars 3-4,
  rising softly in bar 7, one bell at the end), two octaves lower, 5 dB quieter (`I_BELL_SOLO`, `perc` −8 in the snow
  mix). costa_bonus "Regata": no B♭ (B bar 7 went B♭ → G, two different B's in a row: now Dm → G); A bar 3 returns to C
  by step. volcan_2: the lava solo ("good idea, odd progression and development") is now two phrases — the boiling
  arpeggio over Am · B♭ · Am · Gm, then the same boiling RISING F · Gm · B♭ to C, which leads into B (was Am B♭ Am Gm F
  Gm B♭ B♭). cuevas_2 (old, not part of the extensions): the SONAR accent "too loud, breaks the calm" — was the fifth in
  octaves 6-7 on a thin pulse; now a soft round note in the middle register that fades slowly, with its echo, 5 dB
  lower (`I_SONAR`). mirror_chase: no longer carries the boss fury's "part 2" (the second half of its riff: C#-E, B-D,
  the hammered mirror, the ending) — its second half is the riff over F#m · D · E and the mirror motif slowly; and the
  loop no longer ends with the intro's BUILD (U2): from the last A straight back to the first, tail folded. mirror_boss:
  the user tried a rewritten fury part 2 and preferred the ORIGINAL; only the ending changed: the 4-bar FALL was the
  intro again ("the song must end as a loop") → a 4-bar CLOSE with the theme (F#m · D · E · C#, long falling notes,
  E# → F# into A), arranged like A'.

## Crab Tantrum (the three Mega Crabby themes)

- **CRAB TANTRUM REMADE (3.53.0, `tools/music/crab_tantrum.py`; verified by numbers only; WAITING for the user's
  approval — then the Gloomy and Icy variants are built FROM it)**: `crab_tantrum_normal` is now an original
  composition, the FOUNDATION of the three Mega Crabby themes; the old note-for-note arrangement is outside the repo
  (`placeholders/crab_tantrum_normal_tentacle_nes.ogg`; `tentacle_nes.py` now writes there; icy/gloomy still import it
  until they are remade). From Tentacle Tantrum only SAMPLES: (1) the riff CELL (long tonic, tonic, up a 4th, down to
  the 3rd; rhythm 6-2-2-4) opening bars 1/3 of phrase A (and, varied, 5) and played by the BASS in the bridge, (2) the
  3+3+2 tresillo in bass and kick, (3) the chorus gesture (long note + lower neighbour) once per B phrase, (4) the
  finale's syncopated repeated notes (6-4-4-4) over rising chords in the coda. Everything else is new. HARMONY = D
  NATURAL minor only (v2, 3.53.1): v1 cadenced on A major (C#) next to C-natural chords and its chorus was F–C–Dm–B♭
  (happy) — the user liked the theme and the samples but in the non-sample parts "the melody didn't quite fit the other
  instruments, harmony a bit odd" (the pradera_2 lesson again: no bright major section inside an aggressive minor
  arrangement, no leading tone mixed with ♭VII). v2 (all natural minor, new chorus progression i–♭VI–♭VII–i · iv–♭VI–♭VII
  with a new melody) was "weirder than before". v3 (3.53.2): no cadences and no new progression at all — the non-sample
  parts use the riff's OWN language: tonic + the ♭VI–♭VII turn, melody in D minor PENTATONIC (the cell's notes, 89 %);
  A = Dm | Dm B♭ | Dm | Dm C | B♭ | B♭ C | Dm | B♭ C; chorus = the chorus gesture in a descending sequence, two bars
  per chord (Dm · C · B♭ · C). Only bars 7-8 of A and the chorus have ever been changed; the rest was approved.
  v3 verdict: "better, but it doesn't fully fit the character, and going from the good parts into these is odd". v4
  (3.53.3): (a) A closes with the riff itself — bar 7 = the cell, bar 8 = the riff's TAIL (tonic, tonic, ♭VI, ♭VII; one
  more sample; a third chord in a bar = its last quarter, `Q4`); (b) the chorus is no longer sung in long notes: a WAR
  CHANT (short repeated notes on the 3+3+2, then a fall in the cell's rhythm; Dm Dm B♭ C ×2) and it KEEPS A's half-time
  tresillo groove with more toms (it used to switch to four-on-the-floor + 8th bass: the odd transition). Lesson: for
  this character, sections differ by intensity and register, not by groove or by turning lyrical.
  COAST link: D minor = relative of costa_1's F major, the coast's marimba plays the tresillo, 16th shaker,
  ends with "la llamada". Character (user): powerful, TRIBAL, aggressive — tom ostinato, deep kick, clearly drawn bass
  (triangle + a pulse an octave up), VRC6 saw + pulse lead. 180 BPM (felt at 90); intro 4 (drums; own file) · A · A' ·
  B · B' · tribal BRIDGE · A'' · CODA = 56-bar loop (74.7 s); drums 46 % of the energy, bass 23 %, lead 20 %.
  PLAN for the variants (user): Gloomy = slower, cave-like, with the spider "legs" (constant 16ths in groups of 8,
  12.5 % pulse, pauses at phrase ends — `docs/audio/music-guide.md` §7); Icy = keeps and develops the
  Christmas/music-box motif of Winter Fallympics on this foundation. Reinterpretations, never copies; the three must
  clearly be the same Mega Crabby identity. NOTE: `GN.export(name, y, intro)` DELETES the old single `<name>.ogg`.

- **CRAB TANTRUM: the user APPROVED the main theme (3.53.3 = definitive) and the two variants were built from it
  (3.54.0, `crab_tantrum.py [normal gloomy icy]`, `build(style)`; the normal render is bit-identical to the approved
  one; verified by numbers only).** Same song for the three (cell, tail, war chant, bridge, coda, D minor), other
  atmosphere. GLOOMY (`crab_tantrum_gloomy`, 144 BPM, −11 LUFS): hollow N163 voice with cave echo, triangle bass only,
  no stabs/marimba/doubling, dry drums (deep tresillo kick, short-noise claw clack on 3, far toms) and the spider LEGS
  (`docs/audio/music-guide.md` §7; `GN.LEG8/LEG6/I_LEG`): non-stop 16ths in groups of 8, 12.5 % pulse, chord's minor pentatonic +
  blue note, foreground when the melody rests / background (×0.4) under it, 6-against-8 second pattern from the
  chorus on, octave jump every 4th bar, and the PAUSE at each phrase end (chromatic run down, then the last beat silent
  except the melody = the riff's tail; crash on re-entry). ICY (`crab_tantrum_icy`, 180): the Winter Fallympics
  CHRISTMAS / music-box MOTIF (`MOTIF`, 4 bars over B♭ B♭ C C) as the second idea, only where ITS harmony is — which
  here is the riff's own ♭VI–♭VII turn resolving to D minor: the intro (music box alone + sleigh bells), the first
  half of both choruses (1st: box alone over the band, answered by a NEW phrase built on its octave leap `DEV`; 2nd:
  the voice sings it too and the war chant finishes) and the first half of the bridge (drums empty out). Ice palette:
  smooth N163 voice doubled by the music box an octave up, ice chimes on the tresillo (where the marimba was), sleigh
  bells, 16th shimmer. The old arrangements (tentacle_winter / tentacle_gloomy) are outside the repo
  (`placeholders/crab_tantrum_icy_tentacle_winter.ogg`, `..._gloomy_tentacle_gloomy_{intro,loop}.ogg`); their
  generators write there. Older notes in this file about tentacle_nes / tentacle_winter / gloomy_nes `jefe` describe
  those RETIRED arrangements.

- Crab Tantrum TEMPO (3.54.1): the user approved `crab_tantrum_gloomy` as is (144, half-time) but found normal and icy
  "too slow" in game: at 180 with the snare on beat 3 they FELT at 90. Now both are 200 BPM in FULL time (`fast`): snare
  on 2 and 4 with ghost 16ths, tresillo kick + extra kicks, 16th hats, crash every 4 bars in A, backbeat in the second
  half of the bridge; notes, bass and mix unchanged (loop 67.2 s). The gloomy render is bit-identical. Lesson: for a
  boss, judge tempo by where the SNARE falls, not by the BPM number. 200 was "a bit too much" → 3.54.2: the same full-time
  groove at 172 BPM (loop 78.1 s), the middle point the user asked for. 172 was "very slow" → 3.54.3: 186 BPM (loop 72.3 s). Tried so far, full
  time: 200 too fast, 172 too slow.

- `crab_tantrum_icy` v2 (3.65.1; user: "it has the music-box motif; the other, more important sample is missing: 1:48-2:08").
  The whole 1:48 PHRASE of Winter Fallympics (its bars 85-92, an octave up; `PH_148`) is now section B — the calm-but-
  driving BRIDGE, over the relative minor's chords (Dm · Gm F · B♭ · C · Dm · C · Gm · C), lighter arrangement (`calm`:
  no stabs or toms, tresillo kick, soft backbeat, sleigh bells, shimmer) — and its closing figure (three repeated notes
  + a leap, twice) leads into the motif chorus, which starts on B♭: the same order as in the song both come from. Form:
  intro (motif, music box alone) · A · A' · B (1:48 phrase) · B' (CHORUS: the motif sung + the war chant) · the base
  theme's tribal bridge · A'' · coda. The motif now sounds twice, not four times (no motif in B or the bridge).

- **`crab_tantrum_icy` v3 = a NEW COMPOSITION (3.66.0, `tools/music/crab_icy.py`; verified by numbers only; waiting for
  the user's verdict; its video is NOT re-rendered until then).** v1 put the Winter motif into the crab theme in four
  places and v2 added the whole 1:48 phrase: "you have basically copied and pasted the original melodies" — the user
  wants what the final boss does: motifs as MATERIAL to reinterpret and develop; it may be longer, with more sections
  and new melodies, and sound quite different from the other two crab themes as long as something of the Tentacle
  Tantrum motif is recognisable. Now NO bar is copied from winter (measured: 0 of 71 melody bars share rhythm +
  intervals with a bar of the 1:48 phrase or the motif). From TENTACLE TANTRUM: the riff CELL (bars 3 and 7 of the
  theme, the end of the chorus, the bass in the breather; 6 bars) and the 3+3+2. From WINTER, three IDEAS: (a) the
  motif's OCTAVE LEAP + stepwise descent → theme A starts with the cell's rhythm but THAT contour; the CHORUS is the
  contour in minor, from the 5th degree, in the crab's 3+3+2 rhythm instead of even quarters, in sequence; the
  BREATHER sings it on the music box in long values and continues on its own; (b) the 1:48 gesture (three 8ths + an
  offbeat long note) → section B INVERTS it (the 8ths fall) over a new progression; once upright in the theme (bar 4);
  (c) its closing figure (three repeated notes + a leap) on other degrees, closing B and the breather. And they MEET:
  in the third pass of the theme the music box sings a new long-note counter-melody above the crab's tune. D natural
  minor; chorus i–♭VI–III–♭VII (F major, winter's key, as III). Form: intro 4 (music box alone) · A · A' · B (thaw,
  lighter) · C (chorus) · K (breather: music box, the bass brings the cell, drums return) · A'' (+ counterpoint) · B ·
  C' (full) · coda 4 = 68-bar loop (87.7 s). Section dynamics drawn (`DYN`). `crab_tantrum.py icy` no longer generates
  it (it only does normal and gloomy).

- `crab_tantrum_icy` 3.72.0 (user's verdict on v3: the theme is GOOD; only "make the 1:48 phrase and the music-box /
  Christmas motif sound more like the real reference, recognizable, without changing anything else"): section B (both
  passes) is the 1:48 phrase of Winter Fallympics as is (bars 85-92; chords Dm · Gm F · B♭ · C · Dm · C · Gm · C) instead
  of its inverted gesture (`T_B_OLD` kept), and the Christmas motif is literal on the music box (`MOTIF`, quarter notes
  over B♭ B♭ C C) in the intro and in the first 4 bars of the breather K. Theme A, chorus, counterpoint, arrangement,
  form and mix untouched. Same lesson as Verity: a motif the user calls a reference must be QUOTED somewhere, even in
  a piece that otherwise develops it. Loop times: B 0:21 / 1:02, breather 0:41. OST video not re-rendered.
  3.72.1: that was TOO literal ("practically a copy/paste; v3's transitions and inclusion were more natural; the point
  was a bit more recognizable, not literally the same"). MIDDLE GROUND, v3's harmony and form restored: section B keeps
  the 1:48 phrase's FINGERPRINT — its rhythm (three 8ths + an offbeat long note) and the contour of its head (up the
  chord to the octave), UPRIGHT (v3 inverted it) — but in G minor, continued in sequence over v3's progression, not
  its notes; the Christmas motif = its FIRST BAR as is (quarter notes: octave leap + descent) in the intro and opening
  the breather, then it goes its own way. Literal bars vs winter: 2 of 72 (that motif bar, twice). THE SCALE for this
  user: inverted / half-speed = not recognizable; whole phrase literal = copy-paste; RIGHT = the motif's rhythm and
  head contour (or one literal bar) leading into own material. (Verity's hook is the exception: the user asked for
  that one literal.)
  3.72.2: THE USER WENT BACK TO v3 (3.66.0) — audio, .mid and `crab_icy.py` restored exactly; v3 is the definitive
  `crab_tantrum_icy`. Don't touch its winter references again unless asked. Archived outside the repo:
  `FlappyMonster_originals/music/versiones/crab_tantrum_icy_v3/` (the restored one) and
  `.../crab_tantrum_icy_3.72.1_intermedia/` (the middle-ground attempt, with its generator).

## The final boss theme and the mix pass

- **MIRROR BOSS = the FINAL BOSS theme (3.61.0, `tools/music/mirror_boss.py`, id `mirror_boss`, intro + loop; verified
  by numbers only; waiting for the user's verdict).** Brief: the ultimate confrontation, unlike anything before, epic,
  layered, with quiet bridges (like winter's 1:48) and escalation to a climax that culminates the soundtrack; its own
  instruments, motifs, harmony, structure. What sets it apart: 12/8 METER (everything else is 4/4 in 16ths; `PH` here
  counts 8ths, 12 per bar, ♩. = 150); F# HARMONIC minor (dominant C# with E#, Neapolitan G) and an F# MAJOR climax; the
  MIRROR MOTIF = the game's "llamada" (5-1-3-5 rising) with its intervals INVERTED → C#-G#-E#-C# falling = the dominant
  chord (the boss is your reflection); it closes the theme's first half, opens the intro alone and climbs in the
  build-up; MIRROR COUNTERPOINT: in the last pass of the theme its diatonic inversion sounds at the same time
  (`invert`, stem 'mirror'); in the climax the real llamada finally answers, rising, in major, with choir + bells +
  octaves. FORM: intro 4 (dominant pedal, timpani, the motif slowly) · A 8 · A' 8 (more layers) · B 8 (development:
  hemiola sequence, Neapolitan, the motif) · C 8 (CALM BRIDGE in the relative major: soft voice + music box, 8th
  arpeggio, no snare) · D 4 (BUILD on the dominant: growing roll, noise riser) · A'' 8 (theme + its mirror + double
  kick) · E 8 (CLIMAX; last 2 bars back to the dominant) = 52-bar loop (83.2 s). DYNAMICS are drawn per section
  (`DYN`, dB: per-stem levelling alone left the bridge LOUDER than the theme): measured vs A — intro −4.4, A' +1.3,
  B +1.3, bridge −3.5, build −1.6, A'' +4.0, climax +4.1. The old `mirror_boss` / `mirror_boss_inst` (tentacle_chip) are
  outside the repo; `mirror_boss_inst` is now an alias. No borrowed tune is left in the game. Pending: `victory`.
  3.61.1 (user's request): a SAMPLE of the game's OLD level music (level.ogg 0:40-1:01 = its bars 25-28 and the ending
  33-36; the tune that was classic → pradera_1 → fortaleza_1 and then left the repo) as a new section F, "the hero's
  theme", between A'' and the climax: it was C minor (Fm · G · Cm | Fm · G · A♭ · B♭); a tritone up it lands on Bm · C# ·
  F#m | Bm · C# · D · E = this theme's own chords; its 3+3+2 rhythms become three quarter notes (the hemiola bar 7
  already uses); and its ♭VI–♭VII ending (D–E under A-G#-A-B rising) resolves into the F# MAJOR climax where the
  llamada answers. Loop = 60 bars (96 s); sections vs A: F +3.6 dB, climax +4.7. So the game DOES quote that tune
  here, as a sample (8 bars).

- 3.63.0: (1) FINAL BOSS v2 — after playing it the user found it "melancholically epic" and wanted AGGRESSIVELY epic,
  above all after the level sample: shorter punchier notes, more rhythmic drive, urgency (the quiet parts and the
  atmosphere are right). Changes: 158 (was 150); in every loud section the theme GALLOPS (each dotted quarter split
  long-short, the short one repeating the note: `GALLOP`), short notes are cut earlier, the doubling pulse TREMOLOS in
  8ths over long notes, the kick gallops; new section G "FURY" after the hero's theme (staccato 8th riff, repeated note
  + leap, F#m with the Neapolitan, the mirror motif HAMMERED three times per note, unison 8th bass, continuous double
  kick); the CLIMAX is no longer F# major with the llamada in long notes (triumphant, sweet) but minor with FIFTHS (no
  thirds): the llamada hammered (C#×3 F#×3 A×3 C#) and galloping phrases over i–♭VI–♭VII–i, ending with the mirror motif
  in blows on the dominant. Loop 68 bars (103.3 s); sections vs A: hero +2.7, fury +4.2, climax +5.0 dB.
  (2) OST LEVELS: `tools/music/levels.py` measures each track's LUFS and writes its catalog `volume` so everything is
  equally loud IN GAME (file loudness + volume): levels and map −14.5 effective LUFS, calm tracks −15.3, bosses −13,
  final boss −12.5, results −15, menus −15.5. Before, volumes were set for the borrowed tracks and the new bosses came
  out ~3.5 dB above the levels. RE-RUN it whenever a track is added or regenerated.

- 3.63.2 (after the user played it): (1) the background glow no longer showed at night — LÖVE's 'subtract' blend
  does NOT touch destination alpha, so nothing was being marked; `Sky` now builds a "hole" image per glowing layer
  (alpha 0 on glow, 1 elsewhere) and writes it with colour mask alpha-only + blend 'replace' (verified: pixels marked,
  streams bright, clipped by the boss walls). (2) Volcano blocks kept the GREY light edge the game draws on exposed
  faces: basalt/ash edges (and editor colours) now use the rock's and the ash's own light tones. (3) FINAL BOSS form:
  the fury was 8 bars and after the climax the loop jumped STRAIGHT to theme A ("it ends before the fury finishes
  developing; odd loop from the most intense to the calm start") → fury is 16 bars (2nd half: the riff a fourth up, Bm /
  C, then its hammered ending) and after the climax a 4-bar FALL = the intro again (mirror motif slowly over the
  dominant, timpani, the music empties and the roll rises), so A re-enters exactly as the first time. Loop 80 bars
  (121.5 s); vs A: fury +4.1 / +4.7, climax +5.4, fall −2.9 dB. Lesson: a long boss loop needs its own way back —
  never cut from the peak to the opening.

## The Mirror chase track

- Music `mirror_chase` (`tools/music/mirror_chase.py`, intro + loop, verified by numbers only): DRUM & BASS as fast
  chiptune (the user's reference for genre/energy only: Stonebank "Losing Control (Sophon Remix)"), 174 BPM, F# harmonic
  minor like the boss. The NOTES come from the Mirror boss theme, re-cut into short syncopated 4/4 hits: the theme's
  HEAD = the drop hook (A), the MIRROR MOTIF closes each half phrase / is sung slowly by the bell in the breather /
  climbs in the builds, the HERO'S THEME (the old level tune sample, level.ogg 0:41-1:02) = section B with its 3+3+2
  back as repeated hits, the FURY riff = section G in running 16ths. Two-step drums (kick on 1 and the "and" of 3, snare
  on 2 and 4, ghost snares, 16th hats), bass = triangle sub + a trembling saw an octave up. Form: intro 4 + BUILD 4 |
  A · A' · B · B' · K (half-time breather) · G · A'' · BUILD 4 = 60-bar loop (82.8 s). The BUILD is the same bar at the
  end of the intro and of the loop (no tail folding) and ends in one beat of SILENCE before the drop. Energy: drums
  51 %, bass 30 %, lead 10 %.

- GENRE CHECK of `mirror_chase` against the user's reference (measured, not listened; the user: "fine, but it doesn't
  really follow the genre"; a written guide is coming — DON'T rework the track before it): the reference is 172 BPM,
  has 56 % of its energy BELOW 120 Hz (29 % at 20-60 Hz: a real sub) where ours has 29 % (3 % at 20-60 Hz; our bass
  lives at 120-250 Hz), crest factor 10 dB vs our 13, and its form is long: ~16 quiet bars (−8 dB), a build, a drop
  held ~32 bars at full level, a breakdown back at −8 dB, a second drop. Ours: 8-bar sections, breather only −4 dB.

- `mirror_chase` v2 (3.81.0, from the user's written genre guide + the measurements; verified by numbers only):
  dancefloor FORM — intro 4 + build 4 | DROP 1 = 32 bars (A A' B B') · BREAKDOWN 8 (i–VI–III–VII on the bell, no kick
  at first, −7 dB) · build 4 · DROP 2 = 32 bars (G A'' B'' A''') · build 4 = 80-bar loop (110.3 s; the intro stays
  short on purpose: it is a chase level). BASS in two layers: an almost pure SUB (triangle) an octave lower (F#1 = 46
  Hz), held with the kick, and a REESE on top (two saws 0.17 semitone apart + a growling pulse) with its own 3+3+2
  stabs. SIDECHAIN in the sample domain: bass, pad, arps, stabs and lead duck on every kick (and a little on the
  snare). Drums: two-step with a two-layer snare (dry crack + body), ghost notes, 16th hats with accents and open
  offbeats, a ride in drop 2, a break every 4 bars and a fill every 8, an impact (deep kick + crash) on each drop.
  Lead = two detuned saws + octave, with a ping-pong echo (3 and 6 sixteenths, opposite sides). Master −9 LUFS.
  Measured against the reference: energy below 120 Hz 55 % (ref 56), 20-60 Hz 15 % (ref 29), crest 9.2 dB (ref 10.1).
  The level lasts ~86 s, so in a clean run you hear the intro, drop 1, the breakdown, the build and ~14 s of drop 2.

## Retired arrangements (kept for the lessons)

- Generated music: `tentacle_chip.py` (retired) → `tentacle_chip.ogg` + `.mid` ("Tentacle Chip", boss track): chiptune modelled on an ANALYSIS of TentacleTantrum.ogg (92.5 BPM 4/4 with a 3+3+2 tresillo groove — beat trackers read it as 123 BPM —, 36-bar form ×2, offbeat skank) with its own coherent G-minor harmony and a NEW melody built on one motif (the G–F#–G neighbour note); seamless loop (tail folded onto the start). `--instrumental` → `tentacle_chip_instrumental.ogg`: no melody, extra layers only there (pad, tresillo rhythm chords, cowbell/claps/congas/timbales, fx).

- `menus_chip.py` (retired) → a chiptune take on `menus.ogg` (the user's theme; 140 BPM, 18 bars, boogie bass, sixth chords, blues lick in phrase 2). REJECTED by the user: the game keeps the original `menus.ogg`; the script + .mid stay.

- `tools/music/tentacle_nes.py` → `tentacle_nes.ogg` + `.mid` (catalog id `tentacle_nes`, boss track): Tentacle Tantrum recreated as REAL Famicom music (2A03 + VRC6 + Namco 163 emulation: 60 Hz driver, quantized periods, 32-step triangle, 15-bit LFSR noise, 1-bit DPCM kick/snare, non-linear DAC curves). Melody and bass on N163 wavetables built from the harmonic fingerprint MEASURED on the original's notes (one wave per section); drums from measured curves (kick 275→160 Hz then F#2, a deep ~47 Hz boom in the break, very short bright snare); per-instrument gains FITTED (bounded least squares) so each section's octave-band spectrum matches the original's, then percussion raised to its percussive/harmonic ratio (0.21).

- `melody_nes.py` (retired) → `level_nes.ogg` (catalog `classic`, the default level music; replaces level.ogg) and `boss_nes_intro.ogg` + `boss_nes_loop.ogg` (catalog `boss_nes`), all + .mid, from the level song's MIDI (`tools/music/ref/melody.mid`, local only). Level = faithful, one Famicom channel per MIDI instrument, at 137.5 BPM (level.ogg's real tempo; the MIDI says 140). Boss = the SAME NOTES (recognizable; transposing A→A♭, fifths from every bass note and a sustained noise "fizz" made it sound out of tune and saturated — don't), boss style from timbres (dark bell/organ/clean choir on the long notes), VRC6 power chords whose 5th is used only if it's in the harmony (else octave), short noise hits on chugs, double kick, tom fills; 140 BPM, 4-bar intro, loop from the riff (bars 9-36 + 1-8). Gains fitted PER INSTRUMENT GROUP (bounded around musical base levels) to level.ogg / the original boss remix's band spectrum; then a fixed drum push (×1.6 level, ×2 boss) with a fixed kick/snare/cymbal split (chasing the originals' HPSS ratio buried the melody). Notes from the Musescore MIDI (`tools/music/ref/`, local only, copyrighted, gitignored), everything the MIDI lacks or gets wrong from the ogg analysis: drums (tresillo kick tuned to F#2, snare 2&4, four-on-the-floor break), chords per half bar, and the finale's B–C#–D# bass.

- `winter_nes.py` (retired) → `winter_nes.ogg` + `.mid` (catalog `winter_nes`, the Snowball Boss fight in lago_helado / jefe_nieve): "Winter Fallympics" (winter.ogg, the user's) as loaded Famicom music from `tools/music/ref/winter.mid` (local only), with winter.ogg as the truth: 185 BPM, 144 bars, F major, song starts at 0.045 s of the ogg; MIDI and ogg agree bar by bar (beat DTW) except DYNAMICS (bars 45-60 = a −10 dB drum break → chords ×0.2, arps ×0.45, mix −5 dB) and the BASS: the ogg has it at F1/F2 under the MIDI's F3 → triangle sub 2 octaves down (1 if below E1) + short N163 "slap" an octave down. Mix = per-group levels relative to the lead (`LEVEL_DB`, RMS while playing; fitting the ogg's bands left chords/bells at ~0 % and the bass at 33 %), then a MEASURED octave-band EQ toward the ogg (`eq_to_ref`, 70 %, ±5 dB). Energy: drums ~40 %, lead ~19 %, bass ~17 %, backing ~19 %; band shape within ±2 dB of the ogg in the main sections. Energy additions: ghost 16th hats, snare roll every 8 bars, crash on section entries, intro kicks (the ogg has a low hit there). `REPORT=1` prints the numbers without exporting. ESCALATION (user: the repeated "Christmas" motif = Music Box bars 21/29/37/117/125 sounded copy-pasted, the final not epic): the ogg doesn't get louder (it's limited), it gets DENSER and brighter each time (spectral peaks: motif 15.5→21.9, Smooth Synth 85-116 15→26). So `escalate()` adds layers without touching a MIDI note (bell octave / thirds / two-octave sparkle, lead octave + thirds, a 16th "shimmer" arpeggio of the harmony, bass 8ths) and drums on a separate 'x' bus (open hats, four-on-the-floor, crashes, rolls, tom fill, noise risers before 45/61/117), growing per repetition. Layers take the gain of the instrument they double (`LAYER_OF`/`LAYER_K`; normalizing them as a group flattened the climb). In the final the MIDI lead (8-Bit Square) is ~6 dB under the previous melody → doubled on the VRC6 saw. Break 45-60: the melody stays (only the low end goes) and it rebuilds from bar 53 (the first version cut the chords ×0.2: the melody vanished at 0:57 and jumped back at 1:18). MIDI ERRORS FIXED from the ogg (2:09 on): the "8-Bit Sine" pad repeats one 16-bar cycle 3× but the ogg changes the harmony → `PAD_FIX` (bar → dyad, voiced like the ogg: B♭ with F on top, C with G on top, A7 as G/C#); the ogg also plays that pad 1 and 2 octaves up (strings `str*`, group 'strings'); in the final the motif is harmonized a fifth above (`lay_bell5`), the lead is an octave higher than the MIDI's 8-Bit Square (`lay_leadsaw` at +12) and an F pedal holds bars 121-123 / 129-132 (`lay_ped*`). Same method over the WHOLE song (motif passes too): `CHORD_FIX` snaps the Pop Synth comp to the ogg's chord (passes 2-3 of the motif = B♭ B♭ C C, like the final; same rhythm and register) but ONLY sustained stabs (≥ 6 sixteenths): the short ones are little lines (C/E → B♭/D → A/C in bars 12/28/36, bar 44) and snapping them sounded "different and weird" to the user (the triad metric flags passing tones as wrong chords — don't trust it there), `COMP_LOW` doubles the comp an octave down only where the ogg does (even bars; in the odd F/A bars it added a low A → A minor), the fifth harmony is on every motif pass (from bar 22, growing), F pedals in 33-35 / 41-44 and a G in 36, bar 20's chromatic step also an octave up (`COMP_HIGH`). Result: confident chord mismatches 15 → 2 (intro riser, bar 26 ambiguous), missing notes 966 → ~780 over the song. The final was then SLIMMED (user: overloaded and too strong for chiptune): no duplicate octave, no thirds above, no bell unison/thirds/ double octave, 2-octave pedal, softer shimmer/pump/hats, crash every 2 bars.

- `tentacle_winter.py` (retired) → `tentacle_winter.ogg` + `.mid` (catalog `tentacle_winter`, the Icy Mega Crabby: jefe_cangrejo_helado arena + glaciar_cangrejo): a NEW arrangement, not a blend of the two files (both are 185 BPM). FOUNDATION = tentacle_nes (imports its `load_midi`/`voices`/ `HARM`/`chord_at`/`section`: melody note for note, bass, harmony, drum patterns); PALETTE and DRIVE = winter_nes (imports its `Song`, instruments, kit, `LEVEL_DB`: LEAD = winter's Smooth Synth N163 + MUSIC BOX doubling every note an octave up + winter's pulse lead, saw only added in the final — with the VRC6 saw as main lead the user still heard Tentacle's instrument —, harmonized lead in chorus/final, hollow strings, pad, tri sub + slap, low comp doubling, 8th "pump" bass, offbeat open hats, four-on-the-floor, crashes, shimmer) + sleigh bells. FORM (172 bars, 223.1 s): Tentacle pass 1 (72) | 4-bar BRIDGE (`bridge()`: IV–IV–V–V of the new section, B♭ B♭ C C = exactly the chords of winter's CHRISTMAS MOTIF, which carries the bridge alone on the music box (`MOTIF_F`; a lead cell from Tentacle's final used to play over it: the user had it removed); drums emptied then a snare build + toms + riser, swelling strings; a bare cut was "abrupt") | a NEW SECTION = winter's 1:48 melody (Smooth Synth, bars 85-116) + BOTH passes of the motif from winter's final (117-132) as its payoff; the tail of pass 2 (129-132) is the HAND-OFF (`handoff()`): winter's lead is muted there (`Part.mute`), Tentacle's lead voice already sings the CHORUS phrase (its bars 25-26, then 25 and 34) over winter's backing while the music box answers with motif fragments, and the last bar is turned from D minor into C (V) with a snare build + riser, so the chorus arrives with a phrase already heard instead of replacing the section; with winter_nes's WHOLE arrangement (class `Part` wraps the song while `W.build` runs: keeps only those bars, shifted), UNTRANSPOSED (F major): enters from the final's D# through B♭ (its dominant) and that C resolves into Tentacle's CHORUS (D minor: V → vi, same scale as the motif) | pass 2 = chorus, scales, final only (`SKIP2` 24 bars), which KEEPS the winter section's intensity to the end (user: after the hand-off it must not let up): octave pulse + saw on the lead, shimmer, high strings, 16th hats, four-on-the- floor, crash every 2 bars, snare fill every 4, scales in full time (not half-time), 16th pump bass and 8th kicks in the final, riser + toms into the loop (levels: W 0, pass 2 −0.5…−0.1 dB). Going back to the riff after that payoff sounded like "the song restarted" and made the track a minute longer than the originals (an earlier version had the section in F# major to cadence into the F# minor riff). The motif appears only in those two places, where its own chords are: v1 put it in the gaps of Tentacle's melody (other keys, bent by fits) and the user found it forced in almost every appearance — don't graft a motif onto another song's sections. SECTION CHANGES must not also be instrument changes (user: entry and exit felt strange): the winter melody is sung by the SAME voice as Tentacle's (`Part.note` adds the music box + pulse to `lead3`), Tentacle's chop (on the notes of winter's pad) and tresillo kick run under the whole winter section, winter's shimmer + high strings already play in the last 8 bars before the bridge and stay (fading) over the first 8 bars of the chorus that follows (with octave pulse/saw), and the section is levelled in the mix (`W_DB` −0.8). Boundary jumps (MFCC, 4 bars before vs after): motif→chorus 14.4 (−1.3 dB), final→bridge 25.3 (ordinary section changes: 15-31). MELODY VARIATIONS (`vary`, so it isn't tentacle_nes note for note; all derived from the melody itself): chorus = an ANSWER in the bars the melody leaves empty (27, 31, 35, 39): the previous bar's phrase in sequence a diatonic third down (pass 2: a sixth up), avoid notes snapped to the chord, never over an original note. The `vary` groups notes with `bar_strict` (no tolerance) ON PURPOSE: that is how the approved answers were built. Everything else uses `bar_of` with a 1/64-bar tolerance — the MIDI starts some notes a hair BEFORE the bar line, and the riff's first note of pass 2 counted as pass 1 and played alone in the bridge (the "missed dissonant note" at 1:33). The riff, scales and final stay as the original: riff mordents + octave-up bars were tried and the user found them odd. Strings swap to the root (or drop) when the lead rubs them. Break bell plinks have NO echo (winter's 3/16 echo on offbeat plinks sounded out of phase). Strength = sustained BODY, not louder drums: with the kick at +1.5 dB the crest factor was 11 dB vs winter's 9.7 and sections 1-2 dB weaker → kick +0.3, bass 0, pad −5, master −9.3 LUFS (no quiet stretches like winter's intro). Measured vs winter 85-116 (rms −10.5, 64 spectral peaks/frame, crest 9.7): sections −11.9…−10.7, 65-93 peaks, crest 9.9-10.7.

## Final Fall (boss theme `final_fall`, 3.x / 0.5.x; verified by numbers only)

- `tools/music/final_fall.py` → the boss track `final_fall` (removed from the game in 0.5.28; ONE file: like the original, the loop runs back
  into its own intro) + `tools/music/mid/final_fall.mid`; previews (whole track, the seam, every section change) in
  `FlappyMonster_pruebas/musica/final_fall/`. Catalog `final_fall` ("Final Fall (jefe)"), `boss: true`, not assigned to
  a boss yet. Same method as the Crab Tantrums / snow set: SAMPLES of Fall Guys' "Final Fall" (the user's own corrected
  1:1 transcription, `~/Escritorio/FinalFall1:1Recreation`): the BASS RIFF of the part where the bass carries the song
  (F#1 + octave pop + syncopated 16th tail ×3, turnaround A–B–C# / D–B–C#), the MAIN MOTIF (C#–F#–F#·E–C# | D E B · A
  G# E + its rising variant), the verse's CALL (C# · B A~ | B~, then the motif), section D (the motif in two voices over
  A major + flute + its bass), the original's own CLIMAX (the call in long notes with wide vibrato), the INTRO (cut to 8
  bars) with the original vocals through an 8-bit crunch (`famicom.ref('final_fall_vocals_crunch.wav')`, outside the
  repo), and the verse bass (F#1 · E1 · D1). New: section B (motif cells: 3+3+2 head, 4th leap, descent; quotes la
  llamada C#–F#–A–C#), the build before the climax, arrangement, drums, transitions.
- THE BASS IS NOT CHIP (user: it must sound like a REAL bass): GM Slap Bass (TimGM6mb), rendered with fluidsynth from
  the note list and mixed as one more group. Everything else is the house Famicom palette.
- v1 = three variants (A koto + sine, B saw + pulse "jefe", C pulse + echo + music box): the user chose B. v2 (installed),
  user's changes: shorter intro (16 → 8 bars), smoother section changes ("sometimes abrupt"), longer with more Final Fall
  motifs and new sections. Form: Intro 8 · Riff 16 (bass + drums; background pulses grow) · Motif 16 (stabs from bar 9)
  · Verse 16 · B 16 · D 8 (half time) · Build 8 (the call alone over the riff, then snare 8ths → 16ths, saw climb, noise
  riser) · Climax 16 (call in long notes + the motif answering on koto, crash every 2 bars) · Outro 8 (layers leave) =
  112 bars, 148.5 s, 181 BPM. TRANSITIONS: bass pickup on C# into the riff; the intro ostinato and drone keep going
  4 / 2 bars into the riff, fading; the motif announced on the echo voice 2 bars before it arrives; tom fills instead
  of cuts; half a bar of silence before D; D's flute stays 2 bars into the build; strong crashes only on big arrivals.
  Measured boundary jumps (MFCC, 2 bars either side): intro→riff 118 → 84, riff→motif 52 → 41, others 13-46; D→build
  81 and build→climax 70 (the intended drop). Hi-hats very soft on purpose (in the 1:1 work the user found loud 16th hats
  "awful": in the original they are faint pulses). Energy: lead 14 %, bass 17 %, drums 41 %; −10 LUFS master, catalog
  volume 0.71 (−13 in game, like the other bosses).
- v3 = a NEW COMPOSITION on the Final Fall base (user: "use the Crab Tantrum (icy) strategy: a good, original melody
  that is barely recognisable, from a good base"; and the intro's fast pulse ostinato was too loud). v2 archived:
  `FlappyMonster_originals/music/versiones/final_fall_v2/`. KEPT as the base (like icy kept Tentacle's cell + 3+3+2):
  the bass riff and its groove (in new sections the bass plays THE RIFF'S RHYTHM on each chord), Final Fall's harmony
  (F#m pedal + turnarounds, the F#–E–D verse bass), the 8-bar intro with the crunch vocals. From its MELODIES only
  IDEAS, measured: 0 of 79 melody bars share rhythm + intervals with a Final Fall bar (`copied()`): (a) the motif's
  CONTOUR (5th · down to the root · octave leap · step down) sung in the RIFF'S rhythm = theme A; the chorus = that
  contour from the 5th in 3+3+2, in sequence (F#m · D · A · E | F#m · D · E · F#m = i–VI–III–VII); (b) the CALL
  (short note, rest, two notes falling into a long one, long neighbour) INVERTED in B and in long values in the
  breather K; (c) the bass turnaround's rising 3+3+2 (A–B–C#) as the theme's cadence; (d) the riff's tail rhythm on
  repeated notes + a leap closing B and K. They MEET in A'': a music-box counterpoint in long notes above the theme.
  Coda = la llamada (C#–F#–A–C#), ends on C# (V) into the intro. Form: Intro 8 · Riff 8 · A · A' · B · C · K · A''
  (+counterpoint) · B' · C' · Build · C'' · Coda 4 = 100 bars, 132.6 s. Ostinato: 50 % duty, softer envelope,
  −13 dB (4 % → 0.6 % of the energy). Transitions: the real bass already enters in the intro (F#1 pedal, halves, half
  riff, pickup; velocities 55 → 95); chorus exits fade the stabs, pulses and hats over 2 bars with a soft descending
  tom fill (MFCC jump chorus→breather 122 → 95, chorus→build 119 → 81); intro→riff stays ~113 (the intro's own roll
  into the groove). Energy: lead 12 %, voice of the breather 8 %, bass 19 %, drums 46 %.
- v4 (user on v3: a partial success — "I meant the icy STRATEGIES (inversion, transitions…), not to put its motifs in;
  they're fine, keep them" — but the main melody "sounds weird and incoherent": rewrite it completely, intro
  included, even if it moves away from Final Fall). v3 archived: `FlappyMonster_originals/music/versiones/final_fall_v3/`.
  (No Crab Tantrum notes were ever used; what sounded "icy" is the shared house vocabulary: 3+3+2, the i–VI–III–VII
  chorus, the breather, la llamada.) The cause, measured: v3's lead leapt a 5th + an octave in almost every phrase
  (leaps ≥ 5 st 18 %, octave leaps 4 %) and the intro was in F# MAJOR (Final Fall's own A#) before an F# MINOR song.
  Now ONE singable 2-bar motif, mostly stepwise, in 3+3+2 (F#–G#–A up to a long C#, down to F#) generates everything:
  theme A = motif + its sequence down as the answer (cadence A–B–C# over the turnaround); B = the motif INVERTED (falls
  C#–B–A in 3+3+2, the icy strategy); chorus = the motif OPENED (up the chord to a peak, down by steps); breather = in
  long values; the counter-melody of A'' now goes UNDER the lead (house rule) on the soft N163 pad. INTRO in F# minor
  (ostinato, risers and held chords with A, not A#) and it presents the motif on the music box (bars 5-8, fitted to the
  intro's F#m–E / D–E). Lead: mean interval 2.99 → 2.57 st, steps 57 → 61 %, leaps ≥ 5 st 18 → 12 %, octave leaps 4 → 0 %.
  Base, bass, form, mix, transitions and the kept motifs (la llamada coda) unchanged; 0 of 79 bars copied from Final Fall.

## Energy Falls (`tools/music/energyfalls.py`, from the user's recovered prototype; 2026-12-02)

The user: turn their recovered prototype (`~/Escritorio/ENERGYFALLS/cancion_recuperada_limpia (1).mid` + audio: 185 BPM, D minor, 48 bars — A "long note + 8th run" over Dm Bb F C, B the same a half step down in C♯m, C a 16th arpeggio in E major lifted to F♯ major) into a new theme with the good things of the current ones (slap bass, chip cast, squares / triangles), keeping a real song structure. Kept from the prototype: the theme's shape (long-note bar + run bar, now in 3+3+2 with passing notes by step), the chorus hook (a 16th scale run that rises and FALLS), the whole-tone lift of the last chorus. Dropped: the half-step-down B and the F♯ ending (no way back to D minor). New: pre-chorus with 3+3+2 band hits and a silent half bar before each drop, slap solo, build on B7 (→ C, like A7 → B♭), and a composed way back (C · B♭ · E♭ Neapolitan, the dark turn · A7) whose last bar equals the intro's. La llamada opens the intro fanfare. Numbers: loop exactly 76 bars, −10 LUFS, lead 17-19 % of the energy, no clashes, no loose or out-of-scale notes; melody 73 % chord tones, 60 % by step (more stepwise than the approved range: the runs), 66 % off the beat. Two variants, A "chip" and B "synth". Not installed, not in `index.json` (where it plays is open). Verified by numbers only; **not listened to**.
- **v1 rejected** (the user): "sounds like a mix of old themes without much sense" — the bass was Groove Crab's funk patterns instead of the prototype's own bass and drums adapted to the instruments; the lead instrument did not convince; above all the recovered melody was incomplete. RULE for remaking a user's prototype: keep ITS bass, drums, chords and form note for note and change only the instruments and effects; never graft another track's patterns. The user then sang the lead (a cappella over the song, out of tune): key and harmony come from the song, rhythm and contour from the voice. Finding: the recovered MIDI's "long note" bars are really 2+3+3+3+3+2 bars (attacks 0 2 5 8 11 14) alternating with eight straight 8ths; demucs on the recovered audio could not give the lead's pitches (a pad drone), its "other" stem confirmed some notes.
- **v2** (same day): the prototype's material as is + the transcribed melody, a breakdown and A′ to reach 1:33; three lead variants. The transcription follows the voice's interval direction 85 % of the time (the rest: repeated phrases unified). Verified by numbers only; **not listened to**.
- The user: the comparison (voice vs transcription) is right; likes B "sierra", but its lead "is not the real melody": B played the saw an octave BELOW the melody and its 3/16 echo restruck every note over the next one, blurring the 2+3+3. **B2 "sierra_real"**: the same saw at the melody's own octave (F5–E6), no echo; the rendered lead measured note for note against the transcription (pyin): no differences.
- The user, on B2: the melody still is not the original's (wrong / missing / out-of-tune notes). Deeper analysis: the voice compresses intervals, so snapping it to the scale gave notes that are the audio's strongest pitch only 60 % of the time. NEW METHOD: notes read from the recovered audio — demucs "other" stem, whitened (minus a 2-bar running median per semitone: the pad goes), folded to pitch classes (the lead plays in three octaves), read on the 2nd 16th of each note (slow synth attack) — with the voice only for the rhythm. Findings: the odd bars are 8ths the prototype MIDI had right in B (and wrong in A); A = B a half step up note for note; the "long" bars are ONE pitch re-struck 2+3+3+3+3+2 (the audio holds it, the voice re-attacks it) with a pickup, and the jump bars go to the chord's 5th / octave (C6, B5), not E6/D6. Result: 85 % of the notes are the audio's strongest pitch (96 % in the top two; the rest is the pad bleeding through). New check file `energyfalls_melodia_vs_cancion.ogg` (original left, transcription right). Not listened to.
- The user: the main melody is now good ("lo suficientemente bien y tuff"); the SECOND melody (section C, 0:47 of the original: the fast 16th run) sounded out of tune. Cause, measured: the prototype stacks the run in PARALLEL PERFECT FIFTHS (D♯–A♯, E♯–C) and the arrangement played that fifths voice on the saw, the loudest layer: it was the audio's strongest pitch 7 % of the time (the lower line: 36 %, 72 % in the top three — short notes smear). And the prototype repeats one E / F♯ major run while the pad changes chord: over Cmaj7 the audio has G and D naturals, over Dmaj7 A natural, over E(add9) E natural, no C natural in F♯. Fix: the lower line on the lead instrument, every note moved into the sounding chord's scale (`ARP_FIX`), the upper voice the scale's 5th (not the perfect one) on a quiet pulse. Check file `energyfalls_melodia2_vs_cancion.ogg`. Not listened to.
- **The user: "now it sounds good" → installed B2 "sierra_real" as boss track `energyfalls` «Energy Falls»** (`INSTALL=1 ENERGYFALLS=B2`; `levels.py` volume 0.63, −14.0 in game). Not used by any boss zone yet.
- 2026-12-03, the user a day later: "practically empty, almost no accompaniment, instrumentation or percussion". Measured against approved boss tracks: the 150-500 Hz body (chords, pads) held 16-18 % of the energy (Tuffi 26 %, Groove 41 %, Tifón 37 %) and the sub 53 % (31-41 %). Added, on the prototype's REAL pad chords (bass and drums of the prototype untouched): offbeat pulse chord stabs, a 16th chord arpeggio under the melody, slap octave pops on the offbeats, a GM Polysynth pad (the prototype's pad was a supersaw) and the N163 pad moved down into the body, 16th hats + a noise shaker, triangle tom fills at phrase ends, crashes every 8 bars and a reverse cymbal into each section; density grows by section (`dens`). Triangle sub −4 dB, kick −1. Now: body 25 %, sub 43 %, accompaniment 25 % (was 18 %), no new clashes. Preview + `energyfalls_antes_despues.mp3`; not installed until approved. Not listened to.
- 2026-12-03, the user: better, but reinstrument it to sound "cleaner" like the other themes, keeping the retro/chiptune style with modern touches like the slap. Survey: Groove (slap + clavinet stabs, strings, brass hits, GM percussion), Tuffi and Vendaval (chip lead + tight GM orchestra / percussion, little chip noise); Energy Falls did everything on buzzing pulses and noise (three pads, pulse stabs and arpeggio, noise hats / shaker). Now the chip sings and colours (VRC6 saw lead, N163 music-box bell for the 16th arpeggio and section C's octave voice, the pitch sweeps, DPCM kick, low triangle) and the modern layers accompany clean: GM clavinet offbeat stabs, ONE pad at a time (N163 where it is light, GM strings where it is full), synth-brass hits on phrase starts, GM kit for the prototype's claps / snare / hats / crash + shaker, tambourine, toms, every hit cut at the next (`TIGHT_KEYS`). Removed: Polysynth, pulse stabs, pulse arpeggio, section C's parallel-fifth voice, the noise shaker, the triangle melody octave. Spectrum 41/21/24/9/4 % (<150 / 150-500 / 500-2k / 2-6k / >6k; Tuffi 41/26/22/7/4). Preview + `energyfalls_antes_despues.mp3`; not installed until approved. Not listened to.
- **The user: "suena bien" → the reinstrumented version installed** (same id `energyfalls`, volume unchanged 0.63).
- Also fixed: `famicom.py` used `os` before importing it as `_os` (since the Linux / Mac paths commit), so every generator failed at import.

## Tuffi (`tools/music/tuffi.py`, an epic theme on the user's melody; 2026-11-08)

The user: a new theme using `tuffi.mid` (their 8-bar melody: an 8th-note arpeggio grouped 3+3+2, F♯ minor, Dmaj7 ·
C♯7 · F♯m7 · E7, 135 BPM, a bass that climbs D-E♯-F♯ and falls A-G♯-F♯-E-D-C♯ in 3+3+3+3+2+2) as the main melody,
"much faster, more epic, much more instrumentation, instruments that hit hard, and above all that it sounds good".
180 BPM with double-time drums; the melody note for note (an octave up) and the user's harmony and walking bass. The
melody's 3+3+2 is the band's rhythm (slap, brass stabs, taikos, kick on 0 6 12). Intro 8 bars (10.7 s) + loop 72
(96 s): fanfare with la llamada (horns) · A theme ×2 · B hymn (the theme's head in horns + choir settling on long
notes; Bm7 C♯7 F♯m7…; the dark turn = Neapolitan G → C♯7; half time then double) · S solo (the theme in diminution,
16ths) · D breath (the theme on the N163 music box as in the original, then a build and half a bar of silence) ·
C climax (guitars, choir, orchestra hits, double kick) · R fanfare ending like the intro. Two variants: **A "chip
épico"** (VRC6 saw lead, 2A03 pulse solo with the house echo) and **B "orquesta"** (GM synth brass + distorted guitar
lead, guitar solo). Previews in `FlappyMonster_pruebas/musica/tuffi/`, not installed and not in `index.json` (where it
plays is still open). −10 LUFS, lead 15 % of the energy, no clashes outside the chords, seam correlation ≥ 0.998.
Verified by numbers only; **not listened to**.
- **The user chose A "chip épico"** (B "orquesta" rejected), installed as boss track `tuffi` «Tuffi (tema épico)» with `INSTALL=1 TUFFI=A`; `levels.py` volume 0.64 (−13.9 in game). The user's melody is kept as `tools/music/mid/tuffi_original.mid`, the track's as `mid/tuffi.mid`. Not used by any level or boss yet.

## Tifón (`tools/music/tifon.py`, the Supreme Gust's theme; 2026-11-04)

The user: compose Tifón's boss theme while its art is made (clean-context agent). D minor, 160 BPM, intro 8 bars (12 s) + loop 76 bars (114 s). Its own rhythm "la ráfaga" 3+3+4+3+3 (the wind comes in, holds, goes out) in slap, kick and melody; wind sections in triplets with the fortress triplet fanfare quoting la llamada. i–VI–III–VII, real A major dominant, dark turn B♭m → A. "El relámpago": a vibraphone zigzag in the melody's rests, thunder on the next downbeat. The form tells the fight: A theme, S blow (warning bar + 7 bars of a panning arpeggio), B low with the inhale (band stops, reverse cymbal, the swallowed-bomb hit into C), C chorus, H hail (no melody, xylophone + pizzicato, slap solo), C′ phase 2 (the arpeggio reverses mid-bar), R fanfare ending like the intro. Three melodies over the same band: **A "remolino"** (riff on the VRC6 saw, recommended), B "vendaval" (2A03 pulse + N163 sung), C "granizo" (xylophone patter + saw below). Previews in `FlappyMonster_pruebas/musica/tifon/` (with seam files and `LEEME.txt`), not installed. Loudness −10.5 LUFS, no clashes or loose notes; A and B move by step more than the jungle range. Verified by numbers only; **not listened to**. By ear: whether the melodies sing, the 16ths ↔ triplets switches (0:36, 0:48), the inhale (≈1:09), the stereo sweep, the GM wind's level.
- **The user chose B "vendaval"** (rejected A "remolino", C "granizo"), installed as boss track `tifon` «Vendaval (Tifón)» with `INSTALL=1 TIFON=B`; `levels.py` volume 0.67 (−14.0 in game). Not used by any level yet.

## Reina (`tools/music/reina.py`, the Carnivorous Queen's theme; 2026-11-01)

The user: strong inspiration from the jungle level themes, its own boss touch, and especially the Temple Tumble riff of El Templo. By the agent. F minor, 168 BPM; the riff in 46 of 76 loop bars with no tune over it; "the mouths" as its own accent; an 8-bar 12/8 section. Variants A "enredadera", B "bocas", C "balafon": **all rejected**, "literally just remixes of the Giant Beetle's theme"; inspiration meant the rhythm, instruments and riff, everything else must be different and original.
- v2, recomposed as its own song: G minor, 140 BPM, its own 3+3+2+3+3+2 "bite", own chords and form (A P C D A' C' R), a main melody, the temple riff only as a 4-bar quote (6 % of the loop). **The user chose B "raices"** (marimba + saw; rejected A "dientes", C "flor"), installed. Not listened to.

## El Groove, the improvement (2026-11-01; `tools/music/groove_mejora.py`)

The user: quite good, its only problem is repetition, and its few new sections are very good: improve it, not from zero. More instruments, more epic, more danceable, less repetitive. By the agent. Same key, tempo, slap lead, riff, solo, climax and hits; new riff variants and licks, layers changing every 4 bars (muted funk guitar, clavinet, claps, congas, cowbell, strings, choir, timpani). **The user chose B "la_pista"** (a new 16-bar disco section D after the climax; loop 84 bars, 2:14; rejected A "mismo_mapa", C "el_duelo") **but the accents and the disco part's instrument "don't quite match the rest of the song"** (GM brass, synth brass, orchestra hits) → chip voices: the VRC6 saw for the hook, pulses for the accents, the band's own saw hit for the big ones. Bars with a near-identical twin: 76 % → 54 % at correlation ≥ 0.95 (≥ 0.90 barely moves: 94 %). Verified by numbers only; **not listened to**. By ear: the saw hook, whether the layers crowd the slap, strings and choir, the joins into and out of D, the fight's sync.

## Resaca, the rework (2026-10-31; `tools/music/resaca.py`)

The user: "a super general rework" keeping the slap bass and the cropped vocals, with another rhythm and melody, "harmonious, boss like and enjoyably epic". By the agent that wrote Obsidiana. 12/8 gallop at 126 (2+1), F# minor with the chords moving with the bass, real C# major dominant, dark turn G → C#, saw lead, choir, tremolo strings, brass, timpani, taiko, maracas, marimba; 7.62 s + 121.9 s (64 bars). **The user chose A "galerna"** (riff melody; rejected B "himno", C "saloma") **but dropped the cropped vocals for "another instrument from some coastal soundfont"** → GM steel drum answering in the melody's gaps, the Coast's voice in this game. Old version archived. Verified by numbers only; **not listened to**. By ear: the steel drum's level, 12/8 as a boss, the loop seam (2.4× a section downbeat, a band hit after a quieter moment).

## Resaca until 0.5.121 (was "Caída libre"; generator archived in `FlappyMonster_originals/music/versiones/resaca_v6_antes_del_rework/`)

- The user, after `final_fall` v4 ("keep that one"): another track, COMPLETELY ORIGINAL; from Final Fall only the bass
  (the riff they love, with its sound, chords and notes) and the crunch vocals, used more often; everything else a
  2:40 melody composed from zero, "without joining parts, so it sounds continuous and natural". Previews:
  `FlappyMonster_pruebas/musica/caida_libre/` (the track + the loop seam). Kept: `final_fall.RIFF` note for note under
  the whole piece (except the breather, where the bass holds F#1), rendered with `final_fall.render_bass` (GM Slap
  Bass); the vocals: the full 16-bar block split across the loop seam (2nd half closing, 1st half opening: they run on
  continuously), filtered in the breather, one-bar chops at pushing phrase ends and half-bar answers in the second
  climax. New: ONE through-composed line of 15 eight-bar phrases (opening · theme · answer · development · theme +
  counter-melody · run · breather · cantabile · cantabile+ · climax · climax in dialogue with the vocals · half time ·
  build · final · outro) = 120 bars, 159.1 s, 181 BPM, F# minor; harmony moves ABOVE the untouched bass (F#m, D, E, Bm
  over its F#; the riff's own turnaround chords in bars 4 and 8). Timbre grows: pulse + echo → warm N163 → VRC6 saw.
  Checks: 0 literal bar repeats in 108 melody bars, no long note off its chord, nothing off scale/chord, no octave
  leaps. Mix: the lead changes timbre by section (3 stems), so the backing is +5 dB (`BACKING_UP`): melody 20 %, bass
  22 %, drums 43 %, vocals 2.2 %. Phrase changes MFCC 24-93 (run → breather 169 → 93 after thinning its last 2 bars).
- v2 (v1 archived: `FlappyMonster_originals/music/versiones/caida_libre_v1/`). User on v1: "the main melody and the new
  things don't work, it doesn't sound harmonious or boss-like"; they also allowed varying the bass ("keep it sounding
  like it does, but not always the same if needed"). Causes found: (1) v1 put D / E / Bm above a bass that never left
  F# (harmony against the bass); (2) the melody wandered, with no idea that came back. Rule now: THE HARMONY IS THE
  BASS'S — when chords move, the bass moves (measured: 0 of 828 bass notes off the root/5th of the sounding chord).
  Bass: Final Fall's riff as is in the A sections; in B and the climax the RIFF'S RHYTHM on the progression's roots
  (F#m · D · E · F#m | F#m · D · A · E), pushing in 8ths every 4th bar; whole notes in the breather; the riff with extra
  octave pops in the final A. Melody: ONE boss hook, F# F# A · G# F# C#~ (a 3+3+2 shout and a fall), repeated with
  varied phrase ends; in B it goes down the chords in SEQUENCE (i–VI–VII–i), then repeated-note war chant; breather =
  the hook in long notes on the music box. Arrangement like Crab Tantrum: VRC6 saw an octave down + pulse (+ pulse an
  octave up in the strong sections), fifth stabs on the 3+3+2, toms, crash every 2 bars in the climax. Form: intro 8 ·
  A 16 · B 16 · A' 16 · breather 8 · build 8 · climax 16 · final A 16 · coda 8 · out 8 = 120 bars, 159.1 s. Melody
  intervals: mean 2.74 st, steps 51 %, 45 % off the beat. Energy: melody 17 %, bass 29 %, drums 42 %, vocals 2.1 %.
  Section changes MFCC 16-71, A' → breather 105 (after thinning A's last 2 bars; was 147).
- v3 (v2 archived: `FlappyMonster_originals/music/versiones/caida_libre_v2/`). User on v2: "quite good, but something
  feels off". Diagnosis (from the score; not listened): (1) the riff's turnaround was taken as B and C# MAJOR, so the
  backing pulses played D# and E#; Final Fall has D and E there (measured on the recording: D > D#, E > E#) → now Bm
  and C#m (measured on the render the D#/E# share barely moved — they only lived in the quiet pulses — so this was a
  correctness fix more than an audible one); (2) structural copy-paste: A, A' and the final A had the SAME melody and
  the climax was B note for note → now no two sections share a melody: the climax has its own line (the hook moved to
  C#, A and B over the progression, a high chant, new peaks; its second half = B's sequence harmonised in diatonic
  3rds), the final A is varied (hook in 3rds, new phrase ends, a passage an octave up); (3) the hook on other pitches
  (starting on A or C#) in A' and B' — literal hook 15 → 11 bars. Same form, bass, mix rules; section changes MFCC
  16-75, A' → breather 106. `final_fall` (v4) still takes the turnaround as major (its pulses): not touched.

- ARCHIVED (0.5.28): the user keeps `final_fall` only as an archive and uses `caida_libre` (now `resaca`) for the coast's
  new boss. `final_fall` left the catalog; audio, .mid and generator of v4 in
  `FlappyMonster_originals/music/versiones/final_fall_v4/` (`famicom.PATHS` now writes there).
- INSTALLED (0.5.29) as `resaca` "Resaca (Pez Globo Gigante)" — the user's name for v3; the coast's new boss (the Giant
  Pufferfish). Generator renamed `caida_libre.py` → `resaca.py` (versions v1/v2 stay archived under their old name in
  `FlappyMonster_originals/music/versiones/caida_libre_v*/`); −10.1 LUFS, catalog volume 0.71 (−13 in game).

- v4 (0.5.42; v3 archived: `FlappyMonster_originals/music/versiones/resaca_v3/`). User: "some sections' melody sounds
  strange, composed in a very unconventional and not very harmonious way". Measured: 34 of 517 melody notes were OFF
  the chord and either leapt in/out (escape tones like the E6 between two C#6 over F#m, C# over D leaping to A) or were
  held on a beat (B5 / G#5 / D6 / E6 as dotted 8ths on the downbeat over the F#m pedal) — mostly in the second half of
  A / A' (the same bars), the climax and the final A; the hooks themselves were fine (their G# passes by step). Those
  bars rewritten keeping rhythm and contour (non-chord tones now only as passing / neighbour notes); 3 neighbour notes
  left (they resolve by step). HOOK_C now falls E–D–C#. Steps 51 → 48 %, everything else unchanged. Previews:
  `FlappyMonster_pruebas/musica/resaca/` (`resaca_v3_antes` vs `resaca_v4`). Not listened to.

- v5 (0.5.43; v4 archived: `FlappyMonster_originals/music/versiones/resaca_v4/`). User on v4: "I notice the
  improvement", but "something is still missing… many sections use a strange progression / development of the
  melodies". Measured: the melody went BAR BY BAR — 84 of 100 bars ended on a long note, 61 used the same two
  rhythms, 42 % of bars started 5+ semitones away from where the last one ended — and B was the hook copied onto each
  chord root (F#→D→E). A, A', B, climax and final A recomposed as 8-bar phrases (hook · answer in another rhythm that
  links by step · question up to C# · open turnaround on G# · peak in bar 6-7), A' with its own answers, B as a
  repeated-note shout answered by a line through common tones, the climax with its own peaks, the final A with the
  hook an octave up in bar 13. Hooks, harmony, bass, form, mix unchanged. Bar-to-bar leaps 42 → 16 %, steps 48 → 57 %,
  rhythms 15 → 25, literal hook 11 → 8 bars. Previews `resaca_v4_anterior` vs `resaca_v5`. Not listened to.
  REJECTED (0.5.44): the user preferred the previous version, which is back in the game; this one is kept in
  `FlappyMonster_originals/music/versiones/resaca_v5/`.

## La Polilla (`tools/music/polilla.py`, boss track `polilla`)

- 0.5.41: the user asked for the Giant Hopper's own theme (it used `crab_tantrum_gloomy` provisionally): "completely
  original but in the style of the existing dark-cave music" (`cuevas_oscuras`), "up to a boss", allowed to use
  Resaca's bass ("I like that bass a lot"). Taken as its SOUND (`final_fall.render_bass`, GM Slap Bass, rendered at
  this track's tempo) with an OWN riff on root / 5th / octave (0 of 676 bass notes off the chord). From the dark caves:
  D minor (harmonic: C# only in A major), the Neapolitan E♭ as the dark turn, the music box with cave echo, drips, the
  swelling N163 pad, the two-hit "heartbeat" deep kick, no cymbals (a deep tom marks the drops). Boss: 144 BPM (twice
  the cave's 72; half-time snare on 3 in A, on 2 and 4 in the climax), the hollow N163 voice of the Gloomy themes in B,
  doubled by the VRC6 saw an octave down in the climax. Motifs: the HOOK (D–F–A in 3+3+2 towards the light, a flutter,
  settles on A; sequenced over i–VI–iv–V), the FLICKER (its accent: 16ths alternating the chord's 5th and octave, strong
  / weak, on a 12.5 % pulse, wherever the melody holds), the SCARE section (stop-time band hits and silence; between
  them the music box climbs the chord: la llamada A–D–F–A over Dm). Form: intro 8 (once) · A 16 · B 16 · scare 8 ·
  build 8 · climax 16 · return 8 = 8 + 72 bars (13.3 s + a 120 s loop). Numbers: no long note off its chord, nothing
  off scale/chord, 2 of 69 melody bars repeated literally (the hook head), mean interval 3.34 st, steps 31 %, 42 % off
  the beat; energy melody 17 %, bass 29 %, drums 39 %; −10.8 LUFS, catalog volume 0.78. Previews:
  `FlappyMonster_pruebas/musica/polilla/`. NOT listened to; waiting for the user's verdict.
- v2 (0.5.42; v1 archived: `FlappyMonster_originals/music/versiones/polilla_v1/`). User on v1: "quite a good theme",
  but some sections' melody sounds strange / not harmonious (same as Resaca). Measured the same way: 18 non-chord notes
  leaping in or out (C#6 over Dm jumping to A, D6 over E♭ — a major 7th — leaping down, F6 over Gm alone between two
  leaps…), in A' and B. Rewritten as passing / neighbour notes; what is left are neighbours resolving by step and G as
  the 7th of A7. Previews: `FlappyMonster_pruebas/musica/polilla/` (`polilla_v1_antes` vs the new ones). Not listened to.
- v3 (0.5.43; v2 archived: `FlappyMonster_originals/music/versiones/polilla_v2/`). Same verdict as Resaca v5, same
  cause: every bar climbed its own chord from the bottom (D–F–A, D–F–B♭, D–G–B♭…) and ended long. A, B and the climax
  recomposed as 8-bar phrases (A: hook → stepwise answer → peak on G6 over Gm → open on the dominant; A': the answer
  goes up, the peak on B♭6 over the Neapolitan; B: long notes on the beat through common tones; climax: the hook an
  octave up with its own line). Bar-to-bar leaps 27 → 14 %, bars ending long 62 → 40 of 69, rhythms 17 → 32, steps
  32 → 45 %. Previews `polilla_v2_anterior` vs `polilla_intro_y_dos_vueltas`. Not listened to.
  REJECTED (0.5.44): the user preferred the previous version, which is back in the game; this one is kept in
  `FlappyMonster_originals/music/versiones/polilla_v3/`.

## El Templo (`tools/music/templo.py`, boss track `templo`)

The jungle boss (the Giant Rhino Beetle, a prototype for a future jungle island). Verified by numbers only.
- Reference (the user): "Temple Tumble", the section 0:45-1:08 — "its main melody must sound, maybe not literal",
  with its slap bass, tropical drums and jungle feel. No MIDI existed: transcribed from the user's stems
  (`~/Descargas/Temple Tumble/`). Measured: 169.97 BPM, F minor; chords D♭ D♭ E♭ E♭ B♭m B♭m Fm Fm D♭ D♭ E♭ E♭ B♭m Cm
  D♭ E♭; drums kick 1·7·9·14, congas 3·13, claps 7·10, offbeat hats.
- THE RIFF was corrected BY THE USER with a throwaway comparator (an HTML piano roll over the Other stem's spectrogram
  that plays original / Other / MIDI and exports the marks; `FlappyMonster_pruebas/musica/escarabajo/comparador.html`):
  C C C♯ D♯ G♯ G♯ on 16ths 0·2·5·8·11·14 (2+3+3+3+3+2); over Fm: E♭ E♭ G A♭ C C. Lessons: an automatic transcription
  was "the base right but notes extra/missing"; a beat grid fitted to the riff's own attacks (not the drums) fixed the
  drift; the user's own ear fixed the rest. That tool is the way to transcribe the next reference.
- v1 (riff from bar 1, own melody on a saw): the user — the song must NOT start with the riff (it goes in the middle);
  the melody "not enjoyable nor harmonious with the riff"; try NEW instruments from soundfonts, still in the house
  style → v2: `gm.py` + GeneralUser GS (marimba, kalimba, pan flute, ocarina, shakuhachi, taiko, latin percussion),
  form intro · theme · bridge · RIFF (0:45) · drum break · build · climax · turn. The user: the instrumentation, riff,
  effects and structure "very well done"; the three v2 melodies (canto, grito, aventura: fast lines in F minor, checked
  free of clashes against the riff) "forced, as if from another song".
- v3: a melody in Temple Tumble's OWN style (measured: outside the riff the original has no tune — a syncopated
  brass/organ CHORD line, F major with B♭m / D♭ / E♭ borrowed, top voice by steps around C): "horrible".
- v4 = APPROVED (2026-10-28): v2 WITHOUT melody (the theme and the climax are drums, slap bass, kalimba, pad; the riff
  also runs under the climax). REJECTED: every lead melody tried over this arrangement (4 attempts) — the riff is the
  melody of this piece; do not add one back without the user asking.

## Triple Aguijón (rejected; the generator is in `FlappyMonster_originals/herramientas_retiradas/`) and Obsidiana (`tools/music/obsidiana.py`, boss track `obsidiana`), the Triple Strike Scorpion's theme (2026-10-31)

The user: create its boss theme using everything from the jungle tracks ([recipe](music-guide.md#8-the-jungle-recipe-the-users-favourite-2026-10-31)). A / B previews
(`FlappyMonster_pruebas/musica/escorpion/`), not installed. A phrygian dominant (the volcano's ♭II, with a desert colour). The idea: three
repeated notes and a strike, its rattle: at 168 BPM a 16th lasts 89 ms, the same as between its clicks. The form tells the fight: B = split (hocket, each note on another
instrument, panned), C = coiled (three voices in one rhythm), K = a percussion circle of threes. Cast: shanai, sitar, koto, dulcimer, taiko, darbuka (congas and bongos),
castanets, wood blocks, claves, vibraslap, timpani over slap bass, DPCM drums, noise cymbals, N163 pad. On time, no echo or reverb. A "shanai": 4/4, intro 5.7 s + loop 91.4 s (64 bars).
B "aksak": 7/8 (2+2+3), the game's first odd meter, 5 s + 90 s (72 bars). Melody checks clean, no clashes; −11 LUFS. Verified by numbers only; **not listened to**.
- The user's verdict on both: "ninguno de los 2 me convence": the melody feels forced and does not fit the song's flow; the rhythm and the instrumental are very good.
- v2: same instrumental, new melodies that sing, the instrument hand-over every 2 bars instead of every note; previews `v2_*` with and without melody ([why](music-guide.md#why-my-melodies-come-out-forced-measured-2026-10-31-the-user-your-problems-are-always-in-the-melodies)). Pending the user; not listened to.
- v2 had "the same problem" for the user. Who wrote the melody seems to matter: the user asked for a fresh agent with no context ("that usually works"; the jungle and mountain sets were also delegated). It studied all the music, never saw the rejected attempts, and wrote **Obsidiana**: a fire bulería in a 12-step bar 3+3+2+2+2 (the tail rises, then strikes three times), A minor with the Andalusian cadence, dark turn B♭ → E; Spanish guitar, palmas, castanets, taiko, Crystal accents over slap bass and chip drums; 12 s + 114 s (76 bars). Its finding: the melody's rhythm IS the groove's rhythm.
- **The user chose B "picado" (riff-style melody), but with another lead instead of the overdriven guitar, "maybe a classic NES one"** → offered the 2A03 pulse and the VRC6 saw alone; **the user chose the saw** (`B_LEAD=sierra`, the default; `pulso` = rejected, was installed in 0.5.120). Rejected: A "saeta", C "tres colas". Verified by numbers only; **not listened to**. To judge by ear: the loop seam (jump 2.1× a section downbeat, a band attack after a quieter bar).

## The slap bass in every boss theme (0.5.44)

- The user: "re-render every boss theme (except Resaca and La Polilla) with this bass I love so much instead of their
  rotten basses". `tools/music/slap.py` renders Resaca's GM Slap Bass (`final_fall.render_bass`'s sound: TimGM6mb,
  program 36, fluidsynth) from notes in SECONDS, so any generator can use it. Each boss generator's `bass()` now feeds
  it the SAME notes the triangle played (and drops the pulse that "drew" the bass an octave up, `bdef`), at the same
  mix level: `crab_tantrum.py` (normal, gloomy), `crab_icy.py`, `verity_boss.py`, `mirror_boss.py`,
  `worlds_nes.py` (`boss=True` tracks: snowball_boss, gummy_king_boss, evil_ship_boss; the island tracks keep the
  triangle) and `mirror_chase.py`, where the slap replaces BOTH DnB layers (the sub and the reese): it plays the
  reese's 3+3+2 hits where there are any, the sub's long notes elsewhere, in the sub's register (F#1…), so the drop
  keeps 43 % of its energy under 120 Hz (was 55 %). Bass share of the energy is unchanged (21-24 %; mirror_chase 37 %
  vs 45 % sub + reese). Previous files archived in `FlappyMonster_originals/music/versiones/jefes_bajo_triangulo/`.
  Not listened to.

## El Groove (`tools/music/slap_boss.py`, boss track `groove`)

- 2026-10-26: the user asked for "a new theme whose main instrument is the slap bass, with accompaniment, a boss
  track; I have almost nothing thought about what it will be, I want to hear it to get inspired". Written as a
  mockup: E minor (the bass's open low string), 150 BPM funk; the slap plays the melody (thumb on the lows, POPS an
  octave up at velocity 122, ghost notes at 48), chip drums with a funk groove, offbeat VRC6 stabs, a 16th "scratch"
  on a 12.5 % pulse, an N163 pad, band hits closing phrases, a sparkle doubling the pops two octaves up in the climax.
  Form: intro 8 (bass alone 4, then the band) · A 16 (4-bar riff i–i–VI–VII climbing chromatically to E) · B 16 (the
  bass sings higher over iv–i–VI–V) · SOLO 8 (stop-time: a band hit and silence, bass licks with the blue note) ·
  build 8 · climax 16 · return 4. Energy: bass 35 %, drums 50 %. The user: "Holy cow, the best track in the game by
  far, a real work of art" → installed as `groove` (0.5.45) and a boss was designed for it, [The Groove](../bosses/groovecrab.md),
  whose attacks follow this score. Not listened to by me.
- 0.5.46: the user: "the music during its fight should be heard more (here it IS important)" → mastered at −9.5 LUFS
  (was −10.5) and `levels.py` gives `groove` its own target, −9.5 in game (bosses −13).
- 0.5.54, the user: Groove Island used the coast level track; "a remix of that theme, much livelier, with different
  instruments and above all the beautiful, rich slap bass of the Groove theme" → `groove_island.py` (`costa_groove`):
  Calipso's melody and chords, F major, 132 BPM (Calipso 122), funk drums + shaker, offbeat stabs, brass hits, pad in
  the bridge, an 8-bar slap-bass solo with stop hits, the melody doubled in the last return. Numbers: 109 s (intro
  7.3 + loop 101.8), −11.5 LUFS, energy bass 34 % · lead 15 % · drums ~47 %, 0 bass notes of an 8th or longer at a
  minor 2nd / tritone from their chord. Not listened to by me.

## Mega Mashup de los Cangrejos (`tools/music/crab_mashup.py`, track `crab_mashup`)

- 2026-10-27, the user: "a mashup of the 4 giant-crab boss songs, remixed, more epic, faster, boss-like", for a
  special EVENT: a battle synced to the music (each crab's part = fight that crab); music first, battle later.
  Built from the generators' own notes (no new melody except the music box's long-note line in the finale and one
  bass bar back to D minor): D minor, because Groove's riff (i–i–♭VI–♭VII in E) IS the harmony of Tantrum's war chant a
  tone up. Form: intro 4 (tribal) · TANTRUM A + war chant (a breath on the last beat) · GLOOMY legs bridge + A (hollow
  voice, half time, the pause) · ICY B + chorus · GROOVE in E minor (the key lift: 4 stop-time bars, slap alone between
  band hits, then the band) + its B · FINALE 16 (all four: war chant over the slap riff, legs underneath, music box on
  top the second time) · Tantrum CODA back to D minor (D major → B♭) with la llamada → loop. Each section is measured
  and set to its target level (`DYN`): −9.9 LUFS Tantrum → −7.8 finale; Gloomy and Icy B breathe (−11/−12).
- v1 at 190 and 180 BPM (everything at one tempo). The user chose 180 but found the GLOOMY legs "too fast and strange"
  and the GROOVE slap "very very fast" → v2: each crab at ITS OWN tempo (`SEC_BPM`: Gloomy 144 = its approved theme,
  Groove 150 = its original; Groove accelerates 160-170 in its last two bars into the 180 finale), and the finale's
  riff without ghost notes. Approved and installed (0.5.57); loop 2:07. Not listened to by me.
- 0.5.58, the user: (1) the GROOVE section "does not bring out the best part of its theme and is a bit odd" (it was
  4 stop-time bars with the slap alone + 4 band bars of its A, then its first B) → it is now the Groove theme's own
  CLIMAX, verbatim in form (`slap_boss.py` section C: R1 R2 R7 R8 R1V R2 R7 R8 + B9 B2 B11 B4 B5 B6 B7 B16, Em Em C B
  ×2 / Am Am Em Em C C B B): stabs on every offbeat, scratch, pad, the sparkle doubling the pops, the climax's extra
  kick — the part the user called a work of art. (2) the move from the FINALE into the CODA was "abrupt, and the
  ending is bland and does not fit" (the whole band changed at once to the Tantrum's tresillo, marimba and plain slap,
  and the harmony jumped D major → B♭) → the finale's last chord D major now becomes D MINOR (the slap climbs C#→D)
  and the coda keeps ALL FOUR playing: the Groove riff a tone down (Dm Dm B♭ C · B♭ C · Dm with the blue note), the
  war chant in D, the legs, the music box (first half of its line), the finale's drums; then the Tantrum coda's
  ♭VI–♭VII–i climb with everyone (marimba back from bar 5) and a last STOP bar: band hit, tribal drums like the
  intro, the slap's riff cell and la llamada → back into Tantrum A. Section loudness: Groove −9.5 / −8.9, finale
  −7.9, coda −7.8 (was −8.4 with the drop). Mix: the stem gains are now FROZEN at the approved v2's values (`G_V2`):
  `GN.level` measures each stem relative to its own peak over the whole track, so changing the Groove and the coda
  had moved the Tantrum / Gloomy / Icy mix (Tantrum bass 28 → 19 %); with the freeze those three sections are
  identical to v2. Preview of the Groove block alone: `crab_mashup_180bpm_groove.ogg`. Not listened to by me.
- 0.5.61, the EVENT's adaptive music (`PIECES=1`, [crab-mashup](../bosses/crab-mashup.md)): the user wants each crab to
  last as long as the player takes, so the song is split into pieces — one LOOP per crab with the parts the user
  picked, in the user's order (Tantrum: A → war chant → tribal bridge · Icy: thaw B → chorus C → breath K · Gloomy:
  legs bridge → war chant in the cave · Groove: stop-time solo → riff A → climax), a CUT POINT every 4 bars, a 4-bar
  SEAM per change (a band hit on the chord that is sounding — it covers whatever is cut — then the next crab's world:
  music box and bells → Icy; the tempo falls to 144 and the legs creep in, with the pause → Gloomy; the slap alone with
  the hats → Groove, E minor; an accelerating snare and a noise riser 150 → 170 → final), the FINAL at 170 in four
  variants (same notes and timing; the active crab in front: Tantrum saw + marimba, Icy music box all 16 bars + shimmer,
  Gloomy hollow voice on the chant + both legs patterns, Groove slap + sparkle on every pop) that switch at any cut
  keeping the bar, the END (the coda with a held D minor chord instead of la llamada) and the OUTRO (the Groove riff,
  soft). The event intro is 8 bars (tribal, then stabs and a roll into Tantrum). New styles: `bridge`, `icy_breath`,
  `groove_solo`, `groove_riff`, `seam`, `outro`. One master gain for all pieces (measured on one lap of each loop + a
  final); loops are seamless (tail folded), one-shots cut at their last bar with a 6 ms fade (the end keeps its ring).
  Numbers: Tantrum −9.7 · Icy −10.2 · Gloomy −11.7 · Groove −9.2 · seams −8.4…−11.2 · finals −7.8/−7.9 · end −7.8 ·
  outro −12.8 LUFS. The linear `crab_mashup` is unchanged. Not listened to by me: every join has a preview
  (`piezas/union_<crab>_compasNN.ogg`, `final_variantes_fin_y_salida.ogg`).
- 0.5.63, the user: "the last part of the Icy section, the bass is out of tune" → in its breath (K: B♭ C Dm Dm Gm B♭ C C)
  the bass played the Tantrum riff cell (root, 4th, minor 3rd) — a D minor shape — over major chords; it now plays
  root, root, 5th, the chord's own 3rd, root. Not listened to by me.
- 0.5.64, the user: (1) the crab loops were "too short (except the Groove's), too repetitive or not a good loop — they
  don't end as they start" → ~1.5 min each, with more of each theme and in the order its own theme goes, ending the
  way the theme returns to its start: Tantrum 64 bars (A · A′ · chant · chant′ · tribal bridge · A″ with the chant's
  band · chant″ · its coda with la llamada → A), 85 s · Icy 68 (A · A′ · thaw · chorus · breath · A″ with its music-box
  counterpoint · thaw · chorus · coda), 91 s · Gloomy 56 at 144 (legs bridge · A · A′ · chant · chant′ · A″ · coda, all in
  the cave), 93 s · Groove 56 at 150 (solo · riff A · its B section — new style `groove_bsec` — · climax), 90 s. Loop
  point steps ≤ 0.8 dB; 0 long notes off their chord. (2) "each crab's part in the final is repetitive" → every final
  variant is 32 bars: the shared "todos" 16 + 16 of its OWN in the same harmony and 4-bar phrases (Tantrum: the war chant
  with its tresillo slap, marimba and toms · Icy: the music box's long line on voice and bells, ice bells, shimmer,
  choir · Gloomy: the chant in the cave, hollow voice, both legs patterns, the pause · Groove: the stop-time slap solo,
  then its climax riff), so a switch at any cut still fits. (3) "the boss music sounds louder than it should: the
  icicles, the player being hurt and other effects can hardly be heard" → `levels.py`: bosses −14 in game (were −13),
  the final boss −13.5 (−12.5), the Groove and the Mega Mashup −12 (−9.5; the adaptive pieces get it through
  `cues.json` volume 0.75). Not listened to by me.
- 0.5.79, the user: the Temple (Giant Rhino Beetle), the Groove and the Mega Mashup still drowned important effects →
  `levels.py`: `templo` −16.5 in game (was −14), `groove` and `crab_mashup` −15.5 (were −12); the event's adaptive
  pieces follow (`cues.json` volume 0.50, was 0.75). Not listened to by me.
- 0.5.65, the user: "a slight discontinuity" in the Groove loop of the Mega Mashup. The file joins cleanly (the
  sample step at the wrap is below the music's own p99) and the player did not re-seek (counted: 0 in a real-time
  lap); the jump was musical — from the full climax straight into the stop-time solo, which its own theme never does
  → the loop ends with the theme's RETURN (4 bars of riff with the band, climbing chromatically to the solo's E):
  60 bars, 96 s. Also: in single player the AUDIO is now the master clock of the event (`CM:syncAudio`), so a game
  hitch can never make the music re-seek; online the re-seek tolerance is 0.2 s (was 0.12). Previews of every loop's
  join: `piezas/vuelta_<piece>.ogg`. Not listened to by me.

## The jungle set (`tools/music/jungla_nes.py`: `jungla_1`, `jungla_2`, `jungla_bonus`)

The user (2026-10-28): the jungle's 2 level tracks and its bonus, "following the pattern and motifs of the beetle's
theme and the musical inspiration of the rest of the game, but with jungle instruments" — and, mid-way, "it's not
always necessary to follow the house style: you can always create an original theme". A/B previews for the two level
tracks (one closer to the house, one more original); the user chose the ORIGINAL one both times. Verified by numbers
only (melody checks clean: no long notes off the chord, no loose notes, no clashes); never listened to by me.
- `jungla_1` "Corazón de la selva" — chosen **B "dos flautas"**: F minor, 138 BPM, intro 7.0 s + loop 97.4 s (56 bars:
  A · A' · B · C · K · A'' · C'). GM pan flute with the N163 flute quietly an octave below, hemiola rhythm (a note every
  3 sixteenths); the ocarina in parallel thirds below in A'' / C'. C = the beetle RIFF at its own pitch over A♭ (marimba +
  kalimba, as in the boss) answered by own phrases; K = a drum circle; la llamada at 0:47; dark turn G♭ (♭II); the
  toucan accent. Rejected: A "liana" (N163 wooden flute, house style).
- `jungla_2` "Río de tambores" — chosen **B "balafón"**: B♭ dorian in 12/8 (the game's first compound-time track, on the
  African bell 2-2-1-2-2-2-1), dotted quarter = 120, intro 8.0 s + loop 96.0 s (48 bars). GM marimba lead rolled on
  long notes, kalimba an octave up. R "the beetle's shadow" (0:56): 8 bars in 4/4 at the same beat with the boss's drum
  pattern and the riff head in sequence, then back to 12/8. The night-bird accent. Rejected: A "pulso" (2A03 pulse).
- `jungla_bonus` "Lianas": A♭ mixolydian, 160 BPM, intro 6.0 s + loop 60.0 s; pulse lead + marimba; the solo "selva"
  (taiko calls, conga answers, tuned log drums in 3s against surdo quarters, the riff rhythm struck in unison).
- `templo_escarabajo` (the only jungle level so far) plays `jungla_1` outside the arena (was `costa_1`).
- To judge by ear: whether the literal riff in `jungla_1` sounds too much like the boss; the 12/8 → 4/4 → 12/8 switch;
  the flutes against the chip; the accents are very quiet.
- `map_jungla` (2026-10-28; the user: "create its remix of the world-map theme"; verified by numbers only, never
  listened to): the SEVENTH arrangement of "Rumbo a las islas" (`worldmap_nes.py jungla`) — the same melody, chords,
  tempo and 24 bars; the file is exactly 2 116 800 samples like the other six (bar 9 at the same sample in all seven:
  A/B `FlappyMonster_pruebas/musica/mapa/map_costa_a_jungla_compas9_AB.ogg`). Pan flute (+ N163 flute below), marimba
  balafón, kalimba, triangle bass, congas / shakers / taiko; leitmotif = the toucan in bars 4, 8, 12, 20, 24 (chord
  tones only; no m2 / M7 / tritone against the melody in any layer). −11.5 LUFS (volume 0.71, like the bright maps);
  lead 36 % of the energy. Attack envelopes land 1.5-6 ms after the chip arrangements' (the soft GM attacks; between
  the other six it is 0-1.5 ms). To judge by ear: the flute's balance, the switch from another island, the toucan's level.

## The Frozen Mountains set (`tools/music/montana_nes.py`: `montana_1`, `montana_2`, `montana_bonus`, `map_nieve`)

0.5.100: the frozen island was split in two — LAS MONTAÑAS HELADAS (world `nieve`, the Snowball) and LA COSTA HELADA
(`costa_helada`, the Icy Mega Crabby). The user: the existing ice tracks (`nieve_1`, `nieve_2`, `nieve_bonus`, ids kept)
and the old map arrangement go to the COAST (the map one is now `map_costa_helada`, still `worldmap_nes.py`); the
MOUNTAINS get a new set "with the same motifs as the frozen island but original themes", with "more original, 'icy'
instruments" (the rest of the islands will be modernised later). Verified by numbers only; **never listened to by me**.
- Motifs reused, each over its own chord: the head of the Winter Fallympics music-box motif (note, octave up, step
  down) opens `montana_1`'s chorus over IV, as in `nieve_1`; the 1:48 phrase's "three rising 8ths + long note" is the
  climb of `montana_1` B and the answer of every `montana_2` phrase; its closing "three repeated dotted notes + a
  leap" is the GUST that opens every `montana_2` phrase, a 16th late (the Snowball boss riff's cell); the map's
  falling bells are the avalanche cascades and the bonus solo's icicles; jingle bells; the music box an octave up
  (now celesta / glockenspiel); la llamada once per track. New accents: the YODEL (5th low · 3rd a sixth up · 5th ·
  root up; chord tones only) and, in `montana_2`, a chip HOWL (hollow N163 voice sliding up to the chord's 5th).
- The cast is GM ("icy", GeneralUser GS banks and drum kits through `montana_nes.Rec`): celesta, glockenspiel,
  vibraphone, music box, Crystal, Ice Rain, bowed glass, Halo, choir, Voice Oohs, harp, pizzicato, tremolo strings,
  timpani, concert bass drum, brush / orchestral kits, jingle bells, bell tree, wind, reverse cymbal, solo French horn;
  the chip cast stays underneath (triangle bass, DPCM kick and snare, noise cymbals, N163 pad and howl). The B variants
  add the house's first REVERB ("frost": a synthetic decaying-noise response, folded into the loop like the tails).
- A/B previews (`FlappyMonster_pruebas/musica_montanas/`); THE USER'S PICKS (2026-10-29), installed in
  `assets/music/worlds/montanas/`: `montana_1` = **B "glaciar"** (Crystal + choir on long notes, Ice Rain in 3+3+2,
  bowed glass / Halo, orchestral kit, horn yodel, reverb, its own 8-bar AVALANCHE section; D major, 144, intro 6.67 s +
  loop 93.3 s = 56 bars); `montana_2` = **B "coro"** (Voice Oohs + glockenspiel an octave up, synth-mallet swirl of 6
  notes against the bar, choir in B, wind, reverb, the EYE of the storm section; B minor, 128, 7.5 s + 105 s = 56
  bars) "but without the delayed-notes effect" → REMOVED in B: the howl's echo (`GN.delay`, three repeats every
  0.33 s — the only delay layer B had); the gust's 16th-late rhythm and the reverb stay (to confirm with the user);
  `montana_bonus` = **A "carámbanos"** (glockenspiel + chip pulse, pizzicato offbeats; E♭ major, 160, 6 s + 60 s);
  the map = **A "carillón"** → `map_nieve` (exactly 2 116 800 samples like the other seven; the old one is
  `map_costa_helada`). Rejected: `montana_1` A "carillón", `montana_2` A "flauta", bonus B "polca", map B "glaciar".
- Levels: `cumbres_escarcha` and `lago_helado` (outside the boss zone, which keeps `snowball_boss`) play `montana_1`,
  `torre_viento` `montana_2`; the coast's levels keep `nieve_*`. `montana_bonus` waits for the mountains' bonus level.
- Numbers: melody checks clean (no long notes off the chord, no loose notes, nothing off the scale; 47-54 % of notes
  off the beat), no m2 / M7 / tritone clashes ≥ an 8th with any layer, lead 13-19 % of the energy (map 36 %), loops
  exact bar counts with seams below an ordinary downbeat's jump. To judge by ear: whether the GM cast sounds icy and
  modern, the reverb, the choir and horn levels, the gust against the Snowball boss, the map switch between islands
  (GM attacks land 0-6 ms after the chip arrangements').

### `montana_2` on time (2026-10-31)

The user: "en general es perfecto y muy bueno, lo único malo es que algunos instrumentos tienen un efecto de que 'llegan
tarde' y se superponen o melodías que suenan fuera de tiempo... ¿se puede quitar y 'normalizar'?". Answers the open
question above about the gust. Only `montana_2` B changes; the same melody notes, harmony, form and lengths (7.5 s + 105
s, same LUFS). What each layer did, measured one note at a time, and the fix (`on_time_stems` in `montana_nes.py`):
- **Late, slow attacks:** half volume after 318 ms (choir), 205 ms (bowed glass), 188 ms (tremolo strings), 50 ms (Voice
  Oohs, against a glockenspiel at 4 ms an octave up); the concert bass drum +12 ms. Each layer is now advanced by its own
  attack, measured from the instrument: choir 144 ms, glass 164, tremolo 95 (pads to 1/4 of their peak on the grid), lead
  25, the rest 3-18. The pads still swell, so they reach full volume after the beat.
- **Overlap:** the synth mallet swirl played 16ths (117 ms) with a 549 ms tail, the glockenspiel 584 ms, glass 1 269 ms.
  Now every note or chord of the lead, its doubles, the swirl and the pads stops when the next one enters.
- **Reverb:** off everything rhythmic; only choir and glass keep the frost (its tail on 16ths is heard as late notes).
- **Written late:** the gust (1 5 9 13, "a 16th late") now sits on the beats (0 4 8 12), which also takes the melody
  off-the-beat share from about half to 34 %; the swirl's 6 notes against the bar, whose accent drifted, became an
  8-step pattern with the accent on the beat. These two are composition changes, the swirl's "wind" idea is gone.
- **The howl** slid a 5th over 0.27 s with a 0.17 s fade-in; now it lands in 50 ms. Chip snare and crash start on their
  exact sample like the hiss.
- A note on the loop's first beat sounds before its place, inside the intro; that part is repeated at the end of the
  loop (`wrap_pre_roll`) so it does not start abruptly when looping. The seam's sample jump is 0.42 (crash on the
  downbeat, now on its exact sample) against up to 1.13 elsewhere in the track.

Remaining: chip bass and pad still on 60 Hz frames (up to ±8 ms). Old version: `FlappyMonster_originals/music/versiones/montana_2_v1/`.
Comparison: `FlappyMonster_pruebas/musica_correcciones/montana_2_a_tiempo/`. Verified by numbers only; **not listened to**.
The user's verdict is pending.

## The icy bosses on the GM cast and the snowfall on time (`tools/music/jefes_helados.py`, 2026-10-29)

- The user: "rework a la música de la Gran Bola de Nieve y del Icy Mega Crabby de forma que solo mejore (si aplica) su
  estructura musical/ritmo y utilice las nuevas sound fonts para las melodías, percusiones y efectos". `jefes_helados.py`
  re-voices `snowball_boss` and `crab_tantrum_icy` WITHOUT touching their composition: `worlds_nes.EVENTS` /
  `crab_icy.EVENTS` (opt-in; `None` = output unchanged) capture every note, drum hit and the mix, and each layer is
  replayed on GM instruments with the same notes and levels (same melodies, harmony, key, tempo, form, intro + loop
  sample-exact; the Crab Mega Mashup only reads melodies / chords from `crab_icy.py`). Added: GM drums hit by hit
  (orchestral snare, jingle bells, cymbals; chip toms → timpani tuned to the chord; concert bass drum), a tuned timpani
  roll doubling every entry roll, reverse cymbals into sections, the frost reverb; the note echo removed.
  Verdicts: (1) "están bien, pero en ambos se debe optar por un instrumento diferente para la melodía principal: el de
  la Giant Ball le quita potencia, y al Crabby lo pone algo tropical" (Crystal / vibraphone + steel drum leads) → three
  lead options each (`OPCIONES=1`); (2) then "volver a usar los instrumentos chiptune para las melodías principales de
  ambas canciones; de esa manera se conserva la esencia original del juego" → `LEAD_CHIP=1`: the installed chip voice
  (snowball: 2A03 pulse; crab: N163 soft voice + its pulse octave in the last chorus; in the crab's breather the GM
  "Voice Oohs"), dry, at the original lead level, the rest GM. Previews only (`FlappyMonster_pruebas/musica_jefes_helados/`),
  waiting for approval. Verified by numbers only; **not listened to**.
- The user (same day): "Retirar efecto eco en instrumentos de fondo y hacer que los 'shakers' que hacen de 'nevada' en
  todos los niveles que lo usen suenen bien, es decir, a tiempo: actualmente noto que van a destiempo para dar alguna
  especie de efecto, pero no termina de quedar bien con el resto del juego (esto no solo incluye estos nuevos temas
  remastered, también los anteriores)". Found by numbers: the chip NOISE channel placed every hit on the nearest 60 Hz
  driver frame, up to ±8 ms off — the sleigh bells in 16ths came out uneven (at 148 BPM, 100 and 117 ms apart; at 186,
  67-83 ms). Fix: `famicom.Noise.exact` (each hit starts on its own sample; same timbre), switched on for the snow
  percussion only: `worlds_nes.py` snow isles (`nieve_1`, `nieve_2`, `nieve_bonus`, `snowball_boss`: sleigh bells +
  the sleigh-shake accent), `crab_icy.py`, `verity_boss.py` (`snowball_verity`), the old snow map
  (`map_costa_helada`, whose sleigh bells also sat ONLY on the odd 16ths — now on the 8ths, the beat stronger) and the
  chip snow hiss of `montana_2`. In `montana_nes.py` the GM jingle bells, which were only on the offbeats, now play
  the 8ths (16ths in the busy sections) with the beat strongest (`jv()`), and `montana_2`'s hiss accents the beat.
  Echo: none left on background instruments in the chosen tracks (`montana_2` B lost its howl echo earlier; the boss
  reworks have none; the frost reverb is a convolution, not discrete repeats); `map_nieve`'s MELODY echo (the old snow
  map's music-box echo) was kept. Reinstalled with identical lengths: `montana_1`, `montana_2`, `montana_bonus`,
  `map_nieve`, `map_costa_helada`, `nieve_1/2/bonus`, `snowball_boss`, `crab_tantrum_icy`, `snowball_verity`, and
  `story_credits` (cut from those tracks). Before/after mp3 excerpts: `FlappyMonster_pruebas/musica_correcciones/`.
  Not changed (listed for the user): the chip `echo` layer (melody notes 3 sixteenths later) of the older
  `worlds_nes.py` tracks, the crab's own music-box echo in the installed `crab_tantrum_icy`, and the noise hats of the
  non-snow tracks and of the Crab Mega Mashup (frame-rounded like every chip hat in the game). Not listened to.

## Icy bosses: v3 → v5 and the installed Giant Snowball (2026-10-29)

- After "retirar efecto eco en instrumentos de fondo" / the snowfall shakers "a tiempo" (meant for these two bosses):
  v3 measures every GM layer's attack in the rendered audio and advances it by its own fluidsynth delay (the concert
  bass drum landed +10.7 ms late under the chip kick, the pizzicato +12, the shaker +15; now all within ±0.5 ms of the
  grid in median), sends notes at 0.1 ms resolution, removes ALL reverb, the chip layers doubling a GM one (heard as
  flams) and same-instant double hits. v4 (the user: "mejor quítales el shaker navideño a ambas y normaliza/nivela los
  instrumentos/efectos para que suene más parecido a la mezcla original"): no GM jingle bells nor shaker; each layer at
  its original layer's energy relative to the lead and a 5-band EQ toward the original's band balance (`REF_BANDS`).
- **`snowball_boss` v4 APPROVED and installed**: `worlds_nes.py snowball_boss` now runs `jefes_helados.py` with
  `INSTALL=1` (the composition is still `worlds_nes.py`'s; `CHIP_ORIGINAL=1` = the old chip render). Same intro + loop
  lengths; `story_credits` re-cut (same length).
- `crab_tantrum_icy` v4 was not ready — the user, "MUY importante": "aún hay como campanillas que suenan con eco o
  reverb que malogran la experiencia sonora del juego". Fluidsynth's own reverb / chorus were off all along
  (`-R 0 -C 0`, also in the Frozen Mountains renders); the tail was the GM bell samples themselves: the GM music box
  rang 0.78 s, the Christmas Bells 0.97 s and the marimba 0.48 s, at 186 BPM over the next 2, 4 and 5 notes. v5: the
  chord chimes and the music box are the installed track's CHIP voices again (dry, without the old music-box echo; one
  channel, each note cuts the previous: 0.10 s and 0.32 s), and the marimba is a `damped_line` (every note stops when
  the next one enters). Preview `lead_chip_v5/`, waiting for the user. Not listened to.

## The Icy Mega Crabby, final: the culprit found by stems (`crab_tantrum_icy`, 2026-10-29)

- The user on v5 (chip music box / chimes back, damped marimba): "Prácticamente lo ha dejado como el tema original.
  Lo único necesario es encontrar cuál es el instrumento culpable y cambiarlo, no quitar todos los efectos de toda la
  canción." → v4 split into STEMS, one per instrument exactly as it sat in the mix (`jefes_helados.py STEMS=1
  SUB=lead_chip_v4` → `FlappyMonster_pruebas/musica_jefes_helados/crab_v4_capas/`, 17 layers + the mix; they sum to the
  mix). He listened and named it: `05_campanillas_christmas_bells` (GM Christmas Bells, bank 12 prog 10, the chord
  chimes on the 3+3+2 figure) — "DESTRÚYELO". LESSON: when the user hears "echo" in a dense GM mix, give him the stems
  and let him point; don't strip effects track-wide.
- INSTALLED: v4 minus that layer, nothing else changed — the other 16 layers exactly as they entered the v4 mix, summed
  and mastered the same way (same LUFS target and ceiling; subtracting the already-mastered stem left 1.07 peaks).
  `crab_icy.py` now calls `INSTALL=1 jefes_helados.py crab_tantrum_icy` (`CHIP_ORIGINAL=1` = the old chip render); the
  composition, melodies and chords stay in `crab_icy.py` (the Crab Mega Mashup reads them; harness `mashup_rules` OK).
  Intro 227 612 + loop 3 869 420 samples (unchanged), −9.9 LUFS. Not listened to by me.

## The film scores for any number of shards (`tools/music/story_music.py`, 0.5.99)

- The jungle boss got a shard (8 shards, 7 bosses) and the user asked that neither the cinematic nor its music be
  hard-coded ("si algún día decido añadir un pack de expansión con más mundos y bosses, no requiera reescribir todo
  esto"). `story_music.py` now reads `assets/story/shards.json`: the one-by-one scenes last `beats` + `plus` per boss
  / shard (`scene_beats`, = `Film.beats`), and the per-shard material is generated: `scatter` = one bell per boss
  walking the A harmonic minor scale down to G#; `fury` = `fit()` of the old roots A A# C D E F (a seventh root, B, goes
  into the widest leap); `pieces` = `rise(n)` (the major scale up, the last on the top tonic; 8 → the full octave) with
  each note's I / IV / V chord; `shrink` = one map-theme bar per two bosses then the dominant; chase / lair = `fit()`
  of the six rising bells spread over the same span. With 6 bosses it reproduces the old notes exactly.
- Regenerated `story_intro` (51.8 → 53.4 s), `story_ending` (52.5 → 54.8 s), `story_chase`, `story_lair` (same
  lengths). Verified by numbers only (length = film, −13 LUFS, energy per scene): **NOT listened to**.

### `map_flappy` "Cielo abierto" (2026-11-08, Plan 5d task 5): the Flappy zone-map theme

- The user asked for an original map track for the Flappy campaign (until now `FlappyMapState` played `menus`).
  `tools/music/mapa_flappy.py`: D major (like `flappy` "Aleteo", the Valley's level theme, but its own piece), 108 BPM,
  A · B · A = 24 bars = 53.3 s, one seamless-loop file (no intro, like the world map). It opens with **la llamada in D**
  (A–D–F♯–A, repeated higher in bar 5); the dark turn is G minor in B (as in Aleteo). Leitmotif at the end of bars 4, 8, 12, 20, 24
  (steps 10-12; mostly where the melody rests, in bar 12 it overlaps the lead): the flap, ta-ta-TA on chord tones.
- Two variants, **verified by numbers only, NOT listened to; the user chooses A or B**: **A** (installed provisionally)
  = house style (singing 25 % pulse, 12.5 % pulse an octave up in B, hopping triangle bass 1-5-8-5, offbeat chords, light
  drums); **B** = a more original take (N163 flute-bell lead with a sky echo, triangle half notes, an ascending bell
  arpeggio "updraft", no snare, only a soft kick and long quiet noise as wind). Numbers: both −11.5 LUFS master
  (−14.5 in game, volume 0.71), peak 0.80; energy A: lead 32 % (+ octave pulse 4 %), bass 20, kick 16, motif 13; B: lead
  40, bass 25, arp 25. Only 25 % of the melody notes are off the beat (calmer than the 56-76 % of the level tracks:
  deliberate for a map). Previews with the loop twice + `LEEME.txt`: `FlappyMonster_pruebas/musica/mapa_flappy/`.
  Install the other with `INSTALL=1 MAPA_FLAPPY=B python3 tools/music/mapa_flappy.py`.

### `flappy_pantano` "Burbujas en el Lodo" and `map_flappy_pantano` "Niebla Verde" (2026-12-22): the Swamp, Flappy zone 2

- Brief: the zone had the Valley's music. A level theme that keeps moving (you always fly forward), murky, playful, sly and bubbly, not sad or horror, unlike "Aleteo",
  the jungle and the caves; and a calm zone map in the same musical world, as "Cielo abierto" is to "Aleteo". The boss keeps its track. Composed by a fresh agent (`tools/music/pantano.py`).
- **The motif, "the bubble":** a note wriggles in the mud (B♭-A-B♭, the note and its lower neighbour), breaks loose upwards and falls back. In the level it moves on the zone's own
  rhythm, 4+3+4+3+2 (steps 0 · 4 · 7 · 11 · 14: a step that sinks and pulls the leg out), shared by melody, bass and kick; in the map the same shape in notes twice as long.
- **Harmony:** G minor, which no level track used, with C MAJOR as its IV (the sly colour) and D7. The one dark turn is A♭ (♭II): bar 6 of N in the level, bar 6 of B in the map.
- **Level form, 126 BPM, intro 4 + loop 64 bars (7.62 + 121.90 s);** every part is something of the swamp: A (ends as a question) · A' (closes; banjo and pad enter) · B above the mist (B♭ major, long notes)
  · **M "the mud holds you"** (the bassoon leads over band stops, the clarinet tries to get out, each try reaches higher, the fourth escapes: the mashing as form)
  · **C the chain of bubbles** (chorus: the chords themselves climb, Gm · B♭ · C · E♭) · **N the mist** (almost no drums, the map's voice, 3.4 dB quieter) · A'' (bassoon countermelody) · C' (octave, everything; its last
  D7 bar walks down to A, one step from the B♭ that opens the loop).
- **La llamada** once in each, in B♭ (F-B♭-D-F) on its own chord: the level's bar 8 of B, in the zone's rhythm (loop 0:43.8); the map's bar 3 of B (0:24.0).
- **Cast:** GM clarinet with an N163 reed under it, bassoon, banjo (low-passed), pizzicato and güiro (the frog) over triangle, DPCM, noise and the N163 pad. The accent is the BUBBLE (a round N163 note that slides up into
  5th · root · 3rd, chord tones, only where the melody rests). On time: the driver runs at a rate where a 16th is whole frames (as in `tutorial`) and each GM layer is advanced by its own measured attack.
- **Two variants, same composition:** A "clarinete" and B "chip" (the lead is the 2A03 pulse, chip bassoon). `INSTALL=1 PANTANO=A MAPA_PANTANO=A` installs the other.
- **Verdict (the user, 2026-12-22, after listening): "Me gusta la música B".** B installed in both tracks (0.6.18).
- Numbers of A (**verified by numbers only, NOT listened to**), level / map: melody chord tones 82 / 85 %, by step 44 / 43 %, repeated 2 / 2 %, long 33 / 55 %, off the beat 62 / 31 % (the map calmer on purpose: `map_flappy` has 25);
  no loose or long non-chord note, no clash with any voice. Energy: lead 16 / 37 % (`map_flappy` 36), drums 44 / 12, bass 26 / 32. Ogg −10.9 / −11.4 LUFS, no clipped sample, exact lengths; −14.5 in game.
  Attacks of phrase A shared with the other themes: at most 71 % (`pradera_2`), 45 % on average, 29 % with `jungla_1`.
- Fixed on the way by the checks: a first version was too stepwise (55 %) and shared 79 % of `costa_1`'s attacks (it moved on 3+3+4+2+4); the bass passed through F under D7; two runs of 8-9 intervals matched `jungla_1`
  and the borrowed theme in `final_fall` (now at most 7, by chance); the map had 0.15 s holes of pure silence before some bar lines.

### `tutorial` "Primeros pasos" (2026-11-10): the TUTORIAL level's theme

- Brief: warm, friendly, playful, patient; it plays while the player reads signs, so it must sit under reading and survive a stay of several minutes.
  Tied to no island and with no boss or story motif. Composed by a fresh agent from the guide and the verdicts in this file (`tools/music/tutorial.py`).
- **E♭ major, 105 BPM, a light swing (60/40), intro 4 + loop 64 bars (9.14 + 146.29 s).** The idea is a STROLL: the triangle bass walks in quarter notes (root, 3rd or 5th, a step
  into the next root, never m2 / M7 / tritone against the melody), which the game had not used, and the melody is one 2-bar cell in sequence (a soft 3+3+2 climbing a sixth; the answer falls a third and
  climbs by step). Soft N163 flute lead, music box, rounded pulse off-beats (low-passed at 2.4 kHz), an N163 pad, a very light kit.
- Form, eight 8-bar phrases, each extending in its own way: A · A′ (higher close, pad enters) · B (own theme in long notes, on IV) · A″ (the melody on the music box an octave up) · C "the reading corner"
  (no drums, half-note bass, long music-box notes) · D **"now you"** (the flute teaches a bar, a thin pulse repeats it, and shows off on the last one: the tutorial's idea as form) · A‴ (densest, grown by layers) · the way back
  (the cell, quieter, down to the opening texture; its last bar is the intro's last bar, so intro → loop and loop → loop arrive the same way).
- House rules: la llamada once (B♭–E♭–G–B♭, music box, bar 3 of C, on its own chord); the one dark turn is A♭ minor in bar 2 of C (C → C♭); the accent is the WINK (8-5-8, a short N163 bell, chord tones only) where the melody rests.
- Numbers (**verified by numbers only: NOT listened to**): melody chord tones 82 %, by step 44 %, repeated 2 %, long 29 %, off the beat 59 %; no loose non-chord note; no bass / melody clash. Energy: lead 19 % (over the ≤ ~17 % rule, within what calm tracks get), bass 26, pad 15, off-beats 18.
  Accompaniment minus melody at 1-5 kHz: −1.9 to −11.5 dB per phrase. Master −11.6 LUFS, loop −11.4 after encoding; `levels.py` volume 0.64 → −15.3 in game (`CALM`). No 7-note interval run is shared at length with another track's MIDI (one 7-gram each in `pradera_bonus` and `volcan_2`).
- Only one version exists (the guide suggests variants; one was asked for). The melody's feel, the swing and how it sits under the signs need the author's ear.
- **The user's verdict (first listen, 2026-11-10):** "El tema del tutorial está muy bueno, el único problema es que lo noto como a destiempo o algo así." Composition, melody, form, cast and mood stay; only the time feel changes.
- **Cause, measured voice by voice:** the swing. `bal()` moved every off-beat 8th 57 ms late (0.4 of a 16th) and every odd 16th 29 ms, while the walking bass and the pad sit on the beat and stayed straight: 100 % of the off-beat chords, all the off-beat hats and 63 % of the melody notes
  were off the straight grid (bass and pad 0 %). Written 16ths lasted 171 or 114 ms depending on where they fell, so the straight-16th 3+3+2 cell came out 3.2 + 3.2 + 1.6. In the decoded audio (onset strength folded on the beat) the "and" peaked +59 ms after where the 6 tracks compared have it (`map_flappy`, `map_pradera`, `pradera_1`,
  `pradera_2`, `costa_2`, `cuevas_1`, all on the grid). 60/40 is between straight and triplet, and no other track in the game swings. The music box's echo (3 straight 16ths) also landed 29 ms off the swung grid.
- **Second, smaller cause:** chip voices were rounded to the 60.0988 Hz driver frames (error up to ±8.3 ms, so quarters of the bass 566 or 582 ms) while kick, snare body and noise are sample-exact, the same fault the user heard in the snow bells (`Noise.exact`, above).
  **Not causes:** attacks (flute 64 % of peak on its first frame and full in 2 frames; kick and snare reach half in under 1 ms); the seam (intro exactly 403 200 samples, loop 6 451 200, both before and after; the game's intro → loop switch is shared by every track, `Sound.update`).
  Left alone: the accents. On-beat vs off-beat onset strength is 0.97 (now 0.95; `map_flappy` 0.96, others 1.17-1.55) because the rim is on beat 4 only; that is the composition, and it was not what the numbers pointed at. If the track still feels loose, try the rim on beats 2 and 4 in `TEXT` (phrases A, B, V; D and A‴ already have it).
- **Fix (`tutorial.py` only, two lines of substance):** `SWING = 0` (the mapping stays, so a swing can be tried again by changing that number), and this track's driver runs at 63 Hz (`F.FRAME_S = 700` samples), so a 16th is exactly 9 frames and every chip note starts on the same sample as the drums (a `comprueba()` assert keeps it so). Same notes, MIDI byte-identical.
- Result: all 11 chip voices 0.0 ms from the 16th grid (were up to 57); the "and" on the grid; intro 4.000 + loop 64.000 bars; loop end → start jump 0.013 (was 0.25); master −11.6 LUFS, loop −11.4; `levels.py` volume 0.64 → −15.3 in game (unchanged). **Verified by numbers only: nobody has listened to the fix.**

## The Starway family (`tools/music/estelar.py`: `via_estelar` remaster, `estelar_pulsar`, `estelar_bonus`, `estelar_boss`; 2026-11-15)

- **Before:** `via_estelar` (2026-11-14, `via_estelar.py`), the beep-block level's music. The user first rejected two themes as "disordered,
  unpredictable"; the simple, repeated, consonant variant B (flute) was installed. Then (2026-11-15): good, but for a long level
  **repetitive and boring** — it lacks variety and excitement. The same brief asked for three more tracks in the same family: a faster
  parkour level ("Púlsar", 140), a bonus (126) and a boss for a beep-block arena (150, the boss is not designed yet).
- **What was kept:** the beep contract (see the catalog row), the clarity (2-bar phrases, question / answer, chord tones on long notes,
  passing notes by step), the cast (GM flute + glockenspiel over the chip) and, in the remaster, the theme note for note (it is section A).
- **What makes them develop:** every track has sections that grow by layers, a new chorus or a heroic part, a breakdown about 4 dB
  quieter, a build (kick on every beat, an arpeggio that climbs, a tom roll) and a climax that is the loudest section; each section
  enters its own way (tom fill, stop on beats 7-8, kick pickup, roll). Remaster: a new chorus on I-V-vi-IV with a "ta-TAA ta-ta TAAA"
  hook, the llamada on glockenspiel in the breakdown, and the final chorus a whole tone up (E major) with saw, glockenspiel and a
  countermelody; the way back is the deceptive B7 → C (♭VI, the one dark turn) → D → G A7 → the seam in D. Púlsar: B minor with the
  chorus in D major, the PULSAR (an N163 bell ticking in 16ths with 3+3+2 accents), a galloping bass, the pulse lead in 3+3+2, the flute
  taking the melody in the build and the breakdown, and in the climax the flute as a countermelody under the chorus. Bonus: G major,
  a jumping pulse tune with a 16th anticipation, the flute answers and closes with the llamada in G, and an 8-bar percussion solo of its
  own ("estelar": the crystal asks in 3+3+2, the toms answer; then together, a tom run, the crystal climbs). Boss: D minor, slap bass,
  boss kit, a dotted heroic theme (pulse + saw), a heroic part in the relative major with the Neapolitan E♭ → A7, the crystal alone in
  the breakdown, a build and a climax; a thinner 4-bar way back so it never cuts from the peak to the opening.
- **Two mixing fixes found by the checker:** hats on the beat and the 2nd/3rd harmonics of held pulse notes polluted the beep band
  (a beep measured 119 ms long and 22 % harmonics in the first bonus render) → no hats on the beat, the solo's crystal never sounds on
  beats 6-8, and three narrow notches in the mix (2290 Hz ± 75, 4580 ± 60, 6870 ± 60); the impact's noise click made the loop seam
  jump → the impact (kick + crash) fades in over 0.7 ms.
- **Numbers (verified by numbers only: NOT listened to):**
  - `via_estelar` R: 152 s, −11.5 LUFS, volume 0.71; melody chord tones 82 %, by step 48 % (over the 20-44 of the approved melodies:
    the original theme and the neighbour-note hook), repeated 1 %, long 41 %; flute 15 % of the energy. Sections A1 −16.3 · A2 −16.0 ·
    B −15.7 · C −15.1 · D −19.6 · E −15.7 · F −14.5 · K −16.2 dB.
  - `estelar_pulsar`: 123.4 s, −11.0 LUFS, volume 0.67; 82 / 44 / 0 / 36 %; pulse lead 15 %, pulsar 8 %. P −15.6 · V −15.8 · B −14.9 ·
    C −14.7 · D −19.0 · F −14.1 dB.
  - `estelar_bonus`: 61 s, −11.0 LUFS, volume 0.67; 85 / 43 / 2 / 30 %; lead 16 %. A −15.2 · B −14.3 · S −16.7 · A2 −14.7 dB.
  - `estelar_boss`: 102.4 s, −10.6 LUFS, volume 0.67 (boss target −14); 85 / 39 / 1 / 39 %; lead 16 %. A −15.2 · B −14.2 · C −18.7 ·
    D −14.6 · E −13.6 · R −15.8 dB.
  - All four: no loose non-chord note, no bass or countermelody clash, and `bloques_beep_check.py` TODO OK (tempo, 3 beeps per phrase
    on beats 6-8 within 0.8-1.5 ms, ~72 ms, harmonics ≤ 2 %, impacts, quiet section −4.0 dB, climax the loudest, seam).
- **To judge by ear:** whether the remaster's new chorus and the key lift feel like the same song; the Púlsar bell's level and the
  galloping triangle at 140; the bonus solo; the boss's slap bass under the pulse lead; the notches (they should be inaudible).
- **For the levels:** a level using Púlsar, the bonus or the boss must set `"beat": {"period": …}` to its phrase (3.4285714 · 3.8095238 ·
  3.2 s); no level uses them yet.

### `timer_switch` "¡Corre, Corre!" (2026-12-07): the timer button's loop

- **Brief:** a short, catchy, slightly urgent "grab them!" loop for the TIMER BUTTON (blocks turn into stars for N s);
  the level music pauses while it plays and the game speeds it up (rate 1.0 → ~1.35) as time runs out. In the spirit of
  a classic timer-switch theme, but ORIGINAL (no quoted melody); different from the `hurry` sound.
- **Made** (`tools/music/temporizador.py`, composed by a fresh agent): D major, 168 BPM, 4 bars = 5.714 s exact
  (252 000 samples), one file, seamless fold. Built to survive the speed-up: bass kept in the middle register
  (G2-F♯3), 70 Hz high-pass, clear 2-and-4 snare, a metallic tick-tock on every beat. No llamada (a 4-bar jingle).
- **Numbers:** melody 27 notes, 56 % off the beat, 81 % chord tones, 44 % by step, 33 % long; lead + octave 16 % of
  the energy; −11.6 LUFS file, catalog volume 0.72 (`levels.py`) → −14.5 in game; decoded peak 0.86.
- **Not listened to.** To judge by ear: whether it feels urgent but not stressful over many loops, and how it sounds
  at 1.35.

### The user's own piece "him" → a relaxed theme (`tools/music/tema_him.py`, 2026-12-17, not installed)

The user played a short piece: keyboard, F major, about 70 BPM with rubato, plus a strings pad from 0:21
(`~/Descargas/him.m4a`). They asked for a MIDI and then a full relaxed track built on it. Each step and its verdict:
- Transcription v1-v2 (basic-pitch plus reading the spectrogram by eye): "almost, but pieces are missing", then "from
  0:21 you read a strings effect as fast piano notes". v4-v5 used the new method
  ([transcription](transcription.md), `transcribir.py`); v5 "sounds right now".
- Themes A "nana" (N163) and B "vibrafono", built on v1: the user preferred **B**. Then B rebuilt on v3 with a new B
  section and a no-clash rule: "it sounds strange and uncoordinated, not developed". The causes found afterwards: the
  melody and chords were wrong (bad transcription), a delay echo smeared the rhythm, the slow strings (GM 49) reached
  half volume 0.29 s late, and celesta and music box played in the melody's register.
- **v3 (B3, on transcription v5)**: the user's two hands are played AS PLAYED (right hand on vibraphone, left hand on
  piano, their strings from bar 7, their velocities). Every added layer comes from their harmony and avoids the notes
  sounding at that moment (0 clashes of m2 / M7 / tritone). The new B section (Dm–B♭–F–C–Dm–B♭–Gm7–C7) uses their
  texture and their two motifs. Each layer starts early by its measured attack delay. No echo. Section A matches the
  recording at 0.94 per bar (chroma). The user's verdict, and the game slot:
- **v4 "mente_espejo"** (for the special level "Dentro de la mente del espejo": the player enters the mirror and sees
  "reality" as the Mirror does, a dark, almost eerie, twisted world; the Mirror always wanted to be like the
  monster). The user asked for calm that is not uncomfortable, an intro that does not start abruptly, other
  instruments, quieter accompaniment chords, and a real song form that loops. They objected that v3 was "the whole
  original, a little bridge, the original again", with the piece's outro (strings alone fading) in the middle. The
  user also clarified that **the v5 transcription already IS the "inverted" theme**: their melody is never inverted
  or rewritten; the mirror is only around it. What v4 does:
  - The intro is the piece's own ending reversed in time, swelling in from silence.
  - Each section enters with a reversed chord.
  - The Mirror's motif (the call reflected, C-G-E-C) appears in the intro and the bridge.
  - Instruments: music box, harp (their chords, at 11 % of the energy), fretless bass, bowed glass, choir "oohs",
    celesta, and a soft heartbeat.
  - Form: their bars 1-12 without the outro, a D-minor bridge, then their bars 1-12 again. Their bar 12
    (B♭ → B♭m) loops into their bar 1 (F).
  - Adjustment 1 (the user): the melody jumped between a loud instrument and one barely audible. The cause: only
    their top notes from E4 up went to the music box, so where the melody dips lower (bars 4-6) it fell to the harp
    at half volume. Now the box plays the right hand's top voice in every register. The user also asked for the
    reversed chords to sit in the background: −15 dB now, −4 dB before. The intro gets an explicit two-bar fade-in.
  - Adjustment 2 (the user: "those few notes are not the whole melody"): the recording plays the melody IN OCTAVES,
    and sometimes the melody note is held under a higher one. Taking "the top note" left the main melody (the lower
    octave) on the harp. Now the music box plays their WHOLE right hand as played, and the harp only their left-hand
    chords. The reversed chords are gone. In their place, constant, subtle RECORD-PLAYER STATIC (hiss, crackle, an
    occasional pop), 27 dB under the music. It starts 12 dB louder in the intro and settles as the music rises.
  - Adjustment 3 (the user: "there are still several reversed chords"): it was the BOWED GLASS pad (GM 92). It takes
    0.4 s to sound and re-attacked on every chord change, so each chord swelled like a reversed sound. Now the pad is
    Choir Pad (GM 91, 46 ms) and held notes are tied across chords. LESSON: a slow-attack pad that re-attacks every
    chord sounds like a reverse effect.

### The tense version for the fight with the Reflection (`tools/music/tema_him_jefe.py`, 2026-12-17, previews)

The user asked for a tenser version of `mente_espejo` for the fight with the Reflection. It keeps their right hand,
chords, bridge and motif. Two variants: A "latido" at 70 BPM, and B "cristal" at 84 BPM with a celesta and brass
stabs. The user chose **A**, and asked for the BRIDGE to be the "level" motif of the original Mirror fight, just as the
intro quotes the Mirror's motif. The bridge became the hero theme of `mirror_boss.py`: D minor, 4/4 with its 3+3+2, and
C → F as the way back. It was installed as `mente_espejo_jefe` (0.5.279), and the Reflection plays it.

### The epic version (`tools/music/tema_him_epico.py`, 2026-12-17, INSTALLED 0.5.283)

The user, on the tense version with chip layers (`tema_him_jefe.py` C): "I like the instrumentation, but it does not
fit the song at all", except on the hero bridge. Their next ask: "instead of adapting the instrumentation to the calm
music, the other way round: different music so that it fits, more EPIC in the style of the original Mirror, with more
motifs of the real fight". The user also noted: "the calm part remixed after the bridge sounds quite good".

- **1st version.** The user's piece was passed through to 12/8 at 140 (each of their beats = two dotted quarters, the
  melody at the same speed), mirrored into F minor, between the original's sections. Verdict: "the original parts
  sound odd, without meaning or structure, they do not progress in an understandable way, disordered, confusing".
  - **Cause:** the saw played the TOP note of their whole right hand. That mixes the melody with the accompaniment
    (bars 5-7 were a repeated C4), over a harmony that hardly moved.
  - **LESSON:** a transcribed keyboard part is not a melody. Take the motifs and compose phrases.
- **2nd version (installed as `mente_espejo_jefe`, replacing the tense one).** Their parts are COMPOSED from their
  motifs in 8-bar phrases (4 + 4) over progressions that go somewhere. Every long note is a chord tone; the passing
  ones are short.
  - The theme in F minor: i–VI–iv–V | i–VI–iv V–i.
  - A calm bridge with the same motif in A♭ major, as it sounds in their piece: I–vi–IV–V.
  - The form: the original's intro · theme · theme with layers · the Mirror theme · the bridge · the original's rise ·
    the hero theme · the original's climax · theme with everything and its mirror inversion · the original's closing.
  - The loop is 64 bars (1:50), at −9.4 LUFS (volume 0.59).
- **NOT LISTENED** by the assistant; the user approved the preview.

### "El Monstruo": the original Mirror fight turned inside out (2026-12-17, REJECTED, removed)

The user's idea: we are the Mirror now and the boss is the monster, so the boss theme should be the monster's own
theme. In the original fight the Mirror's motif is the monster's la llamada inverted.
- **What was tried:** `monstruo_boss.py` (deleted) ran `mirror_boss.py`'s engine with every melody inverted
  diatonically. The inversion was in F♯ minor around C♯6, one octave down, so the Mirror's motif came out as la
  llamada exactly. Long notes snapped to a chord tone; short ones kept the raw inversion.
- **Verdict:** "it sounds incredibly out of tune and horrible".
- **Why:** a mechanical inversion keeps the intervals but throws away the tonal sense of each note. Leading tones,
  harmonic-minor notes (E♯) and passing notes land on dissonant degrees of the unchanged chords. The snapping only
  fixed the long notes, so the short ones clash all the time.
- **LESSON:** inverting a melody is a motif device (one line against another, as in A''), never a way to produce a
  whole track. A "monster as the boss" theme has to be composed from la llamada, not computed.

### "El Monstruo", composed from la llamada (`tools/music/monstruo_boss.py`, 2026-12-17, INSTALLED 0.5.286)

The same idea as the rejected inversion: the monster's theme as the boss. This time it is COMPOSED, as the opposite of
the Mirror in each choice:
- the motif: la llamada upright (A-D-F-A) with the house 3+3+2;
- the key and meter: D minor in 4/4 at 156;
- the lead: a 25 % pulse;
- the Mirror's motif (the call falling, chord tones only) as a counter-line in A''.

The house checks pass: long notes are chord tones, and passing notes arrive and leave by step. The loop is 1:26. The
user approved the preview and it replaced the epic version (renamed "El Monstruo" in the index). NOT LISTENED by the
assistant.

### "Añicos" v1, the Mirror's phase 2 (`tools/music/mirror_boss_2.py`, 2026-12-22, replaced the same day by v2)

The user's brief: like the current Mirror theme but much more EPIC and ENERGETIC, with the "hero" part (the old
"level" part, `T_F` of `mirror_boss.py`) as the MAIN MOTIF. It plays in the glass arena after the fake victory.
- Same instruments, key and 12/8 gallop as phase 1 (it is the same boss), at 166 instead of 158; double kick, timpani
  every bar and a third octave on the melody in the climaxes and the fury.
- The hero theme is 40 of the 72 loop bars (H1, H2, the breather, two climaxes) and the fury is built from it. Its
  harmony changed in two bars so the long notes are chord tones (bar 3: the long G# now over E; bar 6: C#m, because
  the melody sings E natural, which clashed with phase 1's C# major); bar 8 keeps the original's appoggiaturas.
- The Mirror answers the hero where it holds (bar 4, reharmonised on C#: the falling motif ends on the hero's own C#),
  has one section of its own theme (`T_A`, galloped), duels with the hero bar by bar in B, and its inversion sounds
  under the first climax. La llamada sounds once, in the duel, over F#m.
- The loop ends with the SAME bar that ends the intro (galloped hits, a roll, one beat of silence), so H1 enters the
  same way both times; the closing comes down from the peak first (lesson of phase 1: never cut from the peak to the
  opening).
- Checks: no long or leaping non-chord notes; melody (hero voice) 85 % chord tones, 37 % by step, 27 % repeated (the
  hammered climaxes and the fury), 12 % long; lead 10 % of the energy; sections vs H1: H2 +1.6, M +2.3, B +3.2,
  breather −4.9, rise −2.2, H3 +4.6, fury +4.8, H4 +5.4, closing +1.2 dB. NOT LISTENED.
- **Verdict on v1 (2026-12-22):** the user preferred something like the current PHASE-1 theme, but more epic overall,
  with the hero part EVEN more epic, and played twice instead of once ("en lugar de solo una repetición, 2").

### "Añicos" v2 (`tools/music/mirror_boss_2.py`, 2026-12-22, installed as `mirror_boss_2`, waiting for the user's verdict)

The brief, in the user's words: "algo como el tema actual de la primera fase del boss pero más épica en general y
haciendo que la parte hero suene especialmente AÚN más épica y en lugar de solo una repetición, 2". Also, the game
now starts the intro the instant the Mirror bursts back out of the floor, and shows "¡JEFE!" exactly when the loop
starts, so the intro must be a whole number of bars between 6 and 7 seconds.
- **It is phase 1, recognisably:** the same melodies (`T_A`, `T_B`, `T_C`, `T_D`, `T_G`, `T_G2`, `T_E`, `T_H`, imported
  from `mirror_boss.py`), chords, instruments and form, at 174 (phase 1: 158).
- **More epic everywhere:**
  - choir and bells from the first theme on;
  - fifth stabs on every beat (galloped in the loudest sections);
  - double kick and a timpani on every bar in the hero sections and the climax;
  - a third octave on the melody;
  - rolls and toms closing every section;
  - a big hit (deep kick, timpani, long crash) on the loop's first downbeat and on F1, F2 and E.
- **The hero part twice ("2" read as two consecutive passes; noted in the generator as an interpretation):**
  - F1: phase 1's F plus the choir singing the tune in the middle octave (saw below, pulse and bells above).
  - F2: every long note hammered in gallop and a third octave. The Mirror's motif answers in bar 4, over C#. The
    choir moves to fifths and octaves, with a crash every bar. The second half goes an octave up, to B6. F2 is the
    loudest section (+5.2 dB vs A; climax +4.9).
  - The hero's harmony is v1's reharmonisation (Bm7 · C#7 · F#m7–E · F#m | Bm · C#m · D · E). In bar 8 the choir
    plays octave and fifth, so the A appoggiatura does not grind against a G#.
- **The intro:** 5 bars = 6.897 s (304137 samples, the ogg is sample-exact). The bars:
  1. a hit, then the Mirror's motif, slowly;
  2. timpani on every beat;
  3. the motif hammered in 8ths on the glass pulse, falling (the laugh);
  4. its reflection rising, with a growing roll and a riser;
  5. L: galloped hits on C#, a roll with toms, and E#→F# into the loop. The last 8th is empty.

  The loop ends with the same L after the closing H, so there is no fold. The tail dropped after the loop's end
  measures −26.6 dB.
- **Checks:**
  - no long or leaping non-chord notes (the fury riff is exempt, as in phase 1);
  - no clashes between voices other than the theme's own passing notes and 7th-chord tritones;
  - melody: 91 % chord tones, 20 % by step, 32 % repeated (the hammering), 12 % long;
  - lead 10 % of the energy; −9.4 LUFS, volume 0.62 (`levels.py`).
  - Sections vs A: A' +0.5, B +1.1, bridge −4.9, rise −2.7, A'' +2.9, F1 +3.4, F2 +5.2, fury +3.4 / +4.3, climax
    +4.9, closing +1.5.
- Loop: 88 bars (121.38 s). NOT LISTENED.

### "Esquirlas", El Monstruo's phase 2 (`tools/music/monstruo_boss_2.py`, 2026-12-22, installed as `mente_espejo_jefe_2`, waiting for the user's verdict)

El Monstruo's fight (the fight in reverse inside the Mirror's mind) gets a phase 2 like the Mirror's: a fake victory,
then the monster bursts back out with a shield of 8 orbiting glass shards and the floor breaks into a glass arena. The
approved brief: an EPIC version of "El Monstruo" whose MAIN MOTIF is the MIRROR's motif, "your side" in that fight, as
the hero part is the monster's side in "Añicos"; the section where the Mirror's motif soars plays twice. The intro
starts when the monster bursts out and the loop must start exactly on the "¡JEFE!" banner, so the intro is a whole
number of bars (about 6-8 s).
- **El Monstruo, recognisably:** D minor, 4/4, the 3+3+2, the 25 % pulse lead, slap bass, DPCM drums, its chords and
  its form (intro · A · A' · B · C · D · A'' · E · H). Faster: 168 instead of 156 (a bar is exactly 63 000 samples).
- **The Mirror's motif leads:** read as the chord falling from its root (1-5-3-1: A-E-C#-A on the dominant, the same
  shape on every chord), the exact reflection of the monster's call rising (5-1-3-5) in the same 3+3+2.
  - Theme A is El Monstruo's with the heads turned over: the motif where the call used to climb.
  - The VRC6 SAW (the Mirror's instrument in phase 1; El Monstruo had swapped it for the pulse) is the Mirror's voice.
    It answers the monster's call with the motif on every long note in B (development) and E (climax), climbs in D,
    doubles the theme in A'' (where the monster's call now sounds underneath, the reverse of El Monstruo's A'').
- **M, the Mirror's theme, twice:** `mirror_boss.T_A` (bar 4 IS the motif) in D minor and 4/4. Each 12/8 beat becomes
  a quarter (2+1 → 3+1, dotted), and the hemiola bar becomes 3+3+2. Its chords land on El Monstruo's: Dm · B♭ · C7 · A |
  Dm · Gm · E♭–A · Dm. E♭ (the Neapolitan) is the piece's one dark turn. Bar 3 is C7, because the B♭ there is its 7th.
  - M1: the saw sings it an octave above the monster's pulse, and the choir sings its long notes. Double kick in
    gallop, a timpani every bar, fifth stabs in 3+3+2.
  - M2: long notes hammered in gallop (2+1+1). The MONSTER answers with its call where the Mirror holds (bars 2, 6 and
    8: the reverse of B and E). Fifth-and-octave choir, a crash every bar, bars 5-7 an octave up (D7 in the pulse; the
    saw stops at C7). The loudest section.
- **The intro:** 5 bars = 7.142857 s (315 000 samples; measured in the written ogg). The bars:
  1. a hit, then the monster's call slowly on bells and choir;
  2. timpani on every beat;
  3. the call hammered in 16ths on the monster's pulse, rising;
  4. the Mirror's answer: its motif hammered on the saw, falling, over the dominant, with a growing roll and a riser;
  5. L: 3+3+2 hits on A with everything, a roll with toms, and C#→D into the loop. The last 16th is empty.

  The loop ends with the same L after the closing H, so there is no fold. The tail dropped after the loop's end
  measures −22.1 dB.
- **Checks:**
  - no long or leaping non-chord notes in any voice (melody, the Mirror's answers, the monster's answers);
  - no m2 / M7 / tritone between the melody and an answer;
  - melody: 93 % chord tones, 20 % by step, 18 % repeated, 43 % long, 46 % off the beat (El Monstruo: 93 · 21 · 15 ·
    57 · 40); `study.py` reads 168 BPM, D minor (r 0.93), 3+3+2 the most common rhythm cell;
  - lead 9 % and saw 7 % of the energy; −9.5 LUFS, volume 0.59 (`levels.py`, bosses' −14 → −14.1 in the game).
  - Mastered at a 0.74 ceiling: at 0.8 the ogg overshot to 1.047 (three clipped samples). Now the loop's ogg peaks at 0.980.
  - Sections vs A: A' +0.6, B +1.0, bridge −5.2, rise −2.5, A'' +3.4, M1 +4.4, M2 +6.2, climax +5.4, closing +1.4.
- Loop: 72 bars (102.857 s = 4 536 000 samples). NOT LISTENED.

### `flappy_shop` "Trato Hecho" (`tools/music/tienda.py`, 2026-12-22): the shop of the Flappy campaign

- **Brief** (the user: "a generic shop music for every zone"): one track, cosy, playful, hummable; composed by a fresh agent.
- **Idea:** the haggling is in the HARMONY, a wheel of dominants (A · F♯7 · B7 · E7); A major was only used by `pradera_bonus`. Tune, "the
  patter": a 2-bar phrase (E-C♯-E, F♯-E, C♯, A) repeated a tone lower.
- **Form:** a rondo of six 8-bar phrases: A · A' · B gossip (N163 voice, F = ♭VI in bar 6) · A'' · H the haggle (the merchant comes down
  B-A♯-A-G♯-G-F♯, the customer climbs G♯-A♯-B-D-E-F♯, coins fall) · B' (music box). La llamada once, in bar 5 of B' (1:33.9); the
  accent = the coin's bell. 16th = 5880 samples, no swing.
- **Numbers of A:** chord tones 87 %, by step 43 %, repeated 6 %, long 18 %, off-beat 61 %; lead 37 % of the energy, drums 15, bass 18;
  −11.6 LUFS, volume 0.71 → −14.5 in game. Fixed on the way: bass and kick too heavy (36 → 23 % at 63-125 Hz), 40 ms silences in H.
- NOT listened to by the author. Waiting for the user's verdict, A or B.

### The zone bosses of the Flappy campaign and the Evil Monster (`tools/music/jefes_flappy.py`, 2026-12-22, A installed; the user likes them, v2 below)

- **Brief** (the user's idea): `tuffi` is from now on the FINAL theme, for the last boss of the campaign. Each zone boss gets its own theme
  with recognisable references to tuffi: hints, not a cover. The user's melody never plays complete in a zone boss. Composed by a fresh agent.
- **What is quoted:** the CELL (root-3rd-7th), the CHORDS (VI-V-i-VII) and the user's walking BASS (3-2-1-7-6-5).
- **`netcopter_boss` "Cacharro Volador"** (B minor, 160): the propeller is a 2+1+1 gallop; a stop-time laugh; the balloon bursts in C major.
  tuffi: the cell in the propeller's quiet 16ths, in long notes in the crossing, and its chords in the crossing and the chorus.
  B "circo": the same tune as a 12/8 tarantella (xylophone, accordion, tuba).
- **`swampsucker_boss` "Tragalodos"** (G minor, 12/8 at 135): a lurch 2+1+2+4+2+1, a blues riff with the flat fifth on slap and bassoon, an
  engine that coughs. tuffi: the "mouth" has its chords and the cell SWALLOWED (upside down), upright in triplets on the reed.
  B "lodazal": the same tune in 4/4 at 140, snare only on 3, baritone sax and clavinet.
- **`evil_monster_boss` "Ajuste de Cuentas"** (C minor, 168; Persecución is 160): Persecución's A and B note for note; tuffi's arpeggio as a
  counter-melody, its first two bars literal in the middle, its bass under the alarm, and a fusion (Persecución's tune over tuffi's chords).
  B "duelo": the two themes alternate bar by bar. `evil_ship_boss` is untouched.
- **Numbers:** loops −10.0 LUFS, volume 0.63 → −14 in game; 0 clashes; longest run shared with the user's melody: 3 notes in the zone bosses,
  17 in evil (the two literal bars).
- **Fixed on the way:** the swamp theme was too stepwise (62 % → 36 %); the voice was too loud in the zone bosses (up to 27 % of the energy
  → 16-18 %) and buried in the evil climax; the walking bass clashed with three melodies.
- NOT listened to by the author.

#### v2 of the zone bosses and the Evil Monster (2026-12-22, 0.6.20, A installed, APPROVED: "Sí, ya están bien")

- **The user on v1, after listening:** "Sobre los temas se me hacen muy buenos, me gustan, el unico problema que hay secciones donde se
  sienten algo LIGERAMENTE desordenados o que hay pequeños problemas para mantener la melodia "cuerda" son pequeños cambios y ajustes."
  No section or variant named. Themes, form, keys, tempos and lengths kept.
- **What was found** (from the scores, not by ear): hardly the melodies (2 to 8 bars changed per track), mostly what surrounds them. (1) Doublings whose octave was chosen
  NOTE BY NOTE (`n + 12 if n < 79`) jumped inside the phrase: 12 bars in netcopter, 6 in swampsucker. (2) tuffi's cell ran in 3+3+2 without
  a rest in the lead's register. (3) The tune fell an octave when the saw took over mid-phrase (evil). (4) 3+3+2 turned into a limping
  2+3+1 in netcopter B's 12/8. (5) The choir covered the lead in the climaxes.
- **Fixes, now rules:** one octave per section for a doubling; a quoted cell ANSWERS where the melody holds (`responde`); when the lead
  changes instrument mid-phrase the first one keeps singing at the same pitch; 3+3+2 in 12/8 = three equal notes; choir −2.5 dB.
  Also a few joins (swamp A2 now climbs into the mouth: a 19-semitone leap became 4). Persecución's melody untouched.
- **Numbers:** octave jumps 18 bars → 0; voice over accompaniment (300-4000 Hz) in the weak spots: swamp A chorus −0.5 → +0.9, evil A A3
  0.0 → +1.2, evil B intro −0.4 → +2.0; loops −10.0 LUFS, volume 0.63 unchanged; 0 clashes.
- v1 previews: `FlappyMonster_pruebas/musica/jefes_flappy/v1/`. v2 NOT listened to by the author.

### `flappy_desierto` "Tiembla el Horizonte", `map_flappy_desierto` "Huellas en la Duna" and `sandblaster_boss` "Levantapolvo" (2026-12-23): the Desert, Flappy zone 3

- Brief: the zone's level theme, its calm map in the same musical world, and the Sand-Blaster's theme. Not an "Arabian scale" as the only idea. Composed by a
  fresh agent (`tools/music/desierto.py`, `tools/music/sopladunas.py`), verified by numbers only. **Verdict (the user, 2026-12-23): "Me gusta la versión B"**: B stays, as installed (the chip lead again, as in the Swamp).
- **What makes it this place**, three ideas instead of a scale:
  1. **The stride:** 3+2+3 in each half bar (steps 0 · 3 · 5 · 8 · 11 · 13), the long-short step of walking on sand, shared by melody, bass, kick and guitar. The
     tune is a minor pentatonic that jumps up and tumbles down over A (desert blues); no leading tone, the 7th is always G natural.
  2. **The mirage is in the harmony:** the melody stays on a note while the chord under it turns out to be another one a third away (A - F under an A, C - A under
     an E); then the same figure in major and in its shadow (the C♯ was a C).
  3. **What trembles is not there** (the zone's rule): the accent is an echo of the melody's last two notes, an octave up, trembling, only where the melody rests.
- **Level form, 135 BPM, intro 4 + loop 64 bars:** A (ends as a question) · A' (closes) · B the ruins (long notes, F and C) · M the mirage (almost no drums, 3 dB quieter) ·
  S the storm (gusts of 16ths; the dark turn, B♭ = ♭II; half a bar where the air stops) · C chorus · A'' (countermelody) · C' (its last bar ends one step from the loop's first note).
- **Map, 98 BPM, 24 bars:** the same motif in notes twice as long; its B is the mirage, on an N163 flute with echo; the dark turn in bar 7 of B.
- **La llamada** once in each: level, bar 8 of B in C (loop 0:40.9); map, bar 6 of B in C (0:31.8); boss, in the intro in E minor (and again when R repeats the intro).
- **Boss, E minor, 150 BPM, 8 + 72 bars:** the FAN picks up speed inside every bar, 4+3+3+2+2+1+1 (steps 0 · 4 · 7 · 10 · 12 · 14 · 15): melody, bass, kick and engine. intro · A · A2 · V the storm ·
  E the copies (one figure appears in several places, trembling; on F, the ♭II, it is the false one; the real one answers in E minor with the band) · A3 · D the sand curtain (the tune low
  and slow, the chord falling in 16ths) · C · C2 · R (ends like the intro). tuffi: its chords and its root-3rd-7th cell in V and C (sung in C), the cell in the blades, the user's walking bass
  three times; at most 4 notes in a row shared with the user's melody.
- **Two variants of level and map, same composition:** A "guitarra" (clean guitar + N163 reed) and B "chip" (2A03 pulse), B installed because the user chose the chip lead in the Swamp. The boss has one version.
- **Numbers (level B / map B / boss):** melody chord tones 90 / 94 / 91 %, by step 32 / 39 / 29, repeated 4 / 5 / 1, long 20 / 71 / 28, off the beat 70 / 27 / 51; no loose or long non-chord note and no
  clash with any voice in the three. Energy: lead 17 / 37 / 16 %, drums 49 / 13 / 42, bass 23 / 33 / 25. Loops −11.0 / −11.5 / −10.1 LUFS, volume 0.67 / 0.71 / 0.64 → −14.5 / −14.5 / −13.9 in game; no
  clipped sample, exact lengths. Attacks of phrase A shared with the island themes: at most 54 %, 37 % on average.
- **Fixed on the way:** the guitar's low-pass ran before the loop was folded, so the tail of its lead-in counted twice and the seam jumped (0.64 → 0.40, the level of the Swamp's seam): filter after folding, wrapping
  round. The boss's walking bass (G) hit the F♯ of bar 4 of the chorus: that bar now starts on D. The boss's voice went from 18 to 16 % of the energy.
- Doublings keep ONE octave per section, as the verdict on the zone bosses asked.

#### v2 of the three Desert tracks (2026-12-23, installed; the user's verdict, 2026-12-23: "Todo ok")

- **The user on v1, after listening** (about the Desert and the Taiga together): *haga un rework de revision y correccion a los temas de nivel, mapa y boss de desierto y taiga, porque?... Estan "bien", pero el problema esque la melodia y la progresion/desarrollo de la misma es algo rara, algo no muy "disfrutable" y puede resultar algo desordenada o "mala" para algunos. Que intente algo mas estandar manteniendo el estilo de la zona y la propia intencion original pero ahora si sonando y sintiendose mas disfrutable y bien* No track or section named.
- **What was wrong** (from the scores): the melodies were built from the ideas of the list above, and those ideas decided the tune. Level: the opening rhythm of A never came back in its 8 bars
  (3 or 4 times in the tracks the user likes), 6 different bar rhythms in 8, beat 3 attacked in a third of the bars, the chorus only at 1:18, and M held notes while the chords changed under them.
  Map: 6-7 rhythms in 8 bars and bars that left the tune half said. Boss: every melody bar on the accelerating 4+3+3+2+2+1+1, so beat 3 was almost never played.
- **What changed:** hook, chords and form first, reviewed alone, and the arrangement after. The ideas stay as colour: the mirage is the accent (an echo that trembles where the tune rests), the fan is the boss's intro and engine.
  - **Level** (A minor, 135, 4 + 64 bars, as before). Hook, 2 bars: E - **A** — G E D C | E D C - **A** (steps 0 3 8 10 12 14 | 0 2 4 8), a step lower on G7, then again. A = Am7 G7 Am7 Dm7 F E7, half cadence; A' closes
    G7 - Am7. Chorus F G C Am7: a third up, held, one step higher each bar. Form A · A' · C · B the ruins (flute, C major) · A'' · S the storm (8th-note gusts, dark turn B♭, then E7 and silence) · C' · C''; the
    chorus now arrives at 0:35.6. The groove is a maqsum (0 2 6 8 12) on kick, congas, bass and guitar.
  - **Map** (A minor, 98, 24 bars): the level's own hook in quarters and 8ths, and the level's ruins as B.
  - **Boss** (E minor, 150, 8 + 72 bars): "puff, puff, PUUUH", E E **B** — A G F♯ | G A G F♯ **E**. E: the boss plays the head with the band, his trembling copy repeats it. C rises on tuffi's chords; its C-E-B cell is sung in bar 5.
- **La llamada** once each: level 1:02.2 of the preview, map 0:29.4, boss in the intro (in quarters). tuffi: at most 3 notes in a row shared.
- **Numbers, v1 → v2 (level / map / boss):** off the beat 70 → 36, 27 → 22, 51 → 33 %; by step 32 → 54, 39 → 49, 29 → 45 % (above the usual 20-44 on purpose); chord tones 90 → 82, 94 → 85, 91 → 82 %, the rest are passing notes;
  the hook's rhythm in A 1 → 4, 2 → 4, 2 → 3 of 8 bars. No loose or long non-chord note, no clash, no clipped sample, exact lengths; −11.0 / −11.5 / −10.1 LUFS, volumes unchanged. A plainer rhythm shares more attacks with other
  themes (at most 83 %, `costa_1`; Jaccard 56 %, where `costa_1` and `pradera_1` have 83).
- One version of each (chip lead). v1: `FlappyMonster_pruebas/desierto_musica/v1/`, generators in git at 0.6.38. **Verified by numbers and by reading the score; NOT listened to.**

### `flappy_taiga` "Mira Arriba", `map_flappy_taiga` "Nieve Honda" and `pinechopper_boss` "¡Árbol Va!" (2026-12-23): the Taiga, Flappy zone 4

- Brief: the zone's level theme, its calm map in the same musical world, and the Pine-Chopper's theme. The zone's idea is LOOK UP; no sleigh bells or "Russian folk" as the only idea, and
  not a repeat of the snow and mountain tracks. Composed by a fresh agent (`tools/music/taiga.py`, `tools/music/talapinos.py`), verified by numbers only. **Verdict (the user, 2026-12-23): "Me gusta la versión chip"**: B stays, as installed (the third zone in a row with the chip lead).
- **What makes it this place:**
  1. **What hangs, falls:** the melody jumps up and stays on a 4th (a suspension: `sus` chords that resolve in mid-bar). The chord has already changed under it; at step 10 it lets go and rolls
     down by step, and bass and kick land with it. Every note held over a chord change resolves down by step (the generator checks it).
  2. **The two-man saw:** 1+2+3+4+3+2+1 (steps 0 · 1 · 3 · 6 · 10 · 13 · 15), the same forwards and backwards. The long 4 is the note that hangs; the 3, 2, 1 after it is a fall that speeds up.
     In the sawmill one voice sings a bar and the other (VRC6 saw, an octave lower) gives it back note for note IN REVERSE.
  3. **The resin:** a note that sticks (E); the melody pulls away from it to a 3rd, a 4th, a 5th, a 6th, and at last gets free to the octave.
  - The accent, "the load": where the melody rests, chord tones fall from branch to branch and end in a soft thud.
- **Level form, C♯ minor (natural, no leading tone), 140 BPM, intro 4 + loop 64 bars:** A (ends as a question) · A' (closes) · S the sawmill (the dark turn, D = ♭II; the log falls and half a bar of
  silence) · C chorus (three steps up, each one hangs and falls) · R the resin (almost no drums, 2.9 dB quieter) · B above the pines (E major, long notes) · A'' (the second sawyer answers) · C' (its last bar ends
  one step from the loop's first note).
- **Map, 90 BPM, 24 bars:** the same motif in longer notes (2+4+6, then it lets go); B in E major on an N163 flute; the dark turn in bar 7 of B.
- **La llamada** once in each: level, bar 8 of B in E (loop 1:20.6); map, bar 4 of B in E (0:29.3); boss, in the intro in C♯ minor (and again when R repeats the intro).
- **Boss, C♯ minor with G♯7, 147 BPM, 8 + 72 bars:** odd bars are the STILTS (6+2+6+2, two limping stamps), even bars the zone's SAW. intro · A · A2 · T the logs (the mark blinks three times, the log
  falls) · V the saw crosses and comes back (bars 5-8 are bars 4-1 in reverse, melody and chords) · J snow on the boiler (the tune sunk in D, the ♭II; it chokes and shakes it off) · P the umbrella (the tune on
  tiptoe, then the saw again) · C · C2 · R (ends like the intro). tuffi: its chords in V and C, its root-3rd-7th cell sung in C (A-C♯-G♯) and in the boiler's quiet 16ths, the user's walking bass three
  times; at most 4 notes in a row shared with the user's melody.
- **Two variants of level and map, same composition:** A "violin" (GM fiddle + N163 reed) and B "chip" (2A03 pulse), B installed because the user chose the chip lead in the Swamp and the Desert. The boss
  has one version.
- **Numbers (level B / map B / boss):** melody chord tones 86 / 96 / 89 %, by step 42 / 44 / 33, repeated 10 / 4 / 5, long 20 / 70 / 33, off the beat 77 / 47 / 65; no loose or long non-chord note, no clash
  between the melody and any voice, nor between two accompaniment voices. Energy: lead 18 / 38 / 16 %, drums 45 / 11 / 48, bass 26 / 32 / 22. Loops −11.0 / −11.6 / −10.1 LUFS, volume 0.66 / 0.71 / 0.64 →
  −14.6 / −14.5 / −13.9 in game; no clipped sample, exact lengths. `study.py` reads the level as E major (its relative; r 0.86) and the other two as C♯ minor.
- **Similarity:** attacks of phrase A shared with the island themes: at most 57 % (`costa_1`), 41 % on average; 33 % with the Swamp, 52 % with the Desert. Against `nieve_*`, `montana_*` and `map_nieve`, the
  4-interval cells have a cosine of at most 0.12 in the three tracks; one 7-interval run in common with `montana_2`, none with `nieve_*`.
- **Fixed on the way by the checks:** the first rhythm (3+3+4+3+3) shared 79 % of `costa_1`'s attacks, and the second (2+4+4+4+2) 83 %: the final one was chosen by measuring every palindrome of 16. The map's rhythm
  cells were the Desert map's (cosine 0.61): rewritten. A suspension left by a leap now falls by step. The boss's melody was too much of an arpeggio (95 % chord tones, 21 % by step): passing
  notes in the saw bars. The user's bass (E) hit the pad's D♯ in bar 4 of the chorus: the pad leaves that note out there.
- Doublings keep ONE octave per section (checked note by note in the boss). `revisar.py` only reads `worlds_nes.py` tracks: its checks were run by the generators and by a one-off script instead.

#### v2 of the three Taiga tracks (2026-12-23, installed; the user's verdict, 2026-12-23: "Todo ok")

- **The user on v1:** the same verdict as the Desert's v2 above (*"la melodia y la progresion/desarrollo de la misma es algo rara, algo no muy "disfrutable""*; *"algo mas estandar manteniendo el estilo de la zona"*).
- **What was wrong** (from the scores): the palindrome 1+2+3+4+3+2+1 carried the melody, so 77 % of the level's notes fell off the beat and beat 3 was almost never attacked; the main note of each bar hung as a suspension over a chord that had
  already changed; the sawmill answered in reverse, which nobody hears as an answer; R circled around one note (17 % of leaps of a sixth or more, 10 % by step). Map: the same hanging notes. Boss: a different gait every bar, and V's second half was its first in reverse.
- **What changed:** hook, chords and form first, reviewed alone, and the arrangement after. What falls is now the shape of the tune; the saw is in the blade's noise and the back-and-forth of dulcimer and wood blocks; the load is still the accent.
  - **Level** (C♯ minor, 140, 4 + **56** bars, 96 s; it was 64). Hook, 2 bars: C♯ E **G♯** — F♯ E D♯ | E D♯ **C♯** (steps 0 3 4 10 12 14 | 0 3 4): climb the trunk, look up, come down by step. Then on E major a third higher. A = C♯m A E B C♯m A
    F♯m G♯7, half cadence; A' closes A·B - C♯m. Chorus A B C♯m G♯m, one step higher each bar. Form A · A' · S the sawmill (the second sawyer repeats the phrase an octave lower; dark turn D, the log falls, silence) · C · R the
    deep snow (E major, flute, the map's voice) · A'' · C' (G♯7, one step from the loop's first note). The resin is gone.
  - **Map** (C♯ minor, 90, 24 bars): the level's own hook, calmer, and the level's deep snow as B; dark turn D - G♯7.
  - **Boss** (C♯ minor, 147, 8 + 72 bars): the stilts, two strides, a run and three stomps: **C♯ G♯** G♯ F♯ E D♯ | **C♯ G♯ C♯**, given by the whole band. T: three blinks, then the log tumbles down and lands. Chorus "tiiim-ber": a long high note that
    falls and bounces back, on tuffi's chords; its A-C♯-G♯ cell is sung in bar 5.
- **La llamada** once each: level 1:13.7 of the preview, map 0:32.0, boss in the intro (in quarters). tuffi: at most 4 notes in a row shared.
- **Numbers, v1 → v2 (level / map / boss):** off the beat 77 → 33, 47 → 27, 65 → 21 %; by step 42 → 51, 44 → 48, 33 → 36 %; chord tones 86 → 80, 96 → 81, 89 → 86 %, the rest are passing notes; long notes 20 → 45, 70 → 56, 33 → 57 %.
  No loose or long non-chord note, no clash with the melody, no clipped sample, exact lengths; −11.0 / −11.5 / −10.1 LUFS, volumes unchanged. Attacks of phrase A shared with other themes: at most 91 % (`pradera_2`, which also starts 3+1; Jaccard 60 %,
  another contour); with `nieve_*` 67 %, no 7-interval run in common; one with `montana_bonus` and one with `map_nieve`.
- Fixed in the review: in bar 4 of the boss's V the user's bass enters on E under a held D♯ (pad and strings); that note is left out in its first half, as the chorus already did (`sin_re`). The accompaniment
  voices of the six tracks were then checked against each other too: nothing else but passing notes.
- One version of each (chip lead). v1: `FlappyMonster_pruebas/taiga_musica/v1/`, generators in git at 0.6.38. **Verified by numbers and by reading the score; NOT listened to.**

### `flappy_tundra` "Que No Te Vean", `map_flappy_tundra` "Noche de Aurora" and `icebreaker_boss` "¡Avante Toda!" (2026-12-23): the Tundra, Flappy zone 5 (the user reviewed the zone, "Está todo casi ok", and raised nothing about the music)

- Brief: the zone's level theme (night, aurora, a tense hide-and-seek with the searchlights), its calm map and the Ice-Breaker's theme, **starting directly at the level of the Desert's and the Taiga's v2** (hook, chords and
  form first, reviewed alone; clever ideas only as colour), and not a repeat of the snow and mountain tracks. Composed by a fresh agent (`tools/music/tundra.py`, `tools/music/rompehielos.py`). One version of each, chip lead.
- **Level** (B♭ minor, 125, 4 + 56 bars). Hook, 2 bars: F D♭ E♭ F **B♭** | A♭ F G♭ F **D♭** (steps 0 4 6 8 10 | 0 2 4 6 8): it peeks out, jumps to a long note that comes half a beat early, and goes back into hiding. In bars 1, 3, 5 and 7 of
  each phrase, on the circle of fifths: B♭m7 B♭m7 E♭m7 A♭7 D♭ G♭ E♭m F7 (half cadence); A' closes E♭m-F7 - B♭m. Chorus (0:38.4) D♭ A♭ B♭m G♭ · D♭ A♭ E♭m7-F7 B♭m: the aurora opens in the relative major.
  Form A · A' · C · S the searchlight looks for you (on tiptoe in quarters, then still; the dark turn C♭ = ♭II, then F7 and everything holds its breath) · N the quiet aurora (F7 goes to G♭, not home; flute, almost no drums, 3 dB quieter) ·
  A'' (countermelody) · C' (its last bar walks down F7 to E♭, one step from the loop's first note).
- **What says TUNDRA AT NIGHT**, all in the accompaniment: an FM electric piano whose chord goes up and comes back like the light; castanets (cracking ice, and teeth that chatter at the end of a phrase), a triangle, a breath of noise that brightens and
  fades (the beam); the accent is the glint (root, 5th, octave, with echo). No sleigh bells, no celesta, no music box.
- **Map** (B♭ minor, 84, 24 bars): the level's own hook, on the beat, and the level's quiet aurora as B; dark turn C♭ - F7.
- **Boss** (B♭ minor, 140, 8 + 72 bars): the horn, "buuuuh, bu", and a shanty turn: **F** — F G♭ F D♭ | E♭ C A C **B♭** (steps 0 6 8 10 12 | 0 2 4 6 8; the second bar is F7 - B♭m). intro (two blasts in the fog) · A · A2 · F the searchlight (long notes on
  tuffi's chords, one step higher each bar) · E the ram (blast, run; dark turn C♭) · X the crystal (the LEVEL's hook, quiet: the player hiding; it fills, flashes in bar 5, and the blinded ship staggers) · P the shutter (two bars closed, on
  tiptoe; two open, full band) · C · C2 a sung chorus · R (ends like the intro). tuffi: its chords in F and C, its cell in bar 5 of C (G♭-B♭-F), the user's walking bass three times; at most 4 notes in a row shared.
- **La llamada** once each: level 1:18.7 of the preview, map 0:37.1, boss 0:03.4 (and again when R repeats the intro).
- **Numbers (level / map / boss):** melody chord tones 77 / 83 / 87 %, the rest are passing notes; by step 57 / 45 / 44 %; repeated 4 / 1 / 8; long 46 / 57 / 56; off the beat 32 / 24 / 27 %. No loose or long non-chord note and no clash with the melody;
  between accompaniment voices, only the boss's passing bass note (C under G♭, an 8th). Energy: lead 20 / 36 / 16 %, drums 42 / 11 / 46, bass 24 / 32 / 25. Loops −11.0 / −11.6 / −10.1 LUFS, volume 0.67 / 0.71 / 0.64 → −14.5 / −14.5 / −13.9 in
  game; no clipped sample, exact lengths.
- **Similarity:** against `nieve_*`, `montana_*`, `map_nieve` and the ice bosses, the 4-interval cells have a cosine of at most 0.07; against the other Flappy zones and their bosses, at most 0.09. Attacks of the level's phrase A: at most 91 % shared
  (`fortaleza_2`, Jaccard 65 %, another contour), 68 % with `nieve_*`, 40 / 69 / 57 % with the Swamp, the Desert and the Taiga. One 7-interval run in common with `tutorial` (a D♭-E♭-F turn that is house vocabulary), one with `victory` (boss).
- **Fixed on the way:** the first hook answered A♭ G♭ F D♭, eight notes in a row of `nieve_2`; the first chorus climbed like the Desert's (9 intervals); A' closed like the Swamp's (8); the boss's intro was the Taiga boss's (18). All four rewritten.
- **Verified by numbers and by reading the score; NOT listened to.**

### `flappy_oceano` "Tierra a la Vista" and `map_flappy_oceano` "Mar en Calma" (2026-12-23): the Ocean, Flappy zone 6 (waiting for the user's verdict)

- Brief: the last zone's level theme (daylight, open sea, big waves, the Evil Monster's fleet, the archipelago on the horizon: "we are nearly there") and its calm map, by the recipe approved in the Desert's and the Taiga's v2 and in
  the Tundra (hook, chords and form first; the place only as colour). No boss theme: the user reserved `tuffi` for the final boss, and it is untouched. Composed by a fresh agent (`tools/music/oceano.py`). One version of each, chip lead.
- **What sets it apart:** the only zone in a MAJOR key since the Valley and the only one in 12/8 (the sway of the sea). Swamp G minor 126, Desert A minor 135, Taiga C♯ minor 140, Tundra B♭ minor 125; Ocean A major 144.
- **Level** (4 + 64 bars). Hook, 2 bars, the same long-short-long-LONG rhythm in both: E F♯ A **C♯** | B A G♯ **E** (steps 0 2 3 6 of 12): the wave rises, the wave falls. It comes back in bars 1, 3 and 5 of each phrase and each wave is higher (C♯, D, E):
  A E D A F♯m7 Bm7 D-E7 E7 (half cadence); A' closes Bm7-E7 - A. Chorus (0:33.3) starts on the crest, F♯6, and rolls down: Dmaj7 E7 C♯m7 F♯m7 Dmaj7 E7 D-E7 A.
  Form A · A' · C · V the shanty (one calls low on the VRC6 saw, everyone answers) · B the archipelago (flute, almost no drums, 2.8 dB quieter) · A'' (countermelody) · S the fleet (F♯ minor; the dark turn G, then C♯7, whose E♯ rises a semitone to the
  chorus's F♯) · C' (its last bar walks down E7 to the loop's E).
- **What says SEA**, all in the accompaniment: a harp that goes up and down the chord once a bar, accordion offbeats, tambourine, a noise swell that grows, breaks and pulls back, a ship's bell in the intro; the accent is the seagull.
- **tuffi, foreshadowed:** its chords (Dmaj7 C♯7 F♯m7 E7) belong to this key. Its cell, root-3rd-7th (D F♯ C♯; three equal notes in 12/8), answers quietly under the melody's long notes in C, S and C' (15 bars). The tune never sings it.
- **Map** (12/8, 80 BPM, 24 bars): the level's own hook, slow, and the level's archipelago as B; dark turn G - E7.
- **La llamada** (E-A-C♯-E) once each: level 1:08.3 of the preview, map 0:39.0.
- **Numbers (level / map):** melody chord tones 79 / 79 %, by step 58 / 55 (above the usual 20-44, like the Tundra's), repeated 4 / 2, notes of a beat or more 56 / 61, off the beat 24 / 21 %. No long non-chord note, no clash with the melody nor between accompaniment
  voices. Energy: lead 20 / 37 %, drums 42 / 11, bass 25 / 32. Loops −11.0 / −11.5 LUFS, volume 0.67 / 0.71 → −14.5 in game; no clipped sample, exact lengths. `study.py` reads both as A major.
- **Accepted flag:** the F♯ of the hook (an 8th) enters by step and leaves by a 3rd to A. It is the house's pentatonic climb, kept on purpose; every other passing note enters and leaves by step.
- **Similarity:** at most 7 intervals in a row shared with any track (one of them with `flappy_tundra`, la llamada itself and its fall); 4-interval cells, cosine at most 0.17 (level) and 0.21 (map) with the other Flappy zones, the highest with the Taiga.
  Attacks of phrase A: at most 73 % (`pradera_2`); 50 / 60 / 53 / 70 % with the Swamp, the Desert, the Taiga and the Tundra.
- **Fixed on the way:** 50 ms of near silence (−35 dB) at the end of each call of the shanty, before the answer: the bass now walks into the next bar.
- **Verified by numbers and by reading the score; NOT listened to.**

### `evil_duel_boss` "Cara a Cara" (2026-12-23): the duel, part 2 of the Flappy campaign's final boss (A approved by the user: "Que se quede como esta")

- **Brief** (the user): "Para el tema de la fase 2 del boss propongo un remix (mas remixeado que el que ya se usa para el evil boss en el modo aventura) de el tema del evil monster en el modo aventura y tuffi." It starts after 2.6 s of
  silence, as the Evil Monster rises in person from the quarry; part 1 is fought to `tuffi`. Composed by a fresh agent (`tools/music/armatoste_duelo.py`). `evil_monster_boss` is untouched.
- **How the two are fused.** (1) THE HINGE: both themes pass through the same neighbour note, B♭-A in D minor (tuffi ends its bars 2 and 3 on it, Persecución starts its bar 2 with it), so one runs into the other. (2) A's HOOK: D D F D **C** B♭ A |
  B♭ A G A **F** = Persecución's RHYTHM (four 8ths, a long note, two 8ths) with tuffi's NOTES (root-3rd-7th and the B♭-A fall); bars 3-4 answer in tuffi's 3+3+2 with Persecución's notes. (3) B's hook is the reverse: tuffi's rhythm, Persecución's notes.
- **Form** (D minor, 175 BPM, 8 + 80 bars; times of the preview):

  | Time | Section | From each theme |
  |---|---|---|
  | 0:00 | intro 8 | rotor and la llamada (0:01.4); the hinge, slow; the hook |
  | 0:11 0:22 | A · A2 | the hook; in bar 5 of A2 the head of Persecución with its own notes (7 notes) |
  | 0:33 | B the rally | circle of fifths: tuffi's cell one bar, Persecución's head the next; from bar 5 the same circle at DOUBLE speed, half a bar each |
  | 0:44 | C chorus | a line that climbs a step per bar (D E F G), with the long-step-fall of Persecución's bridge, over tuffi's chords; tuffi's tune sings under it, an octave below; the user's bass in bar 4 |
  | 0:55 | S the snigger | stop-time: tuffi's cell as three hits, then he tiptoes (xylophone, pizzicato) |
  | 1:06 | H in person | half time: the hook at half speed; the dark turn, E♭ (♭II) |
  | 1:17 | E the staircase | Persecución's alarm in groups of three, then its head; D G A B♭ B: the B7 opens the key lift |
  | 1:28 | C2, in E minor | the two say their names bar by bar (tuffi / Persecución), then close together |
  | 1:39 | C3, in E minor | the climax: the chorus line over tuffi's tune |
  | 1:50 | R | E minor is the ii of D: Em7 A7 and home; ends exactly like the intro |

- **A "a_cara"** (installed): pulse + saw, Persecución's engine and bass. **B "del_reves"**: trumpet lead, broken drums and 3+3+2 bass, tuffi leads the hook, C and C2 with the chorus line below it, and C3 turns the counterpoint over. A is
  installed because the user has always chosen the chip lead, and because B's choruses state tuffi's tune almost as written, so it is less of a remix.
- **How much is shared, note for note** (share of the melody inside runs of 6 or more notes with the same intervals AND rhythm, in any key / longest run):

  | Melody | Persecución | tuffi | Ajuste de Cuentas |
  |---|---|---|---|
  | Ajuste de Cuentas | 51 % / 134 | 4 % / 16 | |
  | Cara a Cara A | 2 % / 7 | 6 % / 8 | 6 % / 8 |
  | Cara a Cara B | 0 % / 5 | 17 % / 32 | 10 % / 17 |

  Not counted there: the second voice of the choruses, which IS tuffi's tune (76 % in A), on purpose and under the melody.
- **Numbers (A / B):** melody chord tones 91 / 92 %, by step 38 / 31, repeated 5 / 4, long 27 / 22, off the beat 40 / 43 % (under the guide's 56). No long non-chord note, no clash with the melody nor between accompaniment voices. Energy: lead 19 / 18 %,
  drums 47 / 46, bass 23 / 22. Voice over accompaniment (300-4000 Hz) +1.8 to +4.5 dB / +0.9 to +4.6. Loop −10.1 LUFS, volume 0.64 → −13.9 in game; no clipped sample, exact lengths; the seam like the other bosses'.
- **Accepted flags:** four notes in S that enter by step after a rest. In B, the 8ths of the user's own melody that pass outside the chord.
- **Fixed on the way:** the second voice was only 2.7 dB under the melody (now 5.6 in A); its B♭ rubbed against the choir and the bass on A7 and Dm7 (two bars of tuffi end differently there); a guitar fifth (B) under a half-diminished
  chord (B♭); 50 ms near silences in S; the lift ended with the names section an octave lower than the chorus before it, so the two were swapped and the highest section is the last.
- **Verified by numbers and by reading the score; NOT listened to.** To judge by ear: whether both themes are recognised, whether the chorus sounds like one piece or like two tunes at once, the entry into E minor and the way back.

### `story_flappy_intro`, `story_flappy_ending`, and new scenes in `story_intro` and `story_ending` (0.6.48, 2026-12-23): the missing films (waiting for the user's verdict)

- **Why:** the user asked for the missing story films. The Flappy campaign, the prequel, gets an opening and an end; the Adventure's intro and ending change so that the story joins up. All in `tools/music/story_music.py`, on the beats and
  cues of `assets/story/films.json`.
- **Who sings what:** "Aleteo" = the flappies and their home. La llamada and the map tune = the monster. New: THE EVIL MONSTER'S MOTIF = the head of "Persecución en el Cielo" (1-1-♭3-1-5), and HIS LAUGH = the semitone sway of its
  second bar (♭6-5-♭6-5), the same in every film.
- **`story_flappy_intro`** "El Valle de los Pilares" (41.09 s + 2 s tail):

  | Scene | Key | Music |
  |---|---|---|
  | valley | D major | "Aleteo", bars 1-4 and its close; full band and la llamada in bells at `hero`; an arpeggio up and down at `loop` |
  | envy | D minor | a tune that sinks; la llamada stops after two notes, then after three, and tumbles; stamps on the semitone sway; two bells for the idea; his motif, small, on tiptoe |
  | build | D minor | 8th-note wheel, gears, an iron clang per hammer blow (D, F, A), one note higher per puff of the balloon, motif at `rise`, laugh over A |
  | raid | D minor | "Aleteo" cut off by the machine; Persecución; each net a hit, then a cage clang, with his motif on B♭, C and A; at `look` only a pedal, heartbeats and a tremolo; la llamada in D major at `dodge` |
  | hunt | B minor → G → G minor → A7 | "Aleteo" above, his motif chasing below; ends open on A7, and `map_flappy` (D major) resolves it with its own llamada |

- **`story_flappy_ending`** "De Vuelta a Casa" (22.71 s + 2 s tail): `fall`, D minor, debris, a low clank, la llamada half said over A; `free`, D major, la llamada at `arrive`, "Aleteo" (head, climb and close) from `party`, bells and lighter drums
  from `leave`; `horizon`, D → G → C: the same two bells on the same G chord as the intro's glint, then the first bar of the map tune in C, left open on G, because the Adventure's intro starts in C.
- **`story_intro`:** scene `flappy` replaced by `quarry`: map tune bars 1-2 in C; the band stops at `look`; the pit in C minor (Persecución's own key), the claw, his motif soft at `eyes`; `grab` lands on G, the chord on which `glint` already began.
  New `salvage` (A minor): la llamada fails him too, the shard falls in bells, his motif as he picks it up, bass and arpeggio climb with the engine, motif and laugh at full, E into `fury`.
- **`story_ending`:** `home` has 44 beats. Its cues fall on 1 + 4k, so there is one upbeat and every zone enters on a downbeat: the map tune whole (bars 1-7), with one small colour per zone (a wink of his motif at the quarry, a glint of bells, logs on
  toms, a trembling mirage, bubbles), and at `valley` it turns into "Aleteo", whose top note falls on `greet`. The logo is unchanged.
- **Approved scenes:** same notes and same balance between instruments (gains frozen; loudness envelope correlation 0.96-1.00 with the old files). Their absolute level moved by +0.3 to +0.6 dB in the intro and −0.6 dB in the ending, because
  the whole track is mastered to the same loudness.
- **Numbers:** length = film + 2 s in the four; −13.0 to −13.1 LUFS, volume 0.90 → −14.0 in game; no clipped sample. Lead 12 % of the energy (8 % in `story_intro`). Scale check: 92-100 % of the note time inside one key per scene, except where a scene changes key.
  Every hit has a clear attack on its cue. Clashes left: the tunes' own passing 8ths (half a beat).
- **Fixed on the way:** a major 7th under the second try in `envy` and under the shard in `salvage`; a bell ringing G♯ into the logo's A; noise risers that hid the hits at `rise` and `net`.
- **On purpose:** two gaps of about a quarter of a second in `envy`, after the first fall and before the idea.
- **Verified by numbers only, not listened to, not judged by the user yet.** To judge by ear: whether the failed calls are funny, the cage clangs, the join with `map_flappy`, and "Aleteo" growing out of the map tune in `home`.

### `story_flappy_ending` and `story_intro`, recomposed scenes (after 0.6.49, 2026-12-23): waiting for the user's verdict

- **Why:** the films changed. The Flappy campaign now ends on the Evil Monster alive in the quarry (`alive` replaces `horizon`), the Adventure's intro opens straight on `glint` (`quarry` is gone) and `salvage` is longer: he builds his ship with
  three hammer blows. This replaces what the entry above says about `horizon`, `quarry`, `glint` and `salvage`.
- **`alive`** (D minor, the dark side of the D major just heard): a pedal and his motif (1-1-♭3-1-5) in 8ths, twice. The first time it starts with the claw and its 5th IS the claw snapping shut; two bells for the eyes; the second time, an octave
  up and on tiptoe, its 5th is the light (`show`). The laugh is ♭6-5, then the same sway on the tonic (♭2-1, the dark turn). A last hit in D minor on beat 12, and the two eye bells again as it goes black.
- **`free`:** same music; the close gains la llamada in the soft voice (beat 18) under the farewell bells, for the monster flying off alone.
- **`glint`** (C major → E): map tune bars 1-2, light; the band stops at the glint (two bells, the tune hanging on D); two higher bells at `turn`; from `cross` la llamada climbs to A and comes down F → E, the dominant of the mirror's A minor.
- **`salvage`** (A minor): from the first blow everything goes in cells of a beat and a half, the distance between blows: the head of his motif, one step higher each time, over a bass that climbs A, C, D (the blows), E (pushing the shard in), F, G
  (`engine`, full band, chip lead an octave above the saw) and A (`rise`), where the motif runs into the laugh. Each blow adds a layer. The last beat is E, into `fury` as before.
- **Numbers:** 62.47 s and 27.71 s (film + 2 s); −13.1 and −13.0 LUFS, volume 0.90 (unchanged) → −14.0 in game; no clipped sample (ogg peaks 0.98 and 0.93). Every hit and every cue of the new scenes has an attack on its beat. The scenes not touched
  keep their notes and mix; their level moved −0.4 to −0.7 dB in the intro and +0.4 dB in the ending (one mastering for the whole track).
- **Verified by numbers only, NOT listened to.** To judge by ear: whether the two eyes and the last hit are menacing or only quiet, whether the blows feel like they grow, and the strut at `rise`.

### `editor` "Mesa de Trabajo" (`tools/music/editor_calma.py`, 2026-12-24): the level editor's background (waiting for the user's verdict)

- **Brief** (the user): "Recomendaria que un agente nuevo creara una musica tranquila, simple y de acompañamiento para la musica del modo editor". The editor played `menus` quietly, a 31 s loop, too present for hours of work. Composed by a
  fresh agent. One version.
- **The idea:** a short phrase and then a bar of air. B♭ major, 75 BPM, one 56-bar loop (2:59.2), no intro because it opens on its lightest texture. Up to four voices, all N163: flute or a mid-register music box (melody), a soft pluck, a pad, a bass.
- **Form**, seven phrases of 8 bars. Each changes who sings or what is missing:

  | Time | Phrase | What happens |
  |---|---|---|
  | 0:00 | A | flute, pluck, bass; D F G \| B♭ climbs, the answer comes down to F |
  | 0:26 | A' | same head, another road (D minor), closes at home; the pad enters |
  | 0:51 | B | own theme on the IV, music box |
  | 1:17 | S | thinking: no tune, a ripple of the pluck every two bars, la llamada (F-B♭-D-F) in half notes, once |
  | 1:42 | C | flute in G minor, the longest line; half-note bass |
  | 2:08 | A'' | the head over other chords, sinking at the end; no pad |
  | 2:34 | Z | loose music-box notes; ends on F, which falls to the opening B♭ |

- **Where it leaves the guide, on purpose:** no 16th motion and no drums; the melody sits on the beat (12 % off it, rule > 50) and the 3+3+2 is in the pluck, in 8ths; no growth by layers; no dark turn; the lead stays in C4-F5. All of those ask for attention.
- **Sound:** soft attacks, no major 7ths in the chords. The 4-bit volume steps are smoothed over one frame and each voice is low-passed (3 or 6.5 kHz): with so few notes nothing would cover the clicks and the stepped decays. No limiter.
- **Numbers** (this file / `menus` / `cuevas_oscuras`): detected attacks per second 2.4 / 5.2 / 1.7; percussive share 1 / 24 / 4 %; spectral centroid 835 / 3265 / 2562 Hz; energy above 5 kHz 0.03 / 1.0 / 1.3 %. Written: melody 0.58 notes per second, silent 32 % of the time;
  all voices 2.3. Melody chord tones 94 % (above the usual 79-90), by step 44, repeated 3, long 87. No loose non-chord note and no m2 / M7 / tritone of an 8th or more between voices. Energy: lead 37 % (over the ≤ ~17 % rule: there is almost nothing
  else), bass 36, pluck 19, pad 8. Phrases between −14.1 and −16.3 LUFS. Loop −15.0 LUFS, volume 0.94 → −15.5 in game, the same as `menus`; peak 0.81.
- **Loop:** exact length; tails and echoes folded onto the start; the step across the seam is 0.001 (ordinary steps in the file reach 0.09).
- **Similarity:** at most 7 intervals in a row shared with any other track.
- **Fixed on the way:** the pluck rang over the next chord (semitones against the pad); the first render was too dull (centroid 568 Hz); the file began with a jump of 0.055.
- **Verified by numbers only: NOT listened to, and the user has not judged it yet.** To judge by ear: whether it is too dull or too sweet, whether the head (three times per loop) tires, and its level under the editor's own volume.
