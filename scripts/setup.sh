#!/usr/bin/env bash
set -euo pipefail
[[ $(id -u) -ne 0 ]] || { echo "Run as a non-root user"; exit 1; }
project=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
home="${1:-/work/.runtime/agent-home}"
if ss -H -ltn 'sport = :15034' | grep -q .; then
  echo "Port 15034 is already in use"; exit 1
fi
case "$(uname -m)" in
  x86_64) member=agent-leak-app-x86 ;;
  aarch64) member=agent-leak-app-arm64 ;;
  *) echo "Unsupported architecture"; exit 1 ;;
esac
mkdir -p "$home/bin" "$home/upload_files" "$home/api_keys" "$home/logs"
unzip -p "$project/assignment/agent-app-leak.zip" "$member" > "$home/bin/agent-leak-app"
chmod 755 "$home/bin/agent-leak-app"
printf '%s\n' agent_api_key_test > "$home/api_keys/secret.key"
chmod 600 "$home/api_keys/secret.key"
{
  printf 'export AGENT_HOME=%q\n' "$home"
  printf 'export AGENT_PORT=15034\n'
  printf 'export AGENT_UPLOAD_DIR=%q\n' "$home/upload_files"
  printf 'export AGENT_KEY_PATH=%q\n' "$home/api_keys"
  printf 'export AGENT_LOG_DIR=%q\n' "$home/logs"
  printf 'export AGENT_BINARY=%q\n' "$home/bin/agent-leak-app"
} > "$home/agent.env"
printf 'Ready. Both terminals: source %q\n' "$home/agent.env"
