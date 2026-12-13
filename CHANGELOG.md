# Changelog

## v0.2.0-experimental — internal ESP auto-boot (documented 2026-12-13)

- Preserve `bun run build` as the exact verified v22 **manual-U/USB** build, with no behavior change and the same SHA-256.
- Fix a pre-existing TypeScript return-type mismatch in the PE test wrapper; host type checking and 51 simulation cases pass.
- Add an explicitly opt-in `bun run build:internal-auto` target with separate output, using the internal-ESP 5-second cancellable countdown path. `DEBUG.ON` or changed local profile still requires physical U; unknown hardware is not automatically endorsed.
- Document advanced system-ESP installation, Windows Boot Manager fallback, encryption/space preflight and quiet-mode no-log behavior.
- Publish sanitized validation from the 2026-11-18 G533QS manual internal-boot and unattended reboot. Do not publish machine PROFILE/PROM/NVIDIA firmware or raw logs.
- Caution: on the auto build, a USB boot without `DEBUG.ON` also permits auto confirmation; use this build **only** in the individually verified internal-ESP workflow. The feature is per boot, not a permanent hardware unlock.



## v0.1.0-experimental — 2026-10-25

- Published the verified v22 independent-display port for one ASUS G533QS / RTX 3080 Laptop 16GB.
- Enable only PCI memory decoding during probe/profile checks; leave Bus Master off until the transaction.
- Validate an independent display and an unbound compute target instead of desktop full-GOP teardown.
- Obtain exclusive PCI access and recheck ownership/display before reset.
- Write SS0 only, preserve current SS1, require one FLR and verified cleanup before Windows handoff.
- Require the physical U gate even in quiet mode.
- Capture boot selectors only after BAR validation; this fixes the v21 initialization-order failure.
- Add GA104 transaction/chain fixtures, portable Windows host simulation runner, measurements and provenance.

The shipped EFI is the exact successfully tested v22 binary. Packaging and documentation changes do not alter GPU transaction code.
