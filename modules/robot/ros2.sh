#!/usr/bin/env bash
# ============================================================
# modules/ros2/ros2.sh — ROS2 설치
# Ubuntu 버전별 distro 자동 매핑:
#   20.04 → galactic (EOL, 경고)
#   22.04 → humble  (LTS)
#   24.04 → jazzy   (LTS)
#
# 설치 타입:
#   desktop  — rqt, rviz2, demos 포함 (기본값)
#   base     — 통신 라이브러리만 (headless/서버용)
# ============================================================

install_ros2() {
  log_step "ROS2 설치"

  # distro / install type 결정
  local distro
  distro="$(_ros2_get_distro)"

  local install_type="${REQUESTED_ROS2_INSTALL_TYPE:-${ROS2_DEFAULT_INSTALL_TYPE:-desktop}}"

  # EOL 경고
  local eol_var="ROS2_EOL_${UBUNTU_SERIES}"
  if [[ "${!eol_var:-false}" == "true" ]]; then
    log_warn "Ubuntu ${UBUNTU_VERSION_ID} 의 ROS2 distro (${distro}) 는 EOL 입니다."
    log_warn "보안 패치 및 공식 지원이 종료되었습니다."
    if ! confirm "EOL distro 임에도 계속 설치하시겠습니까?"; then
      log_info "ROS2 설치를 취소합니다."
      return 0
    fi
  fi

  # 이미 설치됐는지 확인
  if _is_ros2_installed "$distro"; then
    log_warn "ROS2 ${distro} 이미 설치되어 있습니다."
    record_installed "ros2" "$distro"
    return 0
  fi

  log_info "ROS2 ${distro} (${install_type}) 설치 예정 — Ubuntu ${UBUNTU_VERSION_ID}"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "locale 설정 확인"
    log_dry "ROS2 apt keyring 등록"
    log_dry "apt-get install -y ros-${distro}-${install_type}"
    log_dry "apt-get install -y python3-colcon-common-extensions python3-rosdep"
    log_dry "rosdep init && rosdep update"
    log_dry "source /opt/ros/${distro}/setup.bash 추가 → ~/.bashrc, ~/.zshrc"
    return 0
  fi

  require_sudo

  _ros2_ensure_locale
  _ros2_register_repo "$distro"
  _ros2_install_packages "$distro" "$install_type"
  _ros2_setup_rosdep
  _ros2_setup_env "$distro"

  record_installed "ros2" "$distro"
  log_info "ROS2 ${distro} 설치 완료"
  log_info "'source ~/.bashrc' 또는 재로그인 후 ros2 명령을 사용할 수 있습니다."
}

# ---- distro 결정 -------------------------------------------

_ros2_get_distro() {
  local var="ROS2_DISTRO_${UBUNTU_SERIES}"
  local distro="${!var:-}"
  if [[ -z "$distro" ]]; then
    log_error "Ubuntu ${UBUNTU_VERSION_ID} 에 대한 ROS2 distro 매핑이 없습니다."
    exit 1
  fi
  echo "$distro"
}

# ---- locale ------------------------------------------------

_ros2_ensure_locale() {
  log_info "locale UTF-8 확인 중..."

  if locale | grep -q 'LANG=.*UTF-8'; then
    log_info "locale 정상 (UTF-8)"
    return 0
  fi

  log_warn "UTF-8 locale 이 설정되지 않았습니다. 설정합니다..."
  sudo apt-get install -y locales
  sudo locale-gen en_US en_US.UTF-8
  sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
  export LANG=en_US.UTF-8
}

# ---- apt repo 등록 -----------------------------------------

_ros2_register_repo() {
  local distro="$1"

  # 이미 등록됐으면 skip
  if [[ -f /etc/apt/sources.list.d/ros2.list ]]; then
    log_info "ROS2 apt repo 이미 등록되어 있습니다."
    return 0
  fi

  log_info "ROS2 apt keyring 등록 중..."

  sudo apt-get install -y curl gnupg lsb-release

  sudo mkdir -p /etc/apt/keyrings
  curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
    | sudo tee /etc/apt/keyrings/ros-archive-keyring.gpg >/dev/null

  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/ros-archive-keyring.gpg] \
https://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" \
    | sudo tee /etc/apt/sources.list.d/ros2.list >/dev/null

  sudo apt-get update -qq
  log_info "ROS2 apt repo 등록 완료"
}

# ---- 패키지 설치 -------------------------------------------

_ros2_install_packages() {
  local distro="$1"
  local install_type="$2"   # desktop | base

  log_info "ros-${distro}-${install_type} 설치 중..."
  sudo apt-get install -y "ros-${distro}-${install_type}"

  # 개발 도구
  sudo apt-get install -y \
    python3-colcon-common-extensions \
    python3-argcomplete \
    ros-dev-tools
}

# ---- rosdep 초기화 -----------------------------------------

_ros2_setup_rosdep() {
  if [[ -f /etc/ros/rosdep/sources.list.d/20-default.list ]]; then
    log_warn "rosdep 이미 초기화되어 있습니다."
  else
    log_info "rosdep 초기화 중..."
    sudo apt-get install -y python3-rosdep
    sudo rosdep init
  fi

  log_info "rosdep update 중..."
  rosdep update
}

# ---- 환경 변수 설정 ----------------------------------------

_ros2_setup_env() {
  local distro="$1"
  local setup_line="source /opt/ros/${distro}/setup.bash"
  local colcon_line="source /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash"

  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ ! -f "$rc" ]] && continue
    ensure_line_in_file "$setup_line" "$rc"
    ensure_line_in_file "$colcon_line" "$rc" 2>/dev/null || true
    log_info "ROS2 환경 변수 추가: $rc"
  done
}

# ---- 설치 확인 ---------------------------------------------

_is_ros2_installed() {
  local distro="$1"
  [[ -f "/opt/ros/${distro}/setup.bash" ]]
}

# ---- 상태 확인 ---------------------------------------------

status_ros2() {
  echo -e "\033[1;36mROS2:\033[0m"

  local found="false"
  for dir in /opt/ros/*/; do
    local d
    d="$(basename "$dir")"
    echo "  distro: ${d}"
    found="true"
  done

  if [[ "$found" == "false" ]]; then
    echo "  미설치"
  fi
}