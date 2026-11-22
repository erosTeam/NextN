#!/usr/bin/env bash
set -euo pipefail

# Pin the Node runtime to the one bundled with DevEco so hvigor's native build
# tasks (fs.rmdirSync with the legacy `recursive` option) keep working on hosts
# whose PATH Node is newer. Override with NEXTN_NODE_HOME when needed.
deveco_home="${DEVECO_HOME:-/Applications/DevEco-Studio.app/Contents}"
hvigorw="${HVIGORW:-$deveco_home/tools/hvigor/bin/hvigorw}"
node_home="${NEXTN_NODE_HOME:-$deveco_home/tools/node}"

if [ ! -x "$hvigorw" ]; then
  echo "hvigorw not found or not executable: $hvigorw" >&2
  exit 1
fi
if [ ! -x "$node_home/bin/node" ]; then
  echo "DevEco Node not found or not executable: $node_home/bin/node" >&2
  exit 1
fi

export NODE_HOME="$node_home"
export PATH="$node_home/bin:$PATH"
exec "$hvigorw" "$@"
