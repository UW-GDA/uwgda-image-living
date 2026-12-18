#!/usr/bin/env bash
# Re-solve environment.yml against the pinned base image and rewrite the lock files.
#   scripts/relock.sh
# Builds a throwaway image with ENV_SOURCE=yml, then exports the solved package set.
# Review the diff of conda-linux-64.lock / pip.lock.txt, update the pins in
# environment.yml to match if needed, rebuild normally and re-run the tests.
set -euo pipefail
cd "$(dirname "$0")/.."
TAG=gda-image-relock:tmp
docker build --build-arg ENV_SOURCE=yml -t "$TAG" .
{
  echo "# Explicit conda lock for the course image (linux-64), exported from the built image with"
  echo "#   conda list --explicit --md5 -n base"
  echo "# Base image: see the FROM line in Dockerfile. Regenerate with scripts/relock.sh."
  docker run --rm --entrypoint conda "$TAG" list --explicit --md5 -n base | grep -v '^# This file may\|^# \$ conda create'
} > conda-linux-64.lock
{
  echo "# PyPI packages installed on top of conda-linux-64.lock (without dependencies: those are all in the conda lock)"
  docker run --rm --entrypoint conda "$TAG" list -n base --json \
    | python3 -c "import json,sys; [print(f\"{p['name']}=={p['version']}\") for p in json.load(sys.stdin) if p['channel']=='pypi']"
} > pip.lock.txt
git diff --stat -- conda-linux-64.lock pip.lock.txt
