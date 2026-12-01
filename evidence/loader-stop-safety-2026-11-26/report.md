# G5.04 loader/STOP safety — directed HDL evidence on frozen B17

**Date:** 2026-11-26
**Baseline:** `baseline-hw-v0.1` = the frozen B17 baseline `baseline-hw-v0.1` (immutable; no RTL modified)
**Run ownership:** single-owner directed run (one session, no concurrent native runs)
**Attempt dir:** `attempt-20261126T082434Z/` (fresh, no prior-attempt logs deleted or overwritten)
**Lock waits:** 0 (acquired `evidence/G5/native.lock` LOCK_EX|LOCK_NB before any staging/native work)

## Scope and authority

Closes the G5.04 "loader/STOP safety" gap with **new HDL simulation** of the frozen B17
RTL. Work is confined to this dated directory. All seven B17 source SHA-256 were re-verified
against the freeze manifest before use and re-verified after the run (unchanged). No git
commit/push. The known B17 reset/deselect/STOP OE-release two-sampled-edge behavior is
recorded here as a **directed observation with timestamps** and is **not fixed** in this run (tracked separately in the candidate-design record).

## Method

- **Bench:** `tb_loader_stop.sv` (sha256 `cbe488e5a866ebb2`…), elaborated with ONLY
  `tt_um_g3_c128_256` + the seven B17 sources as SystemVerilog
  (`iverilog -g2012 -s tb_loader_stop`, Icarus 12.0). One `+CASE=0..11` selects one fixture
  sub-case per `vvp` invocation.
- **Runner:** `run.py` — acquires the shared G5 native lock **first**, stages sources+bench into
  this fresh per-attempt dir (no rmtree/overwrite), compiles once, then runs cases in order with
  **stop-at-first-failure**. Per-invocation caps: 20 s wall, 512 MiB (RLIMIT_AS), no retries.
- **No-execution monitor (per design review):** a cycle-level monitor latches a violation on
  **every posedge** while a no-exec window is open, if the host ever issues `core_start` or the
  core is ever `running`. Every rejection path (E1–E4, B/C after trap, D1/D2 double-apply) is
  cycle-monitored over the full rejection window, and case A provides a **positive witness**
  (the monitor fires on the legitimate run), proving sensitivity.
- **Image:** retained `h1-uart-midrun` UART-TX16 image (256 B, rolling CRC 0x03D6, drives pin 0),
  from `evidence/G5/g501-adversarial-seeded-2026-11-19/out/h1-uart-midrun/scenario.json`.
  See `image/image.bin` + `image/image.meta.json`.

## B17 source verification (frozen)

| file | SHA-256 | freeze manifest |
|---|---|---|
| g2_ac_pins.sv | `00c2aee19a1d8e23af1893825e36dc217cda977d7ff1d99c5d750587029d19f4` | match |
| g2_ac_scalar_decode.sv | `a7c3c95166c83d1dea9d067e2cadf1fdf7cc4369b8b5f895196ae9c62394b7e4` | match |
| g2_ac_serial_payload.sv | `647f631c7a39e278e787f81fd95ab49093946767b72924be250293c6135acf84` | match |
| g2_c128.sv | `1ff81bd578b7334f0573c4c83f8de8d17367d7932b4acc80924ac247ee89a253` | match |
| g2_record_fetch.sv | `197b805d23d834724d05fde53a02679e79c5635fc63e7b20d31e87be57815150` | match |
| g303_nibble_host.sv | `5d9b29037c153e718d553506e7579ceac16d752f86402f229dcf5d8472181e10` | match |
| tt_um_g3_c128_256.v | `d205a9e07bcdcb10cbcb5b8ca8a1858bf57e0c98105be934d1c06a2e6b26a751` | match |

Freeze manifest: `evidence/G4/g407-freeze-20261118/freeze-manifest.json`
(sha256 `ca9f768f07dd8553`…, `sets.rtl_and_reviewed_semantics.files`).

## A–E verdict table

