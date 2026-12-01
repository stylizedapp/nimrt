# Platform Test Matrix (`docs/PLATFORM_TESTS.md`)

Every `tests/test_*.nim` suite in NimRT is classified below by actual OS/API dependencies (`Portable (Linux + Windows)` vs `Windows-only`), rather than ad-hoc skips.

## 1. Portable Suites (Compiled & Executed in Ubuntu CI + Windows CI)

| Test Suite | Subsystem | Verification Notes |
| :--- | :--- | :--- |
| `tests/test_ecosystem.nim` | CoreX + AlgX | Allocators, Result, ADT, BufSeq/BufStr, FastMap, ZeroPack, SimdScan, UltraSort |
| `tests/test_slab.nim` | `corex/slab` | Generation-checked `Slab[T]` |
| `tests/test_stringarena.nim` | `corex/stringarena` | Arena string storage & slices |
| `tests/test_smallvec.nim` | `corex/smallvec` | Stack-inline `SmallVec[T, N]` |
| `tests/test_bufmap.nim` | `corex/bufmap` | Allocator-backed hash map |
| `tests/test_arc.nim` | `corex/arc` | Atomic ref-counted `Arc[T]` |
| `tests/test_interner.nim` | `corex/interner` | String interner |
| `tests/test_diagnostic.nim` | `corex/diagnostic` | Source diagnostic formatting |
| `tests/test_types_verification.nim` | `corex` types | Core invariants |
| `tests/test_ironclad_bitops.nim` | `corex/bitops` | Bit intrinsics & SWAR primitives |
| `tests/test_ironclad_heap.nim` | `algx/heap` | Min/max binary heap stress (incl. `-d:algxChecked`) |
| `tests/test_ironclad_map_stress.nim` | `algx/swissmap`, `bufmap` | Collision & stress tests |
| `tests/test_ironclad_unicode.nim` | `corex/unicode` | UTF-8 & UAX #29 grapheme clusters |
| `tests/test_ironclad_signals.nim` | `corex/signals` | Reactive DAG runtime (10k cycles, 0 leaks) |
| `tests/test_workstealing.nim` | `corex/workstealing` | Chase-Lev lock-free deque (pthread on Linux, SRWLOCK/Win32 on Windows) |
| `tests/test_workstealing_pod.nim` | `corex/workstealing` | Compile-time `supportsCopyMem` POD check |
| `tests/test_concurrency.nim` | `corex/concurrency` | Atomics, SpinLock, SysLock, RwLock, Barrier, WaitGroup, queues, ThreadPool |
| `tests/test_parallel_for_shutdown.nim` | `corex/concurrency/parallel` | Shutdown watchdog race check |
| `tests/test_leak_check.nim` | `corex/testing` | Positive & negative leak self-checks (debug + `-d:release`) |
| `tests/test_algx_checked.nim` | `algx` | Runtime bounds check under `-d:algxChecked` (debug + `-d:release`) |
| `tests/test_nimui_layout.nim` | `nimui/layout`, `rasterizer` | Flexbox geometry, VirtualList, signals, CPU rasterizer (`initFallbackAtlas` on Linux) |
| `tests/test_nimui_html_css.nim` | `nimui/html` | HTML5/CSS3 parser, cascade, reactivity, CPU rasterizer |
| `tests/test_nimui_manifest_golden.nim` | `nimui/html/manifest` | Machine-readable manifest, README table sync & golden UiTree snapshot |
| `tests/test_nimui_layout_snapshots.nim` | `nimui/layout`, `rasterizer` | Cycle/depth/NaN guards & deterministic CPU framebuffer diff |
| `tests/test_nimui_vulkan_fallback.nim` | `nimui/renderer` | Diagnostic categories & CPU fallback rendering without Vulkan/HWND |
| `tests/test_fuzz_html_css.nim` | `nimui/html`, `js_validator` | 100,000-input deterministic parser/cascade/validator fuzzer |

## 2. Windows-Only Suites (Gated by Real Win32 / Toolchain Dependencies)

| Test Suite | Real Windows Dependency & Reason |
| :--- | :--- |
| `tests/test_ironclad_async_iocp.nim` | Win32 IOCP (`CreateIoCompletionPort`, `GetQueuedCompletionStatusEx`, `OVERLAPPED`) via `corex/async.nim` |
| `tests/test_win32_mft.nim` | Imports `corex/platform/windows/win32_mft` (`kernel32` raw volume `$MFT` handles & `DeviceIoControl`) |
| `tests/test_ironclad_mft.nim` | Imports `corex/platform/windows/win32_mft` (`kernel32` bindings) |
| `tests/test_fuzz_mft.nim` | Tests `win32_mft` `parseMftRecord`/`parseRunList` under `when defined(windows)` |
| `tests/test_m5_verification.nim` | Win32 `FindFirstFileExW` & `posix_fs` cross-check (`test_m5_verification` uses Win32/POSIX platform symbols) |
| `tests/test_adversarial_m5.nim` | Imports Win32 UTF-16/MFT (`utf16ToUtf8Fast`, `win32_fs`) |
| `tests/test_volume.nim` | Imports `corex/platform/windows/win32_volume` and `win32_fs` (`GetVolumeInformationW`, USN Journal) |
| `tests/test_wiztree.nim` | `apps/wiztree/scanner.nim` uses Win32 `getVolumeRootPath`, `GetDiskFreeSpaceW`, and `win32_mft` |
| `tests/test_cli.nim` | `apps/everything` CLI (`indexer.nim` Win32 USN/MFT + `win32_fs`) |
| `tests/test_glob.nim` | `apps/everything` glob matching (`indexer.nim` Windows dependency) |
| `tests/test_gui_headless.nim` | `apps/everything` GUI headless state (`indexer.nim` Windows dependency) |
| `tests/test_indexer.nim` | `apps/everything` indexer (`win32_fs` / `win32_mft`) |
| `tests/test_search.nim` | `apps/everything` search (`indexer.nim` Windows dependency) |
| `tests/test_search_speed.nim` | `apps/everything` search benchmark (`indexer.nim` Windows dependency) |
| `tests/test_usn_sync.nim` | `apps/everything` NTFS USN Journal sync (`DeviceIoControl` / `FSCTL_ENUM_USN_DATA`) |
| `tests/test_nimui_widgets.nim` | Suite 7/10 tests Win32 `OpenClipboard` (`user32`), Win32 GDI `Segoe UI` glyph coverage (`U+0142`), and `WM_DPICHANGED`/`WM_IME_COMPOSITION` |
| `tests/test_component_sdk.nim` | Suite 4 executes `cmd /c echo hello` via `ShellRequest` (`win32` shell command) |
| `tests/test_nimui_quickjs.nim` | Links `src/nimui/js/libquickjs.a` built by `tools/build_quickjs.ps1` (MinGW-W64 target) |
| `tests/test_showcase_apps.nim` | Builds all 4 showcase apps linking `src/nimui/js/libquickjs.a` (MinGW-W64 target) |
| `tests/test_safe_compiler.nim` | Invokes `bin/nim_safe.exe` (Windows executable built by `nimble build_compiler`) |
