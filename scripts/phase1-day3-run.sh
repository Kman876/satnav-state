#!/usr/bin/env bash
# SatNav OS — Phase 1, DAY 3: Verification + Build Readiness (inside Docker)
# Adopt into Docker: run on the Kali host. Target is Android Automotive (AAOS)
# for the vehicle head unit.
# CORRECTIONS vs original spec (verified 2026-06-25):
#   - Device tree lives at device/brcm/rpi5 (not device/raspberrypi).
#   - Lunch target is aosp_rpi5_car-trunk_staging-userdebug (Android Automotive),
#     not rpi5-userdebug.
set -euo pipefail

PROJ="$HOME/projects/satnav-os"
AOSP="$PROJ/aosp"
LOG="$PROJ/logs/phase1-day3.log"
mkdir -p "$PROJ/logs"
exec > >(tee -a "$LOG") 2>&1
echo "===== Phase1 DAY3 $(date -u '+%FT%TZ') ====="

docker image inspect aosp-builder >/dev/null 2>&1 || { echo "FAIL: aosp-builder image missing — run Day 1 first"; exit 1; }

docker run --rm -v "$AOSP":/aosp aosp-builder bash -lc '
  set -euo pipefail
  cd /aosp
  echo "1. Verify sync + tree structure"
  test -d .repo || { echo "FAIL: no .repo"; exit 1; }
  for d in build/make device/brcm/rpi5 frameworks/base; do
    test -d "$d" && echo "   OK: $d" || { echo "   FAIL: missing $d"; exit 1; }
  done
  echo "2. Verify Pi 5 device tree"
  ls -d device/brcm/rpi5 device/brcm/rpi5-kernel 2>/dev/null && echo "   device tree present"
  echo "3. envsetup + Automotive lunch target"
  source build/envsetup.sh
  lunch aosp_rpi5_car-trunk_staging-userdebug
  echo "   lunch OK: $TARGET_PRODUCT-$TARGET_BUILD_VARIANT"
  echo "4. make -n dry-run (build-system readiness, no compile)"
  make -n >/tmp/dryrun.txt 2>&1 && echo "   make -n OK ($(wc -l </tmp/dryrun.txt) planned lines)" || { echo "   FAIL: make -n"; tail -20 /tmp/dryrun.txt; exit 1; }
  echo "5. BUILD READY: $TARGET_PRODUCT-$TARGET_BUILD_VARIANT"
'
echo "===== DAY3 COMPLETE — build readiness verified ====="
