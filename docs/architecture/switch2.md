# Switch 2: runtime, clocks, JIT, graphics

What we know about running the game on Switch 2 homebrew (kaiHEN), why it runs worse than on Switch 1, and what was
measured or left open. General platform rules: [platforms](platforms.md). How to measure: [performance](../testing/performance.md).

## Build and install

`make switch` (Switch 1) is unchanged. `make switch2` is a separate target for a Switch 2 running kaiHEN (firmware
23.0.1 only); it is not part of the published releases.

```bash
make switch2      # -> build/switch2/nro/FlappyMonster.nro and build/release/flappymonster-switch2.zip
```

It packs the same `game.love` as every other target into an NRO with the committed Switch 2 runtime
`resources/switch2/love.elf`, so `make switch2` only needs devkitPro's `elf2nro` and `nacptool`. On the SD card it goes
where it goes on Switch 1: `sdmc:/switch/flappymonster/FlappyMonster.nro`. To start it, launch kaiHEN, then open a native
game while holding **R** (from the second launch it opens hbmenu) and pick the game.

## The runtime (`resources/switch2/`)

- `love.elf`: love-nx 11.5-nx1 (https://github.com/retronx-team/love-nx) rebuilt with libounce + OunceVK from
  [ounce-devkit](https://github.com/ouncebrew/ounce-devkit).
- `build_switch2.sh`: love-nx's `build.sh` with libounce's `switch2vars.sh` and CMake toolchain; LuaJIT built with
  `-DLUAJIT_DISABLE_JIT`.
- `love-switch2.patch`: changes to love-nx's `love.cpp`:
  - at start-up, `mesa_glthread=true` and the FastLoad CPU boost; on exit, the boost goes back to normal;
  - the native Lua module `switch2`: `setCpuBoost(on)`, `getCpuBoost()`, `getClocks()` → CPU, GPU, RAM MHz.
- `dependencies.txt`: versions and steps.

The game reaches the native module through `src/core/Switch2.lua`. On every other platform the module does not exist
and that file does nothing. The game uses it in two places:
- **Settings → Game → CPU BOOST** (`cpuBoost` in options.cfg, default on). The row only exists on Switch 2.
- **The performance meter's clock line**: `CPU … GPU … RAM … MHz [boost]`.

Rebuilding the runtime (only when love-nx, the patch or ounce-devkit change):

```bash
git clone --recursive --branch 11.5-nx1 https://github.com/retronx-team/love-nx.git && cd love-nx
cp <repo>/resources/switch2/build_switch2.sh . && git apply <repo>/resources/switch2/love-switch2.patch
podman run --rm -v "$PWD:/w:Z" -w /w ounce-devkit ./build_switch2.sh        # add --platform linux/amd64 on an ARM Mac
aarch64-none-elf-strip --strip-debug -o <repo>/resources/switch2/love.elf dist-switch2/love.elf   # inside the image too
```

The `ounce-devkit` image is built from its repository: `podman build [--platform linux/amd64] -t ounce-devkit .`.
On a Mac, podman runs in a VM (`podman machine init && podman machine start`), and devkitPro's image is x86-only, so
it runs emulated and slowly.

After rebuilding, check the NRO: it must contain `zink` and no `nvc0_` (that would be Switch 1's Mesa):
`grep -aci zink build/switch2/nro/FlappyMonster.nro; grep -ac nvc0_ build/switch2/nro/FlappyMonster.nro`.

Do not install ounce-devkit's `[ounce]` pacman repository on the host: OunceVK replaces devkitPro's `switch-mesa` and
breaks Switch 1 builds. Use the image.

## Runtime facts (answers from a Switch 2 homebrew porter, 2026-12-21; measured on a console with probe apps, not with this game)

**Graphics path.** There is no native OpenGL on Switch 2. LÖVE's only backend is OpenGL, so every frame goes
OpenGL → Zink → Mesa NVK (Vulkan 1.4). Zink costs CPU on each draw call; `mesa_glthread=true` moves part of that cost to
another core. The cost per draw call was not measured in isolation. Mesa keeps a shader cache in
`sdmc:/config/ouncevk/shader-cache/`, so the first run stutters while shaders compile. Faster paths exist:
- native Vulkan (`-lvulkan`);
- **drako3d**, the Switch 2 counterpart of deko3d, which the 3ds-nx project uses.

Either one would mean writing a new graphics backend for LÖVE.

**Clocks** (handheld, application mode):

| Profile | CPU | GPU | RAM |
|---|---|---|---|
| default `0x00030000` | 1100 MHz | 561 MHz | 2133 MHz |
| `appletSetCpuBoostMode(ApmCpuBoostMode_FastLoad)` → `0x00030002` | 1523 MHz (+38 %) | **306 MHz (−45 %)** | 2133 MHz |

- Switch 1 profile ids (`0x0001xxxx`, `0x0002xxxx`, `0x9222xxxx`) return rc 0 but change nothing.
- Not tried: `clkrstSetClockRate` / pcv, other `0x0003xxxx` profiles, docked mode.
- Our Switch 2 love-nx already turns on `mesa_glthread=true` and FastLoad at start-up (`love.cpp`) and turns the boost
  off on exit. In NSMBW, a CPU-bound port, boost + glthread took render time from 17.7 to 13.5 ms per frame. **Its
  effect on this game is unmeasured.**

**Executable memory / JIT.** A plain `PROT_EXEC` mapping is refused. kaiHEN's `libkaihen` (through `ldr:ro`) offers:
- `kaihenMapJitImage`: tested; 16, 128 and 512 MB mapped in 0–4 ms and ran fine;
- `kaihenMapJitAlias` / `kaihenPublishJitAlias` / `kaihenJitPublishRanges`: untested locally. dolphin-nx (`dolphin-nx2.nro`)
  runs its PowerPC → ARM64 dynarec with them, so a JIT is possible.

love-nx is built with `-DLUAJIT_DISABLE_JIT` on both Switches.

**Memory.** Homebrew always runs in application mode, launched over a donor title by holding R; applet mode is not
used. The process gets about 6.9–9.2 GB. NVK's GPU memory comes from libounce's malloc heap, so shrinking the heap also
shrinks what Vulkan can use.

**Switch 1 `.nro` on Switch 2:** never run or compared.

**Profiling:**
- CPU: timers and our F3 meter. Low FPS with low CPU ms = GPU-bound.
- GPU: Vulkan exposes `VK_EXT_calibrated_timestamps`. Hardware GPU counters: untested.

## Decisions and open items

- **Prime suspect for "Switch 2 worse than Switch 1": the FastLoad boost halves the GPU clock.** The runtime's
  comment says 306 MHz is "plenty for 2D at 720p", but that was measured with NSMBW, not with this game. If this game
  is GPU-bound there (full-screen shaders, draw calls), the boost hurts it. To test it, without rebuilding: in the same
  slow level, read the meter with Settings → Game → CPU BOOST on and off. If off wins, change the default. If each
  setting wins somewhere, make it automatic: on in menus and loading, off in gameplay.
- **JIT: low priority.** Possible through kaiHEN, but `perf JIT=1` on an ARM Mac was much worse (`caldera_roja`
  update 0.71 → 4.70 ms, see [performance](../testing/performance.md)). Writing our own JIT: rejected.
- **Native Vulkan / drako3d backend for LÖVE: only if the measurements show Zink's per-draw-call cost dominates after
  the boost fix.** It is a huge project (a new graphics module in love-nx). Moving every platform to Vulkan was
  rejected, since only the Switch 2 gains.
- **Porting the game to C++: rejected (2026-12-21).** It means rewriting everything for no proven gain; the bottlenecks
  are the Switch 2 runtime (Zink, clocks) and Lua without a JIT, which have targeted fixes.
- **First reading on the console (0.5.345, the user, 2026-12-21, CPU BOOST on: CPU 1523 / GPU 306 MHz):** 60 FPS;
  update 5.6 ms (worst 6.9), draw 9.7 ms (worst 11.2), 446 draw calls. That is 15.3 of 16.7 ms: CPU-bound, with
  draw calls (Zink, ~20 µs each) as the larger half. The previous `.nro` on the console predated the glthread + boost
  patch.
- **0.5.346: the draw atlas** (docs/testing/performance.md § Atlas) cuts scenes to 20–30 draw calls (from 300–460 in
  the simple outline mode the Switch uses). Its effect on the console is still to be read.
- **60–80 FPS and stutter (the user, 2026-12-31):** once frames got lighter, vsync did not hold the game at 60 on the Switch 2 (why is
  not known: probably its 120 Hz screen or Zink's present mode). Fixed in the game with its own 60 fps pacer
  ([performance](../testing/performance.md) § The 60 fps pacer); still to be confirmed on the console.
- **CPU BOOST still to be compared:** with 22–45 % less Lua per frame the GPU half of the trade (561 → 306 MHz) may now matter
  more. Same level, boost on and off, and compare `peor` and `tarde` in the meter.
- 0.5.347: the meter shows a per-part breakdown (docs/testing/performance.md § Breakdown), so the next console reading
  says WHERE update and draw spend their time before anything heavier (tile chunks, native code) is attempted.

## History

- 2026-12-21: the user's `switch2-runtime` branch (build script, glthread + boost patch, a SWITCH2 page now
  folded into this page) merged; the runtime rebuilt on the Mac with the `switch2` Lua module, and the CPU BOOST
  setting added.
- 2026-12-21: the user asked about porting to C++, writing a JIT and moving to Vulkan; we asked a Switch 2 porter
  the questions above and recorded the answers. Nothing measured on the console with this game yet.
