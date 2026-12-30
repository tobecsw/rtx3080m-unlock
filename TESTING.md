# Testing

## EFI build

`bun run build` compiles the actual EFI with warnings as errors and checks its PE structure. This does not execute firmware or confirm hardware support.

## Two independent EFI builds (2026-11-18 automatic-boot option)

```powershell
bun run build                  # original USB/manual v22; explicit U gate
bun run build:internal-auto    # opt-in five-second auto gate; separate output directory
```

Both builds pass the native PE/COFF verifier with no imports. Rebuilt on the verified G533QS host with hashes matching the original manual EFI and the auto EFI used in the November 18 boot tests:

| Build | SHA-256 |
|---|---|
| USB/manual | `B2ACC47CF4BD9CA7F5226D0F41003CAC272A03EC0FBA7B800BA21FEE48849911` |
| Internal auto | `16B128E5785E06AE254AEB129589C645366AD71131A684D0D1FAF079C5C34606` |

`build:internal-auto` is intentionally not the default. See [internal boot instructions](docs/INTERNAL-ESP-BOOT.md) and [hardware evidence](docs/validation/internal-esp-2026-11-18.md). A completed single-device automatic reboot is not multi-board compatibility proof.

## Windows host simulation

Python 3.9+, LLVM clang/lld-link/llvm-dlltool, Windows 64-bit:

```powershell
python tools/simulate.py
```

Runs 22 Windows discovery/load/handoff cases and 29 BME protocol/cache/containment cases. Minimal host-only C declarations use the Windows system CRT; they are not linked into the EFI image. No Windows SDK or full C runtime development package is required by this runner.

For the tested G533QS/GA104 fixture, provide your compatible local captures and generated assets:

```powershell
python tools/simulate.py --prom captures/PROM.BIN --profile captures/PROFILE.BIN --assets build/firmware-assets
```

Adds 20 actual transaction-core scenarios and 29 actual preflight/independent-display/ownership/transaction/finish scenarios. The fixture pins the tested GPU's observed PCI state, memory geometry and FWSEC layout. It is not a general simulator for arbitrary boards. The profile and PROM are validated; firmware responses remain modeled. No GPU microcode executes and no physical MMIO/DMA/PCI access occurs.

Output: `build/simulation/*.log`. Logs, captures and binaries remain ignored by Git.

## Publication checks (2026-12-13)

- Default and opt-in EFI builds: PE/COFF verification passed; produced precisely the two SHA-256 hashes above.
- `python tools/simulate.py`: **51/51** non-hardware scenarios passed (22 Windows chain / 29 BME).
- `bun check ./tools`: passed all 15 TypeScript files after correcting the pre-existing `pe` test callback return type.
- `bun run format:c:check` was not available on this ROG environment (requires clang-format 19+); this is **not** a formatting pass. The full inherited C host suite is not claimed to pass in this environment. These results do not replace hardware tests.

## Optional checks after Windows starts

Run either check from the repository root. Both write JSON to standard output.
Neither requires an EFI image, a local profile or administrator privileges.

### Active display paths

```powershell
.\tools\read_display_routes.ps1
```

Run in a local Windows desktop session with Windows PowerShell 5.1 or PowerShell 7.
The script queries [active Windows display paths](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-querydisplayconfig)
and returns one array entry per path. Source and target PCI IDs use `vendor:device`
(`null` for an unrecognized adapter). The other fields are the Windows
[output technology code](https://learn.microsoft.com/en-us/windows/win32/api/wingdi/ne-wingdi-displayconfig_video_output_technology),
refresh rate in Hz (`null` if the denominator is zero) and target availability.
Device paths and monitor identifiers are omitted.

An empty array means no active paths were returned. An API error stops the script.
The output describes the current desktop. It cannot establish which adapter owned
the display before Windows started or which GPU rendered a given application.

### Small CUDA matrix checks

```powershell
python tools/check_numerics.py
```

Use a CUDA-enabled PyTorch environment with BF16 support. The script compares
64 × 64 and 128 × 128 integer-input products in FP32, FP16 and BF16 on the default
CUDA device with a CPU FP64 reference. Seed 3080 fixes the inputs within a given
PyTorch environment. Only finite results with zero absolute error pass.

Exit codes are 0 for six passes, 1 for a mismatch and 2 for an incomplete run
(diagnostic on stderr). A non-finite error appears as `null` and fails the case.
These checks do not measure throughput or establish long-term stability.
For timing, use [the GEMM benchmark](benchmarks/gemm_bench.py) separately.

## Other inherited tests

`bun run test` retains the upstream suites and requires a complete host C development environment plus Python on PATH. Some desktop-only expectations describe the original dual-selector/GOP design and require adaptation before being treated as coverage of this SS0-only port. The commands above are the supported local simulation route for this publication.

## Reported coverage

The local validation session also exercised 14 extracted production confirmation-gate cases (U/u, Esc, timeout and input/reset/console failures in manual and quiet modes). Those ad hoc extracted harnesses are not presented as automatically reproduced by the runner above. Together with the four suites above, the session had 114 scenario executions, with overlapping coverage. See [validation limits](docs/validation/README.md).
