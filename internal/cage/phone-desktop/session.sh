#!/bin/bash
set -eu
desktop_runtime="${CAGE_DESKTOP_RUNTIME:-/run/cage-desktop}"
export DISPLAY="${CAGE_DESKTOP_DISPLAY:-:78}" XAUTHORITY="$desktop_runtime/Xauthority"
export XDG_RUNTIME_DIR=/run/cage-phone-desktop
exec /usr/bin/python3 /usr/local/lib/cage-phone-desktop/view.py "$@"
