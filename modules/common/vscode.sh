#!/usr/bin/env bash
# ============================================================
# modules/common/vscode.sh — Visual Studio Code 설치
# ============================================================

install_vscode() {
  log_step "VS Code 설치"

  if command_exists code; then
    log_warn "VS Code 이미 설치되어 있습니다: $(code --version | head -1)"
    record_installed "vscode" "$(code --version | head -1)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "Microsoft GPG key 등록"
    log_dry "vscode apt repo 등록"
    log_dry "apt-get install -y code"
    return 0
  fi

  require_sudo
  apt_install wget gpg apt-transport-https

  sudo mkdir -p /etc/apt/keyrings

  download_file \
    "https://packages.microsoft.com/keys/microsoft.asc" \
    "/tmp/microsoft.asc"

  gpg --dearmor < /tmp/microsoft.asc \
    | sudo tee /etc/apt/keyrings/packages.microsoft.gpg >/dev/null

  echo "deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] \
https://packages.microsoft.com/repos/code stable main" \
    | sudo tee /etc/apt/sources.list.d/vscode.list >/dev/null

  sudo apt-get update -qq
  sudo apt-get install -y code

  record_installed "vscode" "$(code --version | head -1)"
  log_info "VS Code 설치 완료"
}

status_vscode() {
  echo -e "\033[1;36mVS Code:\033[0m"
  if command_exists code; then
    local ver commit
    ver="$(code --version | head -1)"
    commit="$(code --version | sed -n '2p')"
    echo "  버전: ${ver} (${commit})"
    echo "  경로: $(which code)"
  else
    echo "  미설치"
  fi
}