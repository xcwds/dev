#!/usr/bin/env bash
# Run the valet CLI in this devcontainer's Valet sidecar, from the host
# (the admin port isn't published, and dev can't reach it):
#
#   .devcontainer/valet.sh account link github
#   .devcontainer/valet.sh secrets set github/client-secret < client-secret.txt
#   .devcontainer/valet.sh audit tail
#   .devcontainer/valet.sh job list
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
id=$(docker ps -q \
	--filter "label=com.docker.compose.project.working_dir=$dir" \
	--filter label=com.docker.compose.service=valet)
if [ -z "$id" ]; then
	echo "no running Valet sidecar for $dir: open the devcontainer first" >&2
	exit 1
fi
tty=()
[ -t 0 ] && [ -t 1 ] && tty=(-t)
exec docker exec -i "${tty[@]}" "$id" valet "$@"
