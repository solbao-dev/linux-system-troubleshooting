#!/usr/bin/env bash
# Read-only observation of one PID; no application start or automatic recovery.
set -euo pipefail
if [[ $# -ne 3 || ! $1 =~ ^[1-9][0-9]*$ || ! $2 =~ ^[1-9][0-9]*$ ]]; then
  echo "Usage: bash scripts/monitor.sh PID COUNT OUTPUT_FILE" >&2; exit 1
fi
pid=$1
count=$2
output=$3
[[ -d /proc/$pid ]] || { echo "PID does not exist: $pid" >&2; exit 1; }
# Refuse overwrite so a previous experiment's evidence is preserved.
[[ ! -e $output ]] || { echo "Output already exists: $output" >&2; exit 1; }
mkdir -p -- "$(dirname -- "$output")"
{
  printf '# started=%s pid=%s interval=1s count=%s rss_unit=KiB cpu=ps_lifetime_average\n' "$(date -Is)" "$pid" "$count"
  printf '# timestamp pid ppid stat cpu_percent mem_percent rss_KiB elapsed_seconds threads command\n'
  for ((i=0; i<count; i++)); do
    row=$(ps -p "$pid" -o pid=,ppid=,stat=,pcpu=,pmem=,rss=,etimes=,nlwp=,comm= || true)
    if [[ -z $row ]]; then
      printf '%s PROCESS_EXITED pid=%s\n' "$(date -Is)" "$pid"
      break
    fi
    printf '%s %s\n' "$(date -Is)" "$row"
    if [[ $(awk '{print $3}' <<< "$row") == Z* ]]; then
      printf '%s PROCESS_ZOMBIE pid=%s\n' "$(date -Is)" "$pid"
      break
    fi
    if ((i+1<count)); then sleep 1; fi
  done
} | tee -- "$output"
