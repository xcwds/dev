#!/bin/sh
# valet-init (one-shot, root, no network): make Valet's master key once, and
# give the key and the data volume to Valet's user. Never replaces a key.
set -eu
valet_user=65532:65532 # the distroless nonroot user Valet runs as
if [ ! -s /keys/master.key ]; then
	valet secrets init-key --out /keys/master.key
	echo "valet-init: created a master key in the valet-keys volume; back it up (see .devcontainer/README.md)"
fi
chown "$valet_user" /keys/master.key /data
chmod 0600 /keys/master.key
chmod 0700 /data
