#!/bin/sh
# valet-enroll (one-shot, root, egress network only): make sure dev has a
# live job. If its job is still active, keep it; otherwise create one from
# valet/job.env and leave the one-time enrollment code in the session volume,
# where dev's valet-setup exchanges it. The admin token stays in this
# container; dev only ever sees the code and, after login, its session token.
set -eu
export VALET_DATA_DIR=/data VALET_ADMIN_URL=http://valet-admin:14400
owner=1000:1000 # vscode in dev
s=/session

chown "$owner" "$s"
chmod 0700 "$s"
old=$(cat "$s/job" 2>/dev/null || true)
active=false
if [ -n "$old" ] && valet job show "$old" 2>/dev/null | grep -Eq '"state": *"active"'; then
	active=true
fi
if [ "$active" = true ] && [ -s "$s/token" ]; then
	echo "valet-enroll: job $old is still active"
	exit 0
fi
# A job whose session token is gone can't be used again: end it now rather
# than leave it active until its TTL.
if [ "$active" = true ]; then
	valet job revoke "$old" --reason "replaced by valet-enroll: its session token is gone" || true
fi

rm -f "$s/token" "$s/env" "$s/code" "$s/job"
set -- --role "${VALET_ROLE:?set VALET_ROLE in valet/job.env}" --ttl "${VALET_TTL:-8h}"
for r in ${VALET_REPOS:?set VALET_REPOS in valet/job.env}; do
	set -- "$@" --repo "$r"
done
out=$(valet job create "$@" --enroll --json)
code=$(printf '%s' "$out" | sed -n 's/.*"code": *"\(vlt_enroll_[a-z0-9]*\)".*/\1/p')
job=$(printf '%s' "$out" | tr -d '\n' | sed -n 's/.*"job": *{ *"id": *"\(job-[a-z0-9]*\)".*/\1/p')
if [ -z "$code" ] || [ -z "$job" ]; then
	echo "valet-enroll: unexpected answer from valet job create" >&2
	exit 1
fi
(umask 077 && printf '%s\n' "$code" >"$s/code" && printf '%s\n' "$job" >"$s/job")
chown "$owner" "$s/code" "$s/job"
echo "valet-enroll: created job $job ($VALET_ROLE on $VALET_REPOS for ${VALET_TTL:-8h})"
