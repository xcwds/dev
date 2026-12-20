# The dev container, and the one-shot helpers that set up its Valet sidecar.
# It holds no GitHub credential: the valet CLI comes from Valet's image, and
# git, MCP and HTTPS are pointed at Valet when the container starts.
ARG VALET_IMAGE=ghcr.io/xcwds/valet:dev
FROM ${VALET_IMAGE} AS valet

FROM mcr.microsoft.com/devcontainers/base:bookworm
COPY --from=valet /usr/local/bin/valet /usr/local/bin/valet
COPY --chmod=0755 scripts/valet-init.sh /usr/local/bin/valet-init
COPY --chmod=0755 scripts/valet-enroll.sh /usr/local/bin/valet-enroll
COPY --chmod=0755 scripts/valet-setup.sh /usr/local/bin/valet-setup
