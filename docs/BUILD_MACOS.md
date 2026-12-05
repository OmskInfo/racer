# Building on an Intel Mac with Big Sur

`./setup.sh` builds the game on macOS 11 Big Sur and later, Intel or Apple Silicon. This page covers
what Big Sur needs and what is different about the Mac build. The game draws with Metal, so you
don't need Vulkan or MoltenVK.

**Status:** the Big Sur changes are carried over from the Tetrisphere and Beetle Adventure Racing
ports, which run on an Intel Mac with Big Sur. CI compiles them for x86_64 with macOS 11 as the
target, and they build with Xcode 13.2.1 on an Intel Mac (Iris Plus) with Big Sur, where the game runs.

## What you need

1. **Xcode 13.2.1**, the newest Xcode that runs on Big Sur. Install the full Xcode, not only the
   Command Line Tools, open it once to accept the licence, then select it:

   ```bash
   sudo xcode-select -s /Applications/Xcode.app
   ```

   This should print a version, not an error:

   ```bash
   xcrun -sdk macosx metal --version
   ```

2. **SDL2**, either of these:
   - The official framework: download `SDL2-2.30.x.dmg` from SDL's releases page on GitHub and copy
     `SDL2.framework` into `/Library/Frameworks`, `~/Library/Frameworks` or `.local/macos/` in this
     folder. Setup uses it before Homebrew's.
   - Homebrew's `sdl2`, which Setup installs if it finds no framework.

3. **CMake, Ninja and Python 3.** Setup installs any that are missing with Homebrew, after asking.

4. **Your USA ROM** (`NEPE`, 32 MB, `.z64`), in this folder or passed with `--game <folder>`.

## Build and play

```bash
./setup.sh
```

The first build takes 20 to 40 minutes. Setup leaves `Star Wars Episode I Racer (recomp).command`,
which you can double-click in Finder to play. The game's output goes to `build/swe1racer.log`.

## What is different on macOS

All of these apply only on macOS.

| Change | Where | Why | Turn it off |
|---|---|---|---|
| The toolkits in `deps/` are patched after they're downloaded | `scripts/macos-patch-deps.sh`, `patches/macos/` | the fixes below live in the sp00nznet forks' sources | — |
| Standard headers are included in every C++ file | `include/macos/macos_libcxx_prelude.h`, `CMakeLists.txt` | Xcode 13's libc++ doesn't include them indirectly, and the toolkits rely on that | — |
| The game-start wait uses a mutex and condition variable instead of `std::atomic::wait` | `N64ModernRuntime.patch` | Xcode 13's libc++ marks `std::atomic::wait` unavailable | — |
| `<cuchar>` is included only where it exists | `N64ModernRuntime.patch` | Xcode 13's libc++ has none | — |
| TOML files are opened by `string()` path, and five `string_view`s are built from a length | `N64Recomp.patch` (N64Recomp and the runtime's copy) | Xcode 13's libc++ lacks `char8_t` paths and the iterator-pair `string_view` constructor | — |
| Argument buffers Tier 2 only on macOS 13 and later | `plume.patch` | Tier 2 calls `gpuResourceID`, which macOS 11 lacks | — |
| Timestamp results are read through CoreFoundation | `plume.patch` | Big Sur returns an immutable `NSData` | — |
| A partial clear forgets the cached pipeline and depth state; pipelines start with no depth bias | `plume.patch` | otherwise the next draw ran without depth testing | — |
| A clear-only render pass also draws a full-size clear | `plume.patch` | Intel Mac drivers skip passes that only clear | `PLUME_NO_EMPTY_CLEAR_WORKAROUND=1` |
| Descriptor writes point the shared argument encoder at their own set first | `plume.patch` | with Tier 1, an update to an older set was written into the newest one, which filled the screen with garbage after a window resize | — |
| 3D draws always blend through the shader's second output | `rt64.patch` | Intel Mac drivers otherwise store no depth for RT64's 3D draws, so hidden surfaces show through | `RT64_NO_DUAL_SOURCE_WORKAROUND=1` |
| RT64's idle work stays on, unlike in Beetle Adventure Racing | `frontend/src/rt64_context.cpp` | with it off, the frame rate kept dropping on an Intel Mac with Big Sur, and with it on the game ran smoothly. It crashed the Intel driver in the Tetrisphere and Beetle ports, though not in Racer so far | `SWE1R_RT64_NO_IDLE_WORK=1` |
| SDL's HIDAPI controller drivers are off | `frontend/src/app.cpp` | with a generic USB pad, SDL wrote past a buffer and crashed at random | `SDL_JOYSTICK_HIDAPI=1` |
| The game ends without `SDL_Quit` | `frontend/src/app.cpp` | SDL's video shutdown ran a leftover main-queue block that threw, so quitting aborted (seen on an Intel Mac with Big Sur) | — |
| SDL loads SDL_GameControllerDB from beside the game (all desktop builds) | `assets/controllers/`, `frontend/src/app.cpp`, `CMakeLists.txt` | without it a generic USB pad is a bare joystick with no button layout, and the game ignores it. The log names such a pad and its GUID | point `SDL_GAMECONTROLLERCONFIG_FILE` at another file |
| Anti-aliasing defaults to Off before macOS 13 | `frontend/src/config.cpp` | with MSAA on, the picture filled with noise from the bar screen onward (Intel Mac, Big Sur). RT64 recreates its MSAA render targets when the game changes resolution, and Beetle Adventure Racing measured the same corruption after a resize. MSAA off stays clean | pick MSAA in Settings (a saved choice wins) |
| Depth diagnostics | `plume.patch` (`plume_depth_debug.h`) | for chasing depth bugs on Intel GPUs | on with `PLUME_DEBUG_DEPTH=1` |

Already right in Racer, so not changed: the window isn't high-DPI, RT64 gets the `CAMetalLayer`
rather than the SDL view, fullscreen switches through SDL, and the game ends with `_Exit`.

plume in the sp00nznet RT64 already retains the Metal objects that Beetle Adventure Racing had to
patch for its quit crash, so those fixes aren't carried over.

## Known issue: MSAA

On macOS 11 and 12, turning Anti-aliasing on in Settings brings the noise back once the game reaches
the bar screen. Leave it Off. The cause is somewhere in how plume recreates MSAA textures on the
Tier 1 path, and isn't found yet.

## If a patch no longer fits

`scripts/macos-patch-deps.sh` stops with "no longer fits" when a toolkit in `deps/` has changed
under a patch. Delete that toolkit's folder in `deps/` and run Setup again to get it fresh. If it
still fails, the fork has moved on and the patch needs updating.

## Reporting a crash

Run the game in the debugger from this folder:

```bash
lldb -o run -- build/SWE1Racer
```

When it stops, type `bt`, press Return, and report the output. Remove your user name and private
paths from it, and never attach the ROM, generated code or saves.
