# Ruby Console

*Luddites rejoice!*

Local development snapshot of the Ruby Console mixer for REAPER on macOS.
Based on the ConsoleB test bench and its After Hours comparison profile.

## Contents

- `metal/` contains the mixer extension, plasma meters, phase display, drawers, return panel and module menus.
- `resources/` follows the REAPER resource layout. It contains the Ruby theme, JSFX, FX chains, Lua scripts and module art.
- `gear/lofi/front.mm` draws the pixel art from scratch.
- `launcher/` contains the separate welcome screen implementation. Its extension and insert menu are alternatives to the ConsoleB versions.
- `bench/console.lua` is the original isolated signal test startup.
- `profiles/after-hours/` contains the comparison script and matching SSL G overrides. Apply these together only in an isolated demo. The reference meter expects the specific master chain built by that script. Audio files are deliberately excluded.

## Build on macOS

Install Xcode Command Line Tools and run from the repository root.

```sh
sh metal/build
sh launcher/build
```

Each build creates its own locally signed reaper_rubymetal.dylib. The Metal development build uses its source path for shader reload. Rebuild after moving it.

To regenerate the pixel fronts separately, run

```sh
mkdir -p gear/lofi/drawn
clang++ -std=c++17 -fobjc-arc -framework AppKit gear/lofi/front.mm -o gear/lofi/front
./gear/lofi/front
```

## Scope

This is a source snapshot. No automatic installation or synchronization with the running REAPER profiles. Keep startup scripts out of a live recording profile. They have test path guards and may create tracks, change routing, start playback or save projects. Use separate test configurations.

REAPER, js_ReaScriptAPI, Reapertips, UADx and Soundtoys require separate installation where used. No plug-in binaries, personal REAPER settings or recordings are included. Review theme and photo rights before distribution. Image sources are listed under resources/Data.
