#!/usr/bin/env bats
# podman-tidy keeps the latest image versions, ages out stopped containers and
# orphaned volumes (sparing keep=true), and does nothing when the podman machine
# is down. A stub podman records its calls.

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  STUBS="$BATS_TEST_TMPDIR/stubs"
  export CALLS="$BATS_TEST_TMPDIR/calls" UP="$BATS_TEST_TMPDIR/up"
  mkdir -p "$STUBS"
  cat >"$STUBS/podman" <<'STUB'
#!/bin/sh
[ "$1" = info ] && { [ -f "$UP" ]; exit $?; }
echo "$*" >>"$CALLS"
STUB
  chmod 0755 "$STUBS/podman"
  export PATH="$STUBS:$PATH"
  : >"$CALLS"
}

@test "a running machine is tidied with the default ages" {
  touch "$UP"
  run sh "$ROOT/home/dot_local/bin/executable_podman-tidy"
  [ "$status" -eq 0 ]
  grep -qx 'image prune -f' "$CALLS"
  grep -qx 'container prune -f --filter until=168h' "$CALLS"
  grep -qx 'volume prune -f --filter until=336h --filter label!=keep=true' "$CALLS"
  ! grep -q -- 'prune -a' "$CALLS"
}

@test "a stopped machine is left alone" {
  run sh "$ROOT/home/dot_local/bin/executable_podman-tidy"
  [ "$status" -eq 0 ]
  [ ! -s "$CALLS" ]
}
