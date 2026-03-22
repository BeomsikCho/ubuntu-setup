#!/usr/bin/env bash
# ============================================================
# modules/common/chrome.sh — Google Chrome 설치
# ============================================================

install_chrome() {
  log_step "Google Chrome 설치"

  if command_exists google-chrome || command_exists google-chrome-stable; then
    local ver
    ver="$(google-chrome --version 2>/dev/null || google-chrome-stable --version 2>/dev/null)"
    log_warn "Google Chrome 이미 설치되어 있습니다: $ver"
    record_installed "chrome" "$ver"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "download google-chrome-stable_current_amd64.deb"
    log_dry "apt-get install -y /tmp/google-chrome-stable_current_amd64.deb"
    return 0
  fi

  require_sudo

  local deb_path="/tmp/google-chrome-stable_current_amd64.deb"
  download_file \
    "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" \
    "$deb_path"

  # .deb 설치 시 의존성 자동 해결
  sudo apt-get update -qq
  sudo apt-get install -y "$deb_path"
  sudo apt-get install -f -y   # broken deps 정리

  rm -f "$deb_path"

  record_installed "chrome" "$(google-chrome --version 2>/dev/null || echo 'installed')"
  log_info "Google Chrome 설치 완료"
}

status_chrome() {
  echo -e "\033[1;36mGoogle Chrome:\033[0m"
  if command_exists google-chrome || command_exists google-chrome-stable; then
    local ver
    ver="$(google-chrome --version 2>/dev/null || google-chrome-stable --version 2>/dev/null)"
    echo "  버전: ${ver}"
    echo "  경로: $(which google-chrome 2>/dev/null || which google-chrome-stable)"
  else
    echo "  미설치"
  fi
}