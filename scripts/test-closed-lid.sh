#!/bin/bash
# Temporary diagnostic only. Must be run by the user from Terminal.
set -euo pipefail
if [[ "$(id -u)" != 0 ]]; then
  echo "Run from Terminal using sudo /bin/bash $0"
  exit 1
fi
read_state() {
  /usr/bin/pmset -g | /usr/bin/awk 'tolower($1)=="sleepdisabled" {print $2}'
}
before="$(read_state)"
if [[ -n "$before" && "$before" != 0 ]]; then
  echo "SleepDisabled is already enabled or unknown. No changes made."
  exit 1
fi
battery="$(/usr/bin/pmset -g batt)"
percent="$(printf '%s\n' "$battery" | /usr/bin/sed -nE 's/.*[[:space:]]([0-9]+)%;.*/\1/p' | /usr/bin/head -1)"
if [[ ! "$percent" =~ ^[0-9]+$ ]] || (( percent < 25 )); then
  echo "Battery level unknown or below 25%. Connect power before testing."
  exit 1
fi
restore() {
  if ! /usr/bin/pmset -a disablesleep 0; then
    echo "RESTORE FAILED. Run sudo pmset -a disablesleep 0 manually." >&2
  elif [[ "$(read_state)" == 1 ]]; then
    echo "RESTORE NOT CONFIRMED. Run sudo pmset -a disablesleep 0 manually." >&2
  else
    echo "Sleep restored."
  fi
}
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
/usr/bin/pmset -a disablesleep 1
if [[ "$(read_state)" != 1 ]]; then
  echo "SleepDisabled=1 was not confirmed. Test aborted."
  exit 1
fi
echo "Active. Close lid for 10–15 seconds, then reopen. Do not put Mac in a bag."
echo "Watch timestamps: a long gap indicates the process stopped running."
end=$(( $(/bin/date +%s) + 45 ))
while (( $(/bin/date +%s) < end )); do
  /bin/date '+%H:%M:%S alive'
  /bin/sleep 2
done
