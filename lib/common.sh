#!/usr/bin/env bash
# ============================================================
# lib/common.sh — 공용 유틸리티 함수
# ============================================================

# ------------------------------------------------------------
# Logging
# ------------------------------------------------------------
log_info() {
  echo -e "\033[1;32m[INFO]\033[0m $*"
}

log_warn() {
  echo -e "\033[1;33m[WARN]\033[0m $*"
}

log_error() {
  echo -e "\033[1;31m[ERROR]\033[0m $*" >&2
}

log_step() {
  echo -e "\n\033[1;36m━━━ $* ━━━\033[0m"
}

log_dry() {
  echo -e "\033[1;35m[DRY-RUN]\033[0m $*"
}

# ------------------------------------------------------------
# Core helpers
# ------------------------------------------------------------
command_exists() {
  command -v "$1" >/dev/null 2>&1
}

require_sudo() {
  if ! sudo -v >/dev/null 2>&1; then
    log_error "sudo 권한이 필요합니다."
    exit 1
  fi
}

# apt install 래퍼 (dry-run 지원)
apt_install() {
  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y $*"
    return 0
  fi
  require_sudo
  sudo apt-get update -qq
  sudo apt-get install -y "$@"
}

# 파일에 라인 한 번만 추가 (중복 방지)
ensure_line_in_file() {
  local line="$1"
  local file="$2"
  mkdir -p "$(dirname "$file")"
  touch "$file"
  if ! grep -Fqx "$line" "$file"; then
    echo "$line" >> "$file"
  fi
}

# curl / wget 다운로드
download_file() {
  local url="$1"
  local output="$2"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "download: $url -> $output"
    return 0
  fi

  if command_exists curl; then
    curl -fsSL "$url" -o "$output"
  elif command_exists wget; then
    wget -qO "$output" "$url"
  else
    log_error "curl 또는 wget 이 필요합니다."
    exit 1
  fi
}

# yes/no 확인 프롬프트 (--yes 옵션 지원)
confirm() {
  local msg="${1:-계속 진행하시겠습니까?}"
  if [[ "${ASSUME_YES:-false}" == "true" ]]; then
    return 0
  fi
  read -rp "$(echo -e "\033[1;33m[ASK]\033[0m $msg (y/n): ")" ans
  [[ "$ans" == "y" || "$ans" == "Y" ]]
}

# 설치 상태 기록
record_installed() {
  local module="$1"
  local version="${2:-unknown}"
  local state_file="${BASE_DIR}/state/install-state.log"

  mkdir -p "$(dirname "$state_file")"
  local timestamp
  timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
  echo "$timestamp | $module | $version" >> "$state_file"
}
