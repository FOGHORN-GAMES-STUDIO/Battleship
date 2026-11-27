#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
STAGE="${ROOT}/build/dmg_stage"
OUT="${ROOT}/build/installer/Battleship-macos-universal.dmg"
APP_NAME="Battleship.app"
SRC_ZIP="${ROOT}/build/macos/Battleship.zip"
SRC_DIR="${ROOT}/build/macos"

mkdir -p "${ROOT}/build/installer"
rm -rf "${STAGE}"
mkdir -p "${STAGE}"

if [[ -f "${SRC_ZIP}" ]]; then
  unzip -q "${SRC_ZIP}" -d "${STAGE}"
elif [[ -d "${SRC_DIR}/${APP_NAME}" ]]; then
  cp -R "${SRC_DIR}/${APP_NAME}" "${STAGE}/"
else
  # Flatten whatever Godot wrote under build/macos
  FOUND="$(find "${SRC_DIR}" -maxdepth 3 -name '*.app' -type d | head -n 1 || true)"
  if [[ -z "${FOUND}" ]]; then
    echo "No .app found under ${SRC_DIR}" >&2
    ls -laR "${SRC_DIR}" >&2 || true
    exit 1
  fi
  cp -R "${FOUND}" "${STAGE}/"
fi

# Ensure top-level app name
if [[ ! -d "${STAGE}/${APP_NAME}" ]]; then
  FOUND="$(find "${STAGE}" -maxdepth 3 -name '*.app' -type d | head -n 1)"
  mv "${FOUND}" "${STAGE}/${APP_NAME}"
fi

# Optional Applications symlink for drag-install UX
ln -sf /Applications "${STAGE}/Applications"

rm -f "${OUT}"
hdiutil create \
  -volname "Battleship" \
  -srcfolder "${STAGE}" \
  -ov \
  -format UDZO \
  "${OUT}"

echo "Created ${OUT}"
ls -lah "${OUT}"
