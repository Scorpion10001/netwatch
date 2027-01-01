#!/usr/bin/env bash
# netwatch - tells me when a device I don't know joins my network.
set -euo pipefail

trusted=trusted.txt
history=history.log
interval=${INTERVAL:-30}

die() { echo "$*" >&2; exit 1; }
usage() { die "usage: $0 scan | watch [interface] | trust <mac> <name>"; }

# prints: ip <tab> mac <tab> maker
scan() {
  (( EUID == 0 )) || die "scanning needs root, use sudo"
  command -v arp-scan >/dev/null || die "need arp-scan (sudo apt install arp-scan)"
  local opts=(--localnet --plain --retry=3)
  [[ -z ${iface:-} ]] || opts+=(--interface="$iface")
  arp-scan "${opts[@]}"
}

name_of() {
  [[ -f $trusted ]] || return 0
  awk -v m="$1" '$1 == m { $1 = ""; print substr($0, 2); exit }' "$trusted"
}

note() {
  echo "$(date '+%F %T') $*" | tee -a "$history"
}

watch_net() {
  declare -A missed=()   # devices currently here -> scans missed in a row
  declare -A seen
  local found ip mac maker name
  echo "watching every ${interval}s, ctrl+c to stop"

  while true; do
    if ! found=$(scan); then
      echo "scan failed, trying again" >&2
      sleep "$interval"; continue
    fi
    seen=()
    while IFS=$'\t' read -r ip mac maker; do
      [[ -n $mac ]] || continue
      mac=${mac,,}
      seen[$mac]=1
      if [[ -z ${missed[$mac]+x} ]]; then
        name=$(name_of "$mac")
        if [[ -n $name ]]; then
          note "JOINED  $name ($ip, $mac)"
        else
          note "UNKNOWN $ip $mac ${maker:-unknown maker}"
        fi
      fi
      missed[$mac]=0
    done <<< "$found"

    # phones nap, so only call it gone after 3 missed scans
    for mac in "${!missed[@]}"; do
      [[ -z ${seen[$mac]+x} ]] || continue
      missed[$mac]=$(( missed[$mac] + 1 ))
      if (( missed[$mac] >= 3 )); then
        name=$(name_of "$mac")
        note "LEFT    ${name:-$mac}"
        unset "missed[$mac]"
      fi
    done
    sleep "$interval"
  done
}

case ${1:-} in
  scan)
    found=$(scan)
    while IFS=$'\t' read -r ip mac maker; do
      [[ -n $mac ]] || continue
      name=$(name_of "${mac,,}")
      printf '%-15s %s  %s\n' "$ip" "${mac,,}" "${name:-?? $maker}"
    done <<< "$found" ;;
  watch)
    iface=${2:-}
    watch_net ;;
  trust)
    (( $# >= 3 )) || usage
    mac=${2,,}
    [[ $mac =~ ^([0-9a-f]{2}:){5}[0-9a-f]{2}$ ]] || die "that doesn't look like a MAC address"
    echo "$mac ${*:3}" >> "$trusted"
    echo "trusted ${*:3}" ;;
  *) usage ;;
esac
