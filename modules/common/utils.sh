#!/usr/bin/env bash
# ============================================================
# modules/common/utils.sh — 시스템 유틸리티 설치
#
# 포함 항목:
#   build-essential  — gcc, g++, make, libc-dev 등 C/C++ 빌드 기본
#   htop             — 인터랙티브 프로세스 모니터
#   neovim           — 최신 Neovim (Ubuntu repo 버전이 낡은 경우가 많아
#                      unstable PPA 또는 GitHub release .deb 사용)
#   tmux             — 터미널 멀티플렉서
# ============================================================

install_utils() {
  log_step "시스템 유틸리티 설치 (build-essential, htop, tmux, neovim)"

  install_build_essential
  install_htop
  install_tmux
  install_neovim
}

# ---- build-essential ---------------------------------------

install_build_essential() {
  if dpkg -l build-essential 2>/dev/null | grep -q "^ii"; then
    log_warn "build-essential 이미 설치되어 있습니다."
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y build-essential pkg-config"
    return 0
  fi

  apt_install build-essential pkg-config
  record_installed "build-essential" "installed"
  log_info "build-essential 설치 완료"
}

# ---- htop --------------------------------------------------

install_htop() {
  if command_exists htop; then
    log_warn "htop 이미 설치되어 있습니다: $(htop --version | head -1)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y htop"
    return 0
  fi

  apt_install htop
  record_installed "htop" "$(htop --version | head -1 | awk '{print $2}')"
  log_info "htop 설치 완료"
}

# ---- tmux --------------------------------------------------

install_tmux() {
  if command_exists tmux; then
    log_warn "tmux 이미 설치되어 있습니다: $(tmux -V)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y tmux"
    return 0
  fi

  apt_install tmux
  record_installed "tmux" "$(tmux -V | awk '{print $2}')"
  log_info "tmux 설치 완료: $(tmux -V)"
}

# ---- neovim ------------------------------------------------
#
# Ubuntu repo 의 neovim 은 버전이 많이 낮음 (0.6~0.7 수준)
# GitHub Releases 에서 최신 stable .deb 직접 설치
# (appimage 방식보다 .deb 방식이 시스템 통합에 더 깔끔)

install_neovim() {
  if command_exists nvim; then
    log_warn "Neovim 이미 설치되어 있습니다: $(nvim --version | head -1)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "GitHub API 에서 Neovim 최신 버전 확인"
    log_dry "download nvim-linux-x86_64.deb"
    log_dry "apt-get install -y ./nvim-linux-x86_64.deb"
    return 0
  fi

  require_sudo
  apt_install curl

  local version
  version="$(_neovim_latest_version)"

  if [[ -z "$version" ]]; then
    log_warn "Neovim 최신 버전 조회 실패. Ubuntu repo 버전으로 fallback 합니다."
    apt_install neovim
    record_installed "neovim" "repo"
    return 0
  fi

  log_info "Neovim 최신 버전: ${version}"

  local deb_url="https://github.com/neovim/neovim/releases/download/v${version}/nvim-linux-x86_64.deb"
  local deb_path="/tmp/nvim-linux-x86_64.deb"

  log_info "Neovim .deb 다운로드 중..."
  if ! download_file "$deb_url" "$deb_path"; then
    log_warn ".deb 다운로드 실패. Ubuntu repo 버전으로 fallback 합니다."
    apt_install neovim
    record_installed "neovim" "repo"
    return 0
  fi

  sudo apt-get install -y "$deb_path"
  rm -f "$deb_path"

  record_installed "neovim" "$version"
  log_info "Neovim ${version} 설치 완료"
}

_neovim_latest_version() {
  curl -fsSL \
    "https://api.github.com/repos/neovim/neovim/releases/latest" \
    2>/dev/null \
    | grep '"tag_name"' \
    | head -1 \
    | grep -oP '[\d.]+'
}

# ---- 상태 확인 ---------------------------------------------

status_utils() {
  echo -e "\033[1;36mUtils:\033[0m"

  local tools=("gcc" "make" "htop" "tmux" "nvim")
  for t in "${tools[@]}"; do
    if command_exists "$t"; then
      echo "  $t: $(command -v "$t")"
    else
      echo "  $t: 미설치"
    fi
  done
}