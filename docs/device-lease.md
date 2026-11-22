# NextN device lease

`scripts/device-lease` is the advisory, explicit-target lock for agent-driven
device work. It coordinates agents; it never selects a device or expands user
authorization.

Resolve the user-selected target through live `hdc list targets -v`, then use
the full target for every lease operation. The helper has no default target.

```bash
TARGET=192.168.50.237:12345
LEASE_ID=$(scripts/device-lease --device "$TARGET" acquire \
  --owner "codex:nextn-reader-enhancement" \
  --project NextN \
  --ttl 30m \
  --reason "authorized Reader enhancement validation")

scripts/device-lease --device "$TARGET" run --lease "$LEASE_ID" -- \
  /Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc \
  -t "$TARGET" shell echo ok

# After transport recovery, all stateful/evidentiary device work uses one
# checked project-owned manifest. A run-specific manifest belongs in an ignored
# artifact root; this entrypoint dry-runs before entering the lease.
scripts/run-device-protocol --device "$TARGET" --lease "$LEASE_ID" \
  .hvigor/outputs/<run>/input-manifest.json

scripts/device-lease --device "$TARGET" release --lease "$LEASE_ID"
```

## Manifest ownership and retention

The checked runner requires a project-owned manifest; it does not require every
manifest to be source controlled. Keep only stable, reusable scenario
definitions in Git. A manifest tied to one device run, artifact directory,
build hash, installation, wake, capture, retry, or cleanup step belongs under
an ignored project artifact root such as `.hvigor/outputs/` or
`.hermes-artifacts/` and must not be force-added. The runner copies the exact
input to the evidence directory as `protocol-manifest.json`, so each accepted
run remains auditable without adding another execution snapshot to
`docs/device-protocols/`.

Historical manifests remain recoverable from Git history. Current execution
evidence keeps its exact copied manifest beside `run-metadata.json`; do not add
run-specific JSON files to `docs/device-protocols/`.

One manifest must describe the complete uninterrupted scenario through its
preflight, measurement, and postflight phases. Do not split an ordinary route
into separate `gate`, `install`, `open`, `menu`, `capture`, `final`, or `exit`
manifests. A distinct manifest is justified only when an explicit decision
gate changes the next authorized action; it is still a local run input, not a
source file. `scripts/test_device_protocol_gate.py` and CI reject any JSON
manifest found or tracked under `docs/device-protocols/`.

## Lock screen and system PIN automation

A locked screen is not "device unavailable". Wake, swipe-away, PIN entry, and the
screen-timeout write/read-back form one continuous recovery boundary and belong in a
single manifest executed by the checked runner; do not split them into loose
commands.

- A preflight named action with `"screenUnlock": {"swipe": [...]}`: the swipe is a
  neutral-area gesture confirmed for the current device and orientation (never on
  notifications, shortcuts, or system controls). The runner wakes the device, swipes
  away the lock screen when needed, enters the PIN when the system password prompt
  appears, and reads back the unlocked state and the effective AWAKE timeout.
  `timeoutMs` overrides the project numeric timeout; set `"requirePin": true` when
  acceptance requires that the password prompt really appeared and was submitted.
- `screenUnlock` must be paired with the postflight named action
  `"restoreScreenTimeout": true`, restoring the original override or default value
  and reading it back for verification.
- System-level re-authentication after navigation (for example a password-manager
  prompt) uses the preflight `"systemPin": {"window": ..., "bundle": ...}`; confirm
  window/bundle from the real system prompt first.
- Passwords live in the project root `.device-local/lockscreen.json` (git-ignored,
  mode 0600), keyed by device alias with `model` and `password`; `password` is a
  JSON string preserving leading zeros, and an empty string means not configured.
  The runner reads it only after confirming the system password prompt, matches the
  entry via `context.deviceAlias` and the live `context.deviceModel`, and fails on
  any mismatch. Receipts redact the password input entirely: no PIN, digit count, or
  key coordinates.
- `scripts/run-device-protocol` starts the runner from the project root, so the PIN
  file always resolves to this project's `.device-local/lockscreen.json`; never put
  a password in a manifest, command line, log, or commit.

Direct lease-wrapped HDC is restricted to target discovery/reconnect,
`shell echo`, boot-completion readback, and artifact receive. Wake/timeout,
install/start, UI input, layout/screenshot, logs, traces, and other device-state
or evidence operations are rejected unless they are executed by the checked
manifest runner.

Host HDC keeps TCP target registrations in its background server. In a
short-lived Codex command, an auto-started server can otherwise die with the
command's process group. `device-lease run` launches direct `hdc` clients in a
new session so an auto-started server can outlive that command; protocol runners
retain their normal signal handling. After `tconn`, verify the same full TCP
target with a **separate** leased `list targets -v` call and then a separate
IP-directed `shell echo ok`. `Connect OK` alone is not recovery evidence.

Use `renew` during a long-lived scenario. Do not use `--force` without an
explicit user instruction. The default shared lease root is
`~/.hermes/device-leases`; `HARMONY_DEVICE_LEASE_DIR` can override it, while
the existing `NEXTE_DEVICE_LEASE_DIR` is honored for cross-project continuity.
