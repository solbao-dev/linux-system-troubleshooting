#!/usr/bin/env bash
set -euo pipefail

if (($# != 5)); then
  echo "Usage: bash scripts/run_experiment.sh NAME MEMORY_LIMIT CPU_MAX_OCCUPY MULTI_THREAD_ENABLE MONITOR_COUNT" >&2
  exit 2
fi

name=$1
memory_limit=$2
cpu_limit=$3
threads=$4
monitor_count=$5

source /work/.runtime/agent-home/agent.env
export MEMORY_LIMIT=$memory_limit
export CPU_MAX_OCCUPY=$cpu_limit
export MULTI_THREAD_ENABLE=$threads

case_dir="/work/evidence/${name}"
mkdir -p "$case_dir"
app_log="$case_dir/application.log"
monitor_log="$case_dir/monitor.log"

"$AGENT_BINARY" 2>&1 | tee "$app_log" &
app_shell_pid=$!
worker_pid=""
for _ in $(seq 1 100); do
  worker_pid=$(pgrep -n -x agent-leak-app || true)
  [[ -n "$worker_pid" ]] && break
  sleep 0.1
done

if [[ -z "$worker_pid" ]]; then
  echo "No agent-leak-app PID appeared" >&2
  wait "$app_shell_pid" || true
  exit 1
fi

printf 'EXPERIMENT=%s\nMEMORY_LIMIT=%s\nCPU_MAX_OCCUPY=%s\nMULTI_THREAD_ENABLE=%s\nPID=%s\n' \
  "$name" "$MEMORY_LIMIT" "$CPU_MAX_OCCUPY" "$MULTI_THREAD_ENABLE" "$worker_pid" | tee "$case_dir/settings.txt"

bash scripts/monitor.sh "$worker_pid" "$monitor_count" "$monitor_log" || true

if kill -0 "$worker_pid" 2>/dev/null; then
  kill -TERM "$worker_pid" 2>/dev/null || true
  sleep 1
  kill -KILL "$worker_pid" 2>/dev/null || true
fi
ps -p "$worker_pid" -o pid,ppid,stat,pcpu,pmem,rss,etimes,nlwp,comm > "$case_dir/process-final.txt" 2>&1 || true
ps -L -p "$worker_pid" -o pid,lwp,stat,wchan:32,pcpu,pmem,comm > "$case_dir/threads-final.txt" 2>&1 || true
printf 'experiment=%s\napp_log=%s\nmonitor_log=%s\n' "$name" "$app_log" "$monitor_log" > "$case_dir/result.txt"
wait "$app_shell_pid" || true
