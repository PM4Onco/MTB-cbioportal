#!/usr/bin/env bash
# Baut das Image per Multi-Stage-Dockerfile (Core- und Frontend-Stage laufen
# in Docker, auf dem Host werden nur Docker/buildx benoetigt). Dieses Skript
# setzt nur Tags und optional Multi-Arch-Push.
#
# Einfacher Build ohne Skript: docker build -t <tag> services/cbioportal
#
# Aufruf: tools/build-image.sh [tag]   (Standard: 7.1.1-ukf)
# Ueberschreibbar: CORE_REPO, CORE_REF, FRONTEND_REPO, FRONTEND_COMMIT,
#                  BRANCH_ENV, IMAGE, PLATFORMS, PUSH (1=push, 0=lade lokal)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE="${IMAGE:-ghcr.io/ukf-pauli/cbioportal-image}"
PUSH="${PUSH:-0}"
TAG="${1:-7.1.1-ukf}"

BUILDX=(buildx build)
for var in CORE_REPO CORE_REF FRONTEND_REPO FRONTEND_COMMIT BRANCH_ENV; do
  if [ -n "${!var:-}" ]; then
    BUILDX+=(--build-arg "$var=${!var}")
  fi
done
BUILDX+=(-t "$IMAGE:$TAG")
if [ "$PUSH" = "1" ]; then
  BUILDX+=(--platform "${PLATFORMS:-linux/amd64,linux/arm64}" --push)
  # Mit docker-container-Buildern hat BuildKit keinen Zugriff auf den
  # Host-Credential-Store; Registry-Auth kommt daher per Secret.
  if [ -n "${REG_AUTH:-}" ]; then
    BUILDX+=(--secret "id=regauth,src=$REG_AUTH")
  fi
else
  BUILDX+=(--load)
fi
docker "${BUILDX[@]}" "$ROOT/services/cbioportal"
if [ "$PUSH" != "1" ]; then
  docker image inspect "$IMAGE:$TAG" --format 'Image-ID: {{.Id}}'
  echo "Core-Commit: $(docker run --rm --entrypoint cat "$IMAGE:$TAG" /core/REVISION)"
fi
