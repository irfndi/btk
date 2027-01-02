# BTK Lean 4 proofs

Self-contained Lean 4 project (no mathlib; `elan` + `lake` only) that models and proves the
abstract invariants the Blood implementation depends on. Each module is sorry-free and every
proof builds under `-DwarningAsError=true`, so an accidental `sorry` fails CI.

## Run

```sh
export PATH="$HOME/.elan/bin:$PATH"
cd verify/lean
lake build
lake env lean CheckAxioms.lean   # CI greps this output for sorryAx
```

Toolchain pin: `lean-toolchain` (`leanprover/lean4:v4.12.0`).

## Theorem → Blood obligation

| Capability (`corpus/capabilities.yaml`) | Lean module | Theorem | Blood obligation it constrains |
|---|---|---|---|
| `verify.ledger_conservation` | `BTK/Accounting.lean` | `saved_le_before`, `before_eq_after_add_saved` | `btk.ledger.saved(before, after)` is non-negative and never exceeds `before`; an event with `after > before` always reports 0 saved. |
| `verify.ledger_conservation` | `BTK/Accounting.lean` | `run_conservation`, `sumSaved_le_sumBefore`, `append_conservation` | A session/run total is exactly `Σ before − Σ after` over well-formed events (`after ≤ before` each), and appending an event never breaks that identity. `btk gain` must compute totals this way rather than summing clamped deltas that diverge from the input totals. |
| `verify.compressor_budget` | `BTK/Shaping.lean` | `shape_budget` | Every exec compressor emits at most its configured token `budget`. The Blood shaper must stop/skip before crossing the budget, never after. |
| `verify.compressor_budget` | `BTK/Shaping.lean` | `shape_exit_code` | Output shaping preserves the child process exit code unchanged (`exitCode = exitCode`). BTK must return the real child's status even when every line is dropped. |
| `verify.compressor_budget` | `BTK/Shaping.lean` | `shape_selection` (`Subseq`) | Shaping never invents output: every emitted line is a line from the input, in input order. Lossless tiers select/dedupe/group real lines. |
| `verify.compressor_budget` | `BTK/Shaping.lean` | `shape_deterministic` | Shaping is a pure function of `(budget, exitCode, input)`: no clock, random or environment inputs. |
| `verify.cache_prefix_preservation` | `BTK/Cache.lean` | `cache_prefix_intact`, `stable_prefix_identical` | A proxy edit confined to the suffix after the last stable boundary leaves the cached prefix byte-identical to the previous request. Cover compaction, dedup, pruning: they must only touch indices `>= boundary`. |
| `verify.cache_prefix_preservation` | `BTK/Cache.lean` | `boundary_preserved`, `prefix_byte_unchanged` | The boundary index is unchanged by a suffix edit, and each byte before it is identical (given `boundary ≤ length`). Provider cache breakpoints up to that boundary stay valid. |
| `verify.memory_merge_determinism` | `BTK/Memory.lean` | `pick_comm`, `merge_comm` | Memory merge is commutative: merging two stores in either order records the same conflict winners. |
| `verify.memory_merge_determinism` | `BTK/Memory.lean` | `pick_idem`, `merge_idem` | Merge is idempotent: re-applying the same store (retry, replay, duplicate hook delivery) does not change the result. |
| `verify.memory_merge_determinism` | `BTK/Memory.lean` | `pick_assoc`, `merge_assoc` | Merge is associative, so conflict resolution is genuinely order-independent across writers. Conflict rule: highest Lamport stamp wins, equal stamps break the tie by payload (`Entry.wins`), a total deterministic order. |
| Adapter hooks | `BTK/Adapters.lean` | `init_preserves_user`, `init_idempotent`, `uninstall_preserves_user`, `uninstall_idempotent`, `uninstall_init_clean` | Rewriting one managed hook list keeps user entries in order, is safe to repeat, and install followed by uninstall restores a clean list. |
| Defect reporting | `BTK/Report.lean` | `rate_cap_preserved`, `at_most_once`, `redact_idempotent` | Serial admission never exceeds a fixed daily cap or accepts a recorded fingerprint again. Redacting preclassified tokens twice has the same result as redacting them once. |

## Model notes

- **Accounting** (`BTK/Accounting.lean`): `Event { before, after }` mirrors
  `src/ledger.blood`; `WellFormed` is the `0 <= after <= before` precondition; `sumSaved`
  mirrors the ledger's reported total.
- **Shaping** (`BTK/Shaping.lean`): `shapeLines` is a reference budgeted selector (keep a line
  iff it fits the remaining budget, else drop it); `Subseq` is the "selection of input lines"
  relation. `Shaped` carries `exitCode` so preservation is proven beside the budget bound.
- **Cache** (`BTK/Cache.lean`): a `Stream` is a byte list plus a `boundary`; `editSuffix` applies
  an arbitrary edit function only to `bytes.drop boundary`. The prefix theorem is independent of
  the edit function, so any compaction/pruning policy inherits it.
- **Memory** (`BTK/Memory.lean`): entries are `{ stamp, value }`; `pick` resolves a conflict by
  the total order `(stamp, value)`; `Memory` is a `Nat → Entry` map and `merge` is pointwise
  `pick`, matching a Blood `Map<str, Entry>`.
- **Adapters** (`BTK/Adapters.lean`): each entry of a single managed event is classified as
  entirely user-owned or BTK-owned. The model does not cover JSON formatting, metadata,
  classification of mixed groups, or filesystem writes.
- **Report** (`BTK/Report.lean`): one admitted attempt consumes a daily slot and remembers its
  fingerprint across day changes. The model does not prove atomic admission for concurrent
  callers or the recognition of secrets in raw text.
