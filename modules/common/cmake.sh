#!/usr/bin/env bash
# ============================================================
# modules/common/cmake.sh — CMake 설치
#
# Ubuntu repo 버전은 낡은 경우가 많아서
# Kitware 공식 apt repo를 등록해서 최신 안정 버전을 설치한다.
# (ROS2, 최신 C++ 프로젝트 모두 CMake 3.22+ 요구하는 경우 많음)
# ============================================================

install_cmake() {
  log_step "CMake 설치"

  if command_exists cmake; then
    local ver
    ver="$(cmake --version | head -1 | awk '{print $3}')"
    log_warn "CMake 이미 설치되어 있습니다: ${ver}"
    record_installed "cmake" "$ver"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "Kitware apt repo 등록"
    log_dry "apt-get install -y cmake cmake-curses-gui"
    return 0
  fi

  require_sudo

  # Kitware 공식 repo (항상 최신 CMake 제공)
  _register_kitware_repo
  sudo apt-get update -qq
  sudo apt-get install -y cmake cmake-curses-gui

  local ver
  ver="$(cmake --version | head -1 | awk '{print $3}')"
  record_installed "cmake" "$ver"
  log_info "CMake 설치 완료: ${ver}"
}

_register_kitware_repo() {
  if [[ -f /etc/apt/sources.list.d/kitware.list ]]; then
    log_info "Kitware repo 이미 등록되어 있습니다."
    return 0
  fi

  log_info "Kitware apt repo 등록 중..."

  apt_install ca-certificates gpg wget

  # keyring
  wget -O - https://apt.kitware.com/keys/kitware-archive-latest.asc 2>/dev/null \
    | gpg --dearmor \
    | sudo tee /usr/share/keyrings/kitware-archive-keyring.gpg >/dev/null

  local codename
  codename="$(lsb_release -cs)"

  echo "deb [signed-by=/usr/share/keyrings/kitware-archive-keyring.gpg] \
https://apt.kitware.com/ubuntu/ ${codename} main" \
    | sudo tee /etc/apt/sources.list.d/kitware.list >/dev/null

  log_info "Kitware repo 등록 완료 (codename: ${codename})"
}

status_cmake() {
  echo -e "\033[1;36mCMake:\033[0m"
  if command_exists cmake; then
    echo "  $(cmake --version | head -1)"
  else
    echo "  미설치"
  fi
}