#!/usr/bin/env bash
# SatNav OS — Phase 1, DAY 2: Repo Init + Pi 5 Manifests + Sync (inside Docker)
# Adopt into Docker: run on the Kali host. All git/repo work happens inside the
# aosp-builder container against the bind-mounted host source tree, so the ~200GB+
# checkout lands on disk owned by you (kaif), not root.
# CORRECTIONS vs original spec (verified 2026-06-25):
#   - KonstaKANG/android_local_manifests is 404; the real repo is
#     raspberry-vanilla/android_local_manifest (KonstaKANG's project).
#   - Branch must be android-16.0.0_r1 to match the AOSP tag; the rolling
#     android-16.0 branch breaks the manifest merge (removes a non-existent
#     external/libcamera project).
set -euo pipefail

PROJ="$HOME/projects/satnav-os"
AOSP="$PROJ/aosp"
LOG="$PROJ/logs/phase1-day2.log"
mkdir -p "$PROJ/logs"
exec > >(tee -a "$LOG") 2>&1
echo "===== Phase1 DAY2 $(date -u '+%FT%TZ') ====="

docker image inspect aosp-builder >/dev/null 2>&1 || { echo "FAIL: aosp-builder image missing — run Day 1 first"; exit 1; }

docker run --rm -v "$AOSP":/aosp aosp-builder bash -lc '
  set -euo pipefail
  cd /aosp
  echo "1. repo init @ android-16.0.0_r1"
  repo init --depth=1 -u https://android.googlesource.com/platform/manifest -b android-16.0.0_r1
  echo "2. Pi 5 local manifests (raspberry-vanilla, branch android-16.0.0_r1)"
  rm -rf .repo/local_manifests
  git clone https://github.com/raspberry-vanilla/android_local_manifest -b android-16.0.0_r1 .repo/local_manifests
  echo "   validating merged manifest..."
  repo manifest >/dev/null && echo "   manifest merge OK"
  echo "3. repo sync -j4 (this is the long one)"
  repo sync -c -j4 --no-clone-bundle --no-tags --fail-fast
'
echo "===== DAY2 COMPLETE — source synced ====="
