#!/usr/bin/env bash
# ============================================================
# modules/gpu/nvidia-driver.sh — NVIDIA Driver 설치
# ============================================================

install_nvidia_driver() {
  log_step "NVIDIA Driver 설치"

  validate_gpu_presence

  # 버전 결정: 인자 > 전역변수 > 기본값
  local version="${1:-${REQUESTED_DRIVER_VERSION}}"

  if [[ -z "$version" ]]; then
    version="$(get_default_driver_for_os "$UBUNTU_SERIES")"
    log_info "--driver-version 미지정 → 기본값 사용: ${version}"
    log_info "다른 버전 지정: ./main.sh --module nvidia --driver-version <ver>"
    log_info "지원 버전 확인: ./main.sh --list-supported"
  fi

  # 이미 설치된 버전 확인
  if _is_driver_installed "$version"; then
    log_warn "NVIDIA Driver ${version} 이미 설치되어 있습니다."
    record_installed "nvidia-driver" "$version"
    return 0
  fi

  log_info "NVIDIA Driver ${version} 설치 예정 (Ubuntu: ${UBUNTU_VERSION_ID})"

  if ! confirm "NVIDIA Driver ${version} 를 설치하시겠습니까?"; then
    log_info "Driver 설치를 건너뜁니다."
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y nvidia-driver-${version}"
    log_dry "재부팅 필요"
    return 0
  fi

  require_sudo

  # 기존 드라이버 제거 여부 (현재 드라이버가 있을 경우)
  if _has_any_driver_installed; then
    log_warn "기존 NVIDIA 드라이버가 감지되었습니다."
    if confirm "기존 드라이버를 제거하고 재설치하시겠습니까?"; then
      _purge_existing_drivers
    fi
  fi

  sudo apt-get update -qq
  sudo apt-get install -y "nvidia-driver-${version}"

  record_installed "nvidia-driver" "$version"
  log_info "NVIDIA Driver ${version} 설치 완료. 재부팅이 필요합니다."
  log_warn "재부팅 전에 CUDA / cuDNN 설치를 완료한 후 재부팅하는 것을 권장합니다."
}

# ---- 내부 helper -------------------------------------------


_is_driver_installed() {
  local version="$1"
  dpkg -l "nvidia-driver-${version}" 2>/dev/null | grep -q "^ii"
}

_has_any_driver_installed() {
  dpkg -l 'nvidia-driver-*' 2>/dev/null | grep -q "^ii"
}

_purge_existing_drivers() {
  log_info "기존 NVIDIA 드라이버 제거 중..."
  sudo apt-get purge -y 'nvidia-driver-*' 'nvidia-*' 2>/dev/null || true
  sudo apt-get autoremove -y
}

# ---- 상태 확인 ---------------------------------------------

status_nvidia_driver() {
  echo -e "\033[1;36mNVIDIA Driver:\033[0m"
  if command_exists nvidia-smi; then
    local driver_ver
    driver_ver="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1)"
    echo "  버전: ${driver_ver:-알 수 없음}"
    nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null \
      | awk '{print "  GPU:  " $0}'
  else
    echo "  nvidia-smi 없음 (드라이버 미설치 또는 재부팅 필요)"
  fi
}
