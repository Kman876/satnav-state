#!/usr/bin/env bash
# SatNav OS — Phase 1, DAY 1: Environment Setup (Dockerized build station)
# Adopt into Docker: run this on the Kali host. It provisions the aosp-builder
# image (which carries all AOSP build deps + repo + JDK 21), so no host apt/sudo
# is needed. Idempotent.
set -euo pipefail

PROJ="$HOME/projects/satnav-os"
LOG="$PROJ/logs/phase1-day1.log"
mkdir -p "$PROJ/logs" "$PROJ/docker" "$PROJ/aosp"
exec > >(tee -a "$LOG") 2>&1
echo "===== Phase1 DAY1 $(date -u '+%FT%TZ') ====="
fail(){ echo "FAIL: $*"; exit 1; }

# 1. Disk space — minimum 250GB free
AVAIL=$(df -BG --output=avail / | tail -1 | tr -dc '0-9')
echo "1. Disk free: ${AVAIL}G"; [ "${AVAIL:-0}" -ge 250 ] || fail "disk <250G"

# 2. RAM — minimum 16GB (report; 15.x GiB rounds to 16GB hardware)
RAM=$(free -g | awk '/Mem:/{print $2}')
echo "2. RAM: ${RAM}G (+swap $(free -g|awk '/Swap:/{print $2}')G)"; [ "${RAM:-0}" -ge 15 ] || fail "RAM <16G"

# 3-5. Build deps + repo tool + git identity are baked into the image. Build it.
cat > "$PROJ/docker/Dockerfile" <<'DOCKER'
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
      git-core gnupg flex bison build-essential zip curl zlib1g-dev \
      libc6-dev-i386 x11proto-core-dev libx11-dev lib32z1-dev \
      libgl1-mesa-dev libxml2-utils xsltproc unzip fontconfig \
      python3 python3-pip openjdk-21-jdk ccache rsync bc kmod libssl-dev rfkill \
    && (apt-get install -y libncurses5 lib32ncurses6 || true) \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o /usr/local/bin/repo \
    && chmod a+x /usr/local/bin/repo
# ubuntu:24.04 default user 'ubuntu' is UID/GID 1000 = host kaif -> bind-mounted
# files stay owned by the host user.
USER ubuntu
ENV HOME=/home/ubuntu
WORKDIR /aosp
RUN git config --global user.email "build@satnav.local" \
    && git config --global user.name  "SatNav Build" \
    && git config --global color.ui false
CMD ["/bin/bash"]
DOCKER

echo "3-5. Building aosp-builder image (deps + repo + git identity)..."
docker build -t aosp-builder "$PROJ/docker"
echo "    verifying toolchain inside image:"
docker run --rm aosp-builder bash -lc 'id -un; java -version 2>&1|head -1; python3 --version; git --version; ls -l /usr/local/bin/repo|tr -s " "'

# 6. AOSP source dir
echo "6. Source dir: $PROJ/aosp"; test -d "$PROJ/aosp" || fail "aosp dir missing"

echo "===== DAY1 COMPLETE — build station ready ====="
