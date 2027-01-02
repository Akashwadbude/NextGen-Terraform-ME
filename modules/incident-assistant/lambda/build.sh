#!/usr/bin/env bash
# =============================================================================
# File   : modules/incident-assistant/lambda/build.sh
# Purpose: Build the Lambda package into lambda/build/ (handler + dependencies).
#          Terraform zips that folder (archive_file in ../main.tf), so run this
#          before plan/apply of 05-observability. Jenkins does it in the
#          "Build Lambda" stage. Uses python3.13 if installed, otherwise python3.
#          Needs a recent pip: pip 21 never finishes resolving the packages.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")"

python=$(command -v python3.13 || command -v python3)

rm -rf build
mkdir -p build

# Wheels for the Lambda runtime (Linux x86_64, Python 3.13), whatever machine builds it.
"$python" -m pip install \
  --quiet \
  --requirement requirements.txt \
  --target build \
  --platform manylinux2014_x86_64 \
  --implementation cp \
  --python-version 3.13 \
  --only-binary=:all:

cp src/*.py build/
echo "Lambda package ready in $(pwd)/build"
