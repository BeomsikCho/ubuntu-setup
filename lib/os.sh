#!/usr/bin/env bash
# ============================================================
# lib/os.sh — OS 버전 감지
# ============================================================

detect_os() {
  if [[ ! -f /etc/os-release ]]; then
    log_error "/etc/os-release 를 찾을 수 없습니다."
    exit 1
  fi

  # shellcheck disable=SC1091
  source /etc/os-release

  if [[ "${ID:-}" != "ubuntu" ]]; then
    log_error "Ubuntu 만 지원합니다. 현재 OS: ${ID:-unknown}"
    exit 1
  fi

  case "${VERSION_ID:-}" in
    "20.04") UBUNTU_SERIES="ubuntu2004" ;;
    "22.04") UBUNTU_SERIES="ubuntu2204" ;;
    "24.04") UBUNTU_SERIES="ubuntu2404" ;;
    *)
      log_error "지원하지 않는 Ubuntu 버전입니다: ${VERSION_ID:-unknown}"
      log_error "지원 버전: 20.04, 22.04, 24.04"
      exit 1
      ;;
  esac

  export UBUNTU_SERIES
  export UBUNTU_VERSION_ID="${VERSION_ID}"

  log_info "Detected Ubuntu ${UBUNTU_VERSION_ID} -> series: ${UBUNTU_SERIES}"
}

# GPU (NVIDIA) 존재 여부 확인
has_nvidia_gpu() {
  lspci 2>/dev/null | grep -qi nvidia
}