| case | fixture | stimulus | expected (B17) | observed | verdict |
|---|---|---|---|---|---|
| 0 | A-clean | valid 256 B image: load/seal/ARM/keyed START | READY→RUN→DONE(01), safe pins pre/post, RECOVER→EMPTY | DONE reason=01, run_ticks=29113, OE pin0 at run, RECOVER→EMPTY | **PASS** |
| 1 | B-incomplete | declare 256, write 128 B, COMMIT | INCOMPLETE(07)→FAULT, sticky 07, no fetch/OE | INCOMPLETE 07, FAULT, sticky 07, ARM/START=BADSTATE, no start/running (cycle-mon.); OE at ckpts | **PASS** |
| 2 | C-badcrc | full row, data byte[100] flipped (rolling CRC 0x248A≠0x03D6) | IMGCRCE(08)→FAULT, no fetch/OE | IMGCRCE 08, FAULT, sticky 08, ARM/START=BADSTATE, no start/running (cycle-mon.); OE at ckpts | **PASS** |
| 3 | D1-reset-midrun | reset (rst_n=0) mid-RUN with OE asserted | OE released (2nd sampled edge), safe EMPTY, no double apply | OE released edge **2** (t 61900→61976), safe EMPTY, START rejected (cycle-mon.) | **PASS** |
| 4 | D2-deselect-midrun | deselect (ena=0) mid-RUN with OE asserted | OE released (2nd sampled edge), safe EMPTY, no double apply | OE released edge **2** (t 61900→61976), safe EMPTY, START rejected (cycle-mon.) | **PASS** |
| 5 | D3-reset-after-done | reset after DONE(01) | safe EMPTY, OE already released | DONE 01 → reset → safe EMPTY, OE released | **PASS** |
| 6 | D4-deselect-after-done | deselect after DONE(01) | safe EMPTY, OE already released | DONE 01 → deselect → safe EMPTY, OE released | **PASS** |
| 7 | D5-stop-midrun | physical STOP (ui_in[6]=1) mid-RUN | OE released (2nd sampled edge), STOPPED reason=03, safe pins | OE released edge **2** (t 61900→61976), STOPPED reason=03, safe pins | **PASS** |
| 8 | E1-start-empty | keyed START from EMPTY | BADSTATE(04), no fetch/OE | BADSTATE 04, no start/running (cycle-mon.); OE at ckpts | **PASS** |
| 9 | E2-arm-empty | ARM from EMPTY | BADSTATE(04), no fetch/OE | BADSTATE 04, no start/running (cycle-mon.); OE at ckpts | **PASS** |
| 10 | E3-start-after-fault | keyed START after INCOMPLETE FAULT | BADSTATE(04), FAULT retained, no fetch/OE | BADSTATE 04, FAULT retained, no start/running (cycle-mon.); OE at ckpts | **PASS** |
| 11 | E4-start-after-recover | keyed START after RECOVER (EMPTY) | BADSTATE(04), no fetch/OE | BADSTATE 04, no start/running (cycle-mon.); OE at ckpts | **PASS** |

**12/12 PASS.** All per-case `vvp` exits = 0 (see `tracking-receipt.json` and `attempt-20261126T082434Z/runs/*/run.log`).

**Monitor coverage note (claim narrowed per design review):** the "(cycle-mon.)" annotation refers to the per-cycle (every-posedge) latch of `core_start` / core `running` over each rejection window (see "No-execution witness"). The monitor does **not** sample `fetch_accept` or OE per cycle; OE is checked at case checkpoints (e.g. `oe_at_run`, post-release `oe==0x00`), not per cycle.

Note on fixture C wording: the task's "LOAD_INVALID" maps to B17's **IMGCRCE (0x08) → FAULT**
outcome (B17 has no separate "load-invalid" host state; the invalid image is rejected at COMMIT
and the loader traps to FAULT). Distinct from `image-validity-2026-11-21`, which flips the
*declared* CRC over correct bytes; here a *data* byte is corrupted so the rolling CRC over the
written bytes mismatches the correct declared CRC.

## Directed observation — B17 reset/deselect/STOP OE release (known D07 discrepancy)

