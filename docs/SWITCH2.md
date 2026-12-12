# Switch 2 build (kaiHEN homebrew)

`make switch` (Switch 1) is unchanged. `make switch2` is a separate target for testing on a Switch 2 running kaiHEN
(firmware 23.0.1 only); it is not part of the published releases.

```bash
make switch2      # -> build/switch2/nro/FlappyMonster.nro and build/release/flappymonster-switch2.zip
```

It packs the same `game.love` as every other target into an NRO with a Switch 2 build of the LÖVE runtime,
`resources/switch2/love.elf` (committed, so `make switch2` needs nothing beyond devkitPro's `elf2nro` and
`nacptool`). On the SD card it goes in the same place as on Switch 1: `sdmc:/switch/flappymonster/FlappyMonster.nro`.
Start kaiHEN, open a native game while holding **R** (from the second launch it opens hbmenu) and pick it.

## Performance settings

On Switch 2, OpenGL runs through Zink on top of Vulkan, which costs CPU on every call. The runtime (`love.cpp`, Switch 2
only) sets Mesa's glthread (`mesa_glthread=true`, Zink's work on another core) and the CPU boost mode at startup
(1523 MHz instead of 1100; the GPU goes from 561 to 306 MHz, plenty for this game at 720p), and turns the boost off on
exit. Measured with NSMBW on the console: 31-45 -> 60 FPS with both.

## The LÖVE runtime (`resources/switch2/love.elf`)

love-nx 11.5-nx1 (https://github.com/retronx-team/love-nx) rebuilt with libounce and OunceVK from
[ounce-devkit](https://github.com/ouncebrew/ounce-devkit): OpenGL through Zink on the Switch 2 GPU (Mesa NVK). Only
needed again when love-nx or ounce-devkit change. Exact steps and versions: `resources/switch2/dependencies.txt`.
In short, inside the ounce-devkit image:

```bash
podman run --rm -v "$PWD:/w:Z" -w /w ounce-devkit ./build_switch2.sh      # in the love-nx folder
aarch64-none-elf-strip --strip-debug -o resources/switch2/love.elf dist-switch2/love.elf
```

Check after rebuilding: the NRO must contain `zink` and no `nvc0_` (that would be Switch 1's Mesa):
`grep -aci zink build/switch2/nro/FlappyMonster.nro; grep -ac nvc0_ build/switch2/nro/FlappyMonster.nro`.

Do not install ounce-devkit's `[ounce]` pacman repository on the host: OunceVK replaces devkitPro's `switch-mesa`
and breaks Switch 1 builds. Use the podman image.
