#!/usr/bin/env bash
# ============================================================
# modules/gpu/cuda.sh — CUDA Toolkit 설치
# NVIDIA 공식 keyring + apt repo 방식 사용
# ============================================================

install_cuda() {
  log_step "CUDA Toolkit 설치"

  validate_gpu_presence

  # 버전 결정: 인자 > 전역변수 > 기본값
  local version="${1:-${REQUESTED_CUDA_VERSION}}"

  if [[ -z "$version" ]]; then
    version="$(get_default_cuda_for_os "$UBUNTU_SERIES")"
    log_info "--cuda-version 미지정 → 기본값 사용: ${version}"
    log_info "다른 버전 지정: ./main.sh --module cuda --cuda-version <ver>"
    log_info "지원 버전 확인: ./main.sh --list-supported"
  fi

  # Driver 버전 호환성 검증
  _check_installed_driver_vs_cuda "$version"

  # 이미 설치됐는지 확인
  if _is_cuda_installed "$version"; then
    log_warn "CUDA ${version} 이미 설치되어 있습니다."
    record_installed "cuda" "$version"
    return 0
  fi

  log_info "CUDA ${version} 설치 예정 (Ubuntu: ${UBUNTU_VERSION_ID})"

  if ! confirm "CUDA ${version} 를 설치하시겠습니까?"; then
    log_info "CUDA 설치를 건너뜁니다."
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "CUDA keyring .deb 다운로드 (${UBUNTU_SERIES})"
    log_dry "dpkg -i cuda-keyring_*.deb"
    log_dry "apt-get install -y cuda-toolkit-$(_cuda_pkg_suffix "$version")"
    return 0
  fi

  require_sudo

  _install_cuda_keyring
  _install_cuda_toolkit "$version"

  record_installed "cuda" "$version"
  log_info "CUDA ${version} 설치 완료"
  log_info "환경 변수는 재로그인 또는 'source ~/.bashrc' 후 적용됩니다."
}

# ---- 내부 helper -------------------------------------------


# "12.4" -> "12-4" (패키지명 형식)
_cuda_pkg_suffix() {
  echo "$1" | tr '.' '-'
}

_install_cuda_keyring() {
  local keyring_url_var="CUDA_KEYRING_URL_${UBUNTU_SERIES}"
  local keyring_url="${!keyring_url_var}"

  if [[ -z "$keyring_url" ]]; then
    log_error "CUDA keyring URL 을 찾을 수 없습니다: ${UBUNTU_SERIES}"
    exit 1
  fi

  if dpkg -l cuda-keyring 2>/dev/null | grep -q "^ii"; then
    log_info "CUDA keyring 이미 설치되어 있습니다."
    return 0
  fi

  log_info "CUDA keyring 설치 중..."
  local keyring_deb="/tmp/cuda-keyring.deb"
  download_file "$keyring_url" "$keyring_deb"
  sudo dpkg -i "$keyring_deb"
  rm -f "$keyring_deb"
  sudo apt-get update -qq
}

_install_cuda_toolkit() {
  local version="$1"
  local suffix
  suffix="$(_cuda_pkg_suffix "$version")"

  # cuda-toolkit-12-4 형태로 설치 (전체 toolkit)
  # nvcc, libraries, headers 포함
  sudo apt-get install -y "cuda-toolkit-${suffix}"

  # 환경 변수 설정 (~/.bashrc)
  _setup_cuda_env "$version"
}

_setup_cuda_env() {
  local version="$1"
  local cuda_path="/usr/local/cuda-${version}"

  # cuda 심링크가 있으면 그걸 우선 사용
  if [[ -d /usr/local/cuda ]]; then
    cuda_path="/usr/local/cuda"
  fi

  local bashrc="$HOME/.bashrc"
  local zshrc="$HOME/.zshrc"

  local export_lines=(
    "export PATH=\"${cuda_path}/bin:\$PATH\""
    "export LD_LIBRARY_PATH=\"${cuda_path}/lib64:\${LD_LIBRARY_PATH:-}\""
  )

  for f in "$bashrc" "$zshrc"; do
    [[ ! -f "$f" ]] && continue
    for line in "${export_lines[@]}"; do
      ensure_line_in_file "$line" "$f"
    done
    log_info "CUDA 환경 변수 추가: $f"
  done
}

_is_cuda_installed() {
  local version="$1"
  local suffix
  suffix="$(_cuda_pkg_suffix "$version")"
  dpkg -l "cuda-toolkit-${suffix}" 2>/dev/null | grep -q "^ii"
}

_check_installed_driver_vs_cuda() {
  local cuda_version="$1"
  local min_driver
  min_driver="$(get_min_driver_for_cuda "$cuda_version")"
  [[ -z "$min_driver" ]] && return 0

  if ! command_exists nvidia-smi; then
    log_warn "NVIDIA Driver가 설치되어 있지 않거나 재부팅이 필요합니다."
    log_warn "CUDA ${cuda_version} 는 Driver ${min_driver} 이상이 필요합니다."
    return 0
  fi

  local installed_driver
  installed_driver="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null \
    | head -1 | cut -d'.' -f1)"

  if [[ -n "$installed_driver" && "$installed_driver" -lt "$min_driver" ]]; then
    log_error "설치된 Driver (${installed_driver}) 가 CUDA ${cuda_version} 최소 요구 버전 (${min_driver}) 보다 낮습니다."
    exit 1
  fi
}

# ---- 상태 확인 ---------------------------------------------

status_cuda() {
  echo -e "\033[1;36mCUDA Toolkit:\033[0m"
  if command_exists nvcc; then
    echo "  버전: $(nvcc --version | grep 'release' | awk '{print $6}' | tr -d ',')"
    echo "  경로: $(which nvcc)"
  else
    echo "  nvcc 없음 (미설치 또는 PATH 미설정)"
  fi
}
