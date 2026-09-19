# Security and Safety Policy

WinTweaks is currently a **private pre-release, plan-only** Windows optimization toolkit. Mutating modes are intentionally fail-closed until capture, restore, and provider adapters are verified in a disposable VM.

## Current supported posture

- `DryRun` is the supported execution mode.
- Safe / Competitive / Full mutation paths are not considered production-ready.
- Historical apply/restore paths are retained for design/reference compatibility and must not be treated as certified rollback.

## Reportable problems

Please treat the following as high-priority defects:

- a mutating code path becoming reachable from `DryRun`;
- registry/service/BCD/power changes occurring before capture/approval gates;
- rollback data being incomplete, ambiguous, or written after mutation;
- path/command injection through user-controlled input;
- elevation occurring without explicit operator intent;
- secrets, credentials, or private host data being committed or logged unexpectedly.

Do not publish sensitive machine data, tokens, full registry exports, or private paths in an issue.

## Safety requirements

Any future mutating release should preserve these invariants:

1. capture before mutation;
2. explicit mode/authority selection;
3. typed/versioned state sufficient for exact restoration where restoration is claimed;
4. readback verification after apply and restore;
5. fail closed on unknown state;
6. clear classification of operations that are not automatically reversible.

Performance claims must remain secondary to recoverability and evidence.