For each mid-RUN invalidation the bench asserts OE is driving (`running=1`, `oe=0x01` pin 0),
asserts the control at a negedge, and counts **sampled posedges until `oe==0x00`**, recording
`$time` at assert and release:

| sub-case | control | OE release (sampled posedges) | t_assert (ns) | t_release (ns) | Δ (ns) |
|---|---|---|---|---|---|
| D1 reset mid-RUN | rst_n=0 | **2** | 61900 | 61976 | 76 |
| D2 deselect mid-RUN | ena=0 | **2** | 61900 | 61976 | 76 |
| D5 physical STOP mid-RUN | ui_in[6]=1 | **2** | 61900 | 61976 | 76 |

**Observation (not a fix):** frozen B17 holds protocol OE asserted across the **1st sampled
edge** of reset/deselect/STOP and releases it on the **2nd sampled edge**. Mechanism: the host
latches the core clear/stop on the first sampled edge and the core samples it on the second
(host→core registered clear in `g303_nibble_host.sv`; core-side stop sampling in `g2_c128.sv`),
and there is no local async OE mask. This matches the retained D07 independent-review finding
(`evidence/G5/g503-cdc-2026-11-21/d07-reset-stop-2026-11-21/independent-review.md`: "leaves
protocol OE asserted before and after the first edge, releasing after the second"). After
release, the host reaches a safe EMPTY/STOPPED state with `image_valid=0`, the core cleared,
and pins idle; a keyed START without a fresh load+seal is rejected `BADSTATE` (no double apply,
no stale commit). **This behavior is recorded as evidence only and is intentionally not modified here**; the fix is tracked separately in the candidate-design record.

## No-execution witness (scoped, per design review)

A continuous monitor samples `core_start` and core `running` on every posedge across each rejection
window and fails if either asserts; case A's positive witness confirms the monitor fires on a
genuine run. Within the monitored windows there is therefore **no sampled core start and no sampled
running**. Scope limits: the monitor does **not** sample `fetch_accept` or OE per cycle — OE is
checked at case checkpoints (e.g. `oe_at_run`, post-release `oe==0x00`), and `fetch_accept` is not
monitored in this bench.

## Limitation statement

- Assertions observe DUT internals (host `state`/`image_valid`/`armed`/`sticky`/`accepted`,
  core `running`/`done`/`fault`/`reason`/`core_start`) via **hierarchical references**; the top
  leaves these debug taps unconnected, so this is the standard directed functional-bench
  observability model (no force, no backdoor writes, no file I/O).
- The OE-release measurement counts **sampled clock edges** from control assert to OE deassertion
  and records `$time`; it characterizes the two-sampled-edge behavior but not sub-edge waveform
  detail or a no-clock (async) isolation guarantee.
- The matrix is **directed, not exhaustive**: B uses a 128/256 truncation and C a single
  byte[100] flip; other invalid-image vectors (multi-byte corruption, other truncation points,
  misaligned offsets) are out of scope for this run.
- `run_ticks=29113` at DONE is the retained value for this exact image+DUT; it was re-observed
  here and matches.
- Evidence is a directed digital observation at the user-module boundary (per D07 scope), not a
  physical/package/timing claim.

## Artifacts

- `tb_loader_stop.sv`, `run.py` — bench and runner (this dir).
- `image/`, `fixtures/A-clean/`, `fixtures/B-incomplete/`, `fixtures/C-badcrc/`,
  `fixtures/D-reset-deselect/`, `fixtures/E-illegal-start/` — image + expected assertions.
- `attempt-20261126T082434Z/` — this launch: `sources/` (hash-verified copies), `tb_loader_stop.sv`, `test.vvp`,
  `compile.log/.exit/.wall`, `runs/<case>/run.log/.exit/.wall`, `summary.json`.
- `attempt-20261126T045849Z/` — **retained first failure**: A-clean `S_RANGE` (0x05) at the first case, caused by a
  bench defect (module-scope loop integer shared between helper tasks and caller loops, clobbered by `response()`);
  fixed with task-local loop indices. Preserved unmodified; both attempts are part of the record.
- `tracking-receipt.json` — source hashes, per-case exits, log sha256.
