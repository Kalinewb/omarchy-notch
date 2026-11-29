#!/bin/bash

# What the pointer finds on the notch.
#
#   ./dev/hover.sh
#
# The report: the battery readout in the open notch was pressed, the notch closed to its resting
# state, and then grew black and empty under the pointer. Two causes. The readout is not a button, so
# the press reached the notch and closed it; and the hover view opened whenever it was configured to
# show something, whether or not there was anything to show (media with nothing playing, a widget
# that is not installed).
#
#   A. hovering with nothing to show leaves the notch as it is, shown or auto-hidden.
#   B. hovering with something to show (a glance item, a widget) still opens the hover view.
#   C. a real click on the open notch's readout does nothing; a real click on bare notch still closes
#      it, and opens it from rest.
#
# Real Bar.qml in a throwaway notch with Omarchy's real audio widget. Clicks are Qt's own, delivered
# to the notch window; the user's pointer is not moved and nothing live is touched.

set -uo pipefail

GREEN=$'\e[32m'; RED=$'\e[31m'; DIM=$'\e[2m'; BOLD=$'\e[1m'; RESET=$'\e[0m'
REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
failures=0; checks=0
check() { # check <description> <expected> <actual>
  checks=$((checks + 1))
  if [[ $2 == "$3" ]]; then echo "  ${GREEN}pass${RESET}  $1"
  else echo "  ${RED}FAIL${RESET}  $1 ${DIM}(expected '$2', got '$3')${RESET}"; failures=$((failures + 1)); fi
}
settle() { # settle <want> <command...>
  local want=$1; shift
  local got="" deadline=$((SECONDS + ${SETTLE_SECONDS:-8}))
  while :; do
    got=$("$@" 2>/dev/null)
    [[ $got == "$want" ]] && break
    (( SECONDS >= deadline )) && break
    sleep 0.05
  done
  printf '%s' "$got"
}

SHELL_PATH=$(systemctl --user show-environment 2>/dev/null | sed -n 's/^OMARCHY_PATH=//p' | tail -n 1)
: "${SHELL_PATH:=${OMARCHY_PATH:-/usr/share/omarchy}}"

sb=$(mktemp -d "${TMPDIR:-/tmp}/omarchy-notch-hover.XXXXXX")
qs_pid=""
cleanup() { [[ -n $qs_pid ]] && kill "$qs_pid" 2>/dev/null; rm -rf "$sb"; }
trap cleanup EXIT

nroot="$sb/root"
mkdir -p "$nroot" "$sb/setup-home/.config/omarchy" "$sb/setup-state" "$sb/setup-run"
for dir in Commons Ui services; do ln -sfn "$SHELL_PATH/shell/$dir" "$nroot/$dir"; done
ln -sfn "$REPO" "$nroot/notch"
cp "$REPO/dev/harness/hover-shell.qml" "$nroot/shell.qml"
echo '{"bar":{"id":"kalinewb.notch","layout":{"left":[],"center":[],"right":[]}}}' >"$sb/setup-home/.config/omarchy/shell.json"

notch() { quickshell ipc -p "$nroot" call notch "$@" 2>/dev/null; }
harness() { quickshell ipc -p "$nroot" call harness "$@" 2>/dev/null; }
notch_ready() { [[ $(notch geometry) == \{* ]] && echo yes || echo no; }
drawing() { notch geometry | jq -r '.widgets.slots >= 1'; }
shape() { notch geometry | jq -r '"\(.state) \(.view)"'; }
state() { notch geometry | jq -r '.state'; }

start() { # start <notch config json>
  env OMARCHY_SHELL_PATH="$SHELL_PATH/shell" NOTCH_HARNESS=1 NOTCH_NO_KEYBINDS=1 NOTCH_MENU_DRY_RUN=1 \
    NOTCH_FORCE_SETUP=1 NOTCH_SETUP_HOME="$sb/setup-home" NOTCH_SETUP_CONFIG_DIR="$sb/setup-home/.config" \
    NOTCH_SETUP_TOGGLES_DIR="$sb/setup-home/toggles" NOTCH_SETUP_STATE_DIR="$sb/setup-state" \
    NOTCH_SETUP_STATUS="$sb/setup-run/setup.json" NOTCH_SETUP_PLUGINS_STATE=true \
    NOTCH_HARNESS_CONFIG="$1" \
    quickshell -p "$nroot" -n >>"$sb/qs.log" 2>&1 &
  qs_pid=$!
  settle yes notch_ready >/dev/null
  settle true drawing >/dev/null
  sleep 0.8
}
stop() { kill "$qs_pid" 2>/dev/null; wait "$qs_pid" 2>/dev/null; qs_pid=""; }
# The pointer arrives, and long enough passes for the hover to have acted. A check that something did
# NOT happen has no state to poll for, so the wait is the measurement.
hover() { notch pointer true >/dev/null; sleep 0.8; }
leave() { notch pointer false >/dev/null; sleep 0.8; }

# The user's own settings: opened by a click, hovering shows the media and a widget that is gone.
NOTHING='"openWith":["click"],"hoverItems":["media"],"hoverPlugins":["acme.absent"]'
CFG='"batteryPeek":false'

echo "${BOLD}A. Nothing to show${RESET}"
start "{$CFG,$NOTHING,\"autoHide\":false}"
hover
check "1. hovering with nothing playing and no such widget: the resting notch stays" "compact" "$(state)"
leave
stop
start "{$CFG,$NOTHING,\"autoHide\":true}"
hover
check "2. auto-hidden, the same: it is not grown into an empty hover view" "false" \
  "$(notch geometry | jq -r '.open.hover')"
leave
stop

echo; echo "${BOLD}B. Something to show${RESET}"
start "{$CFG,\"openWith\":[\"click\"],\"hoverItems\":[\"clock\"],\"autoHide\":false}"
hover
check "3. a clock to show: the hover view opens" "expanded hover" "$(shape)"
leave
check "4. …and closes when the pointer leaves" "compact" "$(settle compact state)"
stop
start "{$CFG,\"openWith\":[\"click\"],\"hoverItems\":[\"media\"],\"hoverPlugins\":[\"audio\"],\"autoHide\":false}"
hover
check "5. nothing playing but a widget to show: the hover view opens" "expanded hover" "$(shape)"
leave
stop

echo; echo "${BOLD}C. A press on the open notch${RESET}"
start "{$CFG,$NOTHING,\"expanded\":[\"battery\"],\"autoHide\":false}"
notch simulateBattery charging 85 >/dev/null
check "6. a click on bare notch opens it from rest" "expanded widgets" \
  "$(harness click island 0.5 >/dev/null; settle "expanded widgets" shape)"
sleep 0.5
check "7. the open notch shows the battery readout, and it is clicked" "clicked" "$(harness click openGlance 0.5)"
sleep 0.8
check "8. …which does nothing: the notch stays open" "expanded widgets" "$(shape)"
check "9. a click on bare notch still closes it" "compact" \
  "$(harness click island 0.15 >/dev/null; settle compact state)"
stop

check "10. no QML errors in any of it" "0" \
  "$(grep -ci 'TypeError\|ReferenceError\|binding loop' "$sb/qs.log" || true)"

echo
if (( failures )); then echo "${RED}${failures} of ${checks} checks failed${RESET}"; exit 1; fi
echo "${GREEN}All ${checks} checks pass${RESET}"
