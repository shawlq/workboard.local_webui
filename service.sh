#!/usr/bin/env bash
# LocalWebui (Open WebUI) 服务管理：./service.sh start|stop|restart|status
set -euo pipefail
cd "$(dirname "$0")"

NAME="LocalWebui"
CONTAINER_NAME="${CONTAINER_NAME:-open-webui}"
HOST_PORT="${HOST_PORT:-12003}"
START_SCRIPT="${START_SCRIPT:-/home/atom/workdir/workboard/notes/scripts/launcher/start_webui.sh}"

container_exists() {
  docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "${CONTAINER_NAME}"
}

container_running() {
  docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "${CONTAINER_NAME}"
}

cmd_status() {
  if container_running; then
    local state
    state=$(docker inspect -f '{{.State.Status}}' "${CONTAINER_NAME}" 2>/dev/null || echo unknown)
    echo "${NAME}: running (container ${CONTAINER_NAME}, port ${HOST_PORT}, state ${state})"
    return 0
  fi
  if container_exists; then
    echo "${NAME}: stopped (container ${CONTAINER_NAME} exists, port ${HOST_PORT})"
    return 1
  fi
  echo "${NAME}: stopped (no container ${CONTAINER_NAME}, port ${HOST_PORT})"
  return 1
}

cmd_start() {
  if container_running; then
    echo "${NAME}: already running (container ${CONTAINER_NAME})"
    return 0
  fi

  if container_exists; then
    echo "${NAME}: starting existing container ${CONTAINER_NAME}..."
    docker start "${CONTAINER_NAME}" >/dev/null
    # wait briefly for healthy/up
    for _ in $(seq 1 30); do
      if container_running; then
        echo "${NAME}: started (container ${CONTAINER_NAME}, port ${HOST_PORT})"
        return 0
      fi
      sleep 0.2
    done
    echo "${NAME}: failed to start container ${CONTAINER_NAME}"
    return 1
  fi

  if [[ ! -x "${START_SCRIPT}" ]]; then
    echo "${NAME}: container missing and start script not found: ${START_SCRIPT}"
    return 1
  fi

  echo "${NAME}: creating container via ${START_SCRIPT}..."
  CONTAINER_NAME="${CONTAINER_NAME}" HOST_PORT="${HOST_PORT}" "${START_SCRIPT}"
  if container_running; then
    echo "${NAME}: started (container ${CONTAINER_NAME}, port ${HOST_PORT})"
    return 0
  fi
  echo "${NAME}: failed to create/start container ${CONTAINER_NAME}"
  return 1
}

cmd_stop() {
  if ! container_exists; then
    echo "${NAME}: already stopped (no container)"
    return 0
  fi
  if ! container_running; then
    echo "${NAME}: already stopped"
    return 0
  fi
  docker stop "${CONTAINER_NAME}" >/dev/null
  echo "${NAME}: stopped (container ${CONTAINER_NAME})"
}

cmd_restart() {
  cmd_stop || true
  cmd_start
}

usage() {
  echo "Usage: $0 {start|stop|restart|status}"
  exit 1
}

case "${1:-}" in
  start)   cmd_start ;;
  stop)    cmd_stop ;;
  restart) cmd_restart ;;
  status)  cmd_status ;;
  *)       usage ;;
esac
