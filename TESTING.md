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

## Other inherited tests

`bun run test` retains the upstream suites and requires a complete host C development environment plus Python on PATH. Some desktop-only expectations describe the original dual-selector/GOP design and require adaptation before being treated as coverage of this SS0-only port. The commands above are the supported local simulation route for this publication.

## Reported coverage

The local validation session also exercised 14 extracted production confirmation-gate cases (U/u, Esc, timeout and input/reset/console failures in manual and quiet modes). Those ad hoc extracted harnesses are not presented as automatically reproduced by the runner above. Together with the four suites above, the session had 114 scenario executions, with overlapping coverage. See [validation limits](docs/validation/README.md).
