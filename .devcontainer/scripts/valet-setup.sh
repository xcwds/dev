#!/usr/bin/env bash
# valet-setup (dev's postStartCommand): exchange the enrollment code for the
# job's session token, then route git, HTTPS and MCP through Valet. Adapted
# from Valet's deploy/devcontainer/valet-setup.sh.
set -euo pipefail
: "${VALET_URL:=http://valet:14401}"
dir=$HOME/.valet
token_file=$dir/token
proxy_host=$(sed -E 's#^https?://([^:/]+).*#\1#' <<<"$VALET_URL")

# valet-enroll removes the token when the job has ended and leaves a new code.
if [ ! -s "$token_file" ]; then
	valet session login --url "$VALET_URL" --token-file "$token_file"
fi

# Git: GitHub URLs go to Valet, HTTPS and SSH forms alike: the workspace is
# the host's checkout, whose origin may be git@github.com:…, and SSH has no
# route out of agentnet. The host keeps its own config and keys. The helper
# reads the token at use, so it's never stored in the git config.
git config --global --replace-all url."$VALET_URL/git/github/".insteadOf https://github.com/
git config --global --add url."$VALET_URL/git/github/".insteadOf git@github.com:
git config --global --add url."$VALET_URL/git/github/".insteadOf ssh://git@github.com/
git config --global credential."$VALET_URL".helper \
	"!f() { test \"\$1\" = get && echo username=valet && echo \"password=\$(cat '$token_file')\"; }; f"

# HTTPS through Valet's proxy, with the token as the proxy password.
cat >"$dir/env" <<ENV
export VALET_TOKEN="\$(cat '$token_file')"
export HTTPS_PROXY="http://agent:\${VALET_TOKEN}@$proxy_host:14402" https_proxy="http://agent:\${VALET_TOKEN}@$proxy_host:14402"
export NO_PROXY="$proxy_host" no_proxy="$proxy_host"
ENV
chmod 0600 "$dir/env"
for rc in "$HOME/.bashrc" "$HOME/.profile"; do
	grep -qs '.valet/env' "$rc" || echo '[ -f ~/.valet/env ] && . ~/.valet/env' >>"$rc"
done

# MCP: register Valet with Claude Code, if it's installed.
if command -v claude >/dev/null; then
	claude mcp remove --scope user valet >/dev/null 2>&1 || true
	claude mcp add --scope user --transport http valet "$VALET_URL/mcp" \
		--header "Authorization: Bearer $(cat "$token_file")"
fi
echo "valet-setup: git, HTTPS and MCP go through $VALET_URL"
