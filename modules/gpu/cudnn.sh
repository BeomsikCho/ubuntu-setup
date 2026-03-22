#!/usr/bin/env bash
# ============================================================
# modules/gpu/cudnn.sh — cuDNN 설치
# 방식: NVIDIA developer 사이트에서 .deb 직접 다운로드
#
# 다운로드 URL 구조 (NVIDIA 공식):
#   https://developer.download.nvidia.com/compute/cudnn/
#     redist/cudnn/linux-x86_64/
#     cudnn-linux-x86_64-<full_version>_cuda<cuda_major>-archive.tar.xz
#
# 또는 local installer .deb:
#   https://developer.download.nvidia.com/compute/cudnn/
#     <cudnn_ver>/local_installers/
#     cudnn-local-repo-ubuntu<series>-<cudnn_full>_<arch>.deb
#
# NOTE: NVIDIA 는 cuDNN 다운로드에 로그인을 요구하지 않는 URL과
#       요구하는 URL이 섞여 있음. 여기서는 로그인 불필요한
#       CUDA keyring apt 경로를 우선 시도하고,
#       실패 시 local .deb 방식으로 fallback 한다.
# ============================================================

# ---- cuDNN .deb URL 매핑 -----------------------------------
# 형식: CUDNN_DEB_URL_<cudnn_ver>_cuda<cuda_major>_<ubuntu_series>
# 실제 URL은 NVIDIA 릴리스에 따라 달라질 수 있으므로 config 에서 관리

# Ubuntu series -> apt codename
declare -A UBUNTU_CODENAME=(
  ["ubuntu2004"]="ubuntu2004"
  ["ubuntu2204"]="ubuntu2204"
  ["ubuntu2404"]="ubuntu2404"
)

# cuDNN local repo .deb 다운로드 base URL
CUDNN_LOCAL_REPO_BASE="https://developer.download.nvidia.com/compute/cudnn"

# ---- 메인 설치 함수 ----------------------------------------

install_cudnn() {
  log_step "cuDNN 설치"

  validate_gpu_presence

  local cudnn_version="${1:-${REQUESTED_CUDNN_VERSION}}"
  local cuda_version="${2:-${REQUESTED_CUDA_VERSION}}"

  # 필수 인자 확인
  if [[ -z "$cudnn_version" ]]; then
    log_error "--cudnn-version 이 필요합니다. 예: --cudnn-version 9"
    log_error "지원 버전 확인: ./main.sh --list-supported"
    exit 1
  fi

  if [[ -z "$cuda_version" ]]; then
    # nvcc로 자동 감지 시도
    cuda_version="$(_cudnn_detect_cuda_version)"
    if [[ -z "$cuda_version" ]]; then
      log_error "--cuda-version 이 필요합니다. 예: --cuda-version 12.4"
      exit 1
    fi
    log_info "설치된 CUDA 버전 자동 감지: ${cuda_version}"
  fi

  # 호환성 검증
  if ! is_supported_cudnn_for_cuda "$cuda_version" "$cudnn_version"; then
    local supported
    supported="$(get_supported_cudnn_for_cuda "$cuda_version")"
    log_error "cuDNN ${cudnn_version} 은 CUDA ${cuda_version} 와 호환되지 않습니다."
    log_error "CUDA ${cuda_version} 지원 cuDNN: ${supported}"
    exit 1
  fi

  # 이미 설치됐는지 확인
  if _is_cudnn_installed "$cudnn_version" "$cuda_version"; then
    log_warn "cuDNN ${cudnn_version} (CUDA ${cuda_version}) 이미 설치되어 있습니다."
    record_installed "cudnn" "v${cudnn_version}-cuda${cuda_version}"
    return 0
  fi

  log_info "cuDNN ${cudnn_version} 설치 예정 (CUDA: ${cuda_version}, OS: ${UBUNTU_VERSION_ID})"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "cuDNN ${cudnn_version} local .deb 다운로드"
    log_dry "dpkg -i cudnn-local-repo-*.deb"
    log_dry "apt-get install -y libcudnn${cudnn_version} libcudnn${cudnn_version}-dev"
    return 0
  fi

  require_sudo

  # apt 방식 우선 시도 (CUDA keyring 이 있으면 사용 가능)
  if _try_install_cudnn_via_apt "$cudnn_version" "$cuda_version"; then
    log_info "cuDNN apt 방식으로 설치 완료"
  else
    log_warn "apt 방식 실패. local .deb 방식으로 재시도합니다."
    _install_cudnn_via_local_deb "$cudnn_version" "$cuda_version"
  fi

  record_installed "cudnn" "v${cudnn_version}-cuda${cuda_version}"
  log_info "cuDNN ${cudnn_version} (CUDA ${cuda_version}) 설치 완료"
}

# ---- apt 방식 (CUDA keyring repo 활용) ---------------------

_try_install_cudnn_via_apt() {
  local cudnn_version="$1"
  local cuda_version="$2"
  local cuda_major
  cuda_major="$(echo "$cuda_version" | cut -d'.' -f1)"

  # cuda-keyring 이 없으면 apt 방식 불가
  if ! dpkg -l cuda-keyring 2>/dev/null | grep -q "^ii"; then
    log_warn "CUDA keyring 미등록 → apt 방식 불가"
    return 1
  fi

  sudo apt-get update -qq

  # 패키지명: libcudnn9-cuda-12 형태
  local pkg="libcudnn${cudnn_version}-cuda-${cuda_major}"
  local pkg_dev="${pkg}-dev"

  if sudo apt-get install -y "$pkg" "$pkg_dev" 2>/dev/null; then
    return 0
  fi

  log_warn "apt 패키지 ${pkg} 를 찾을 수 없습니다."
  return 1
}

# ---- local .deb 방식 (직접 다운로드) -----------------------

_install_cudnn_via_local_deb() {
  local cudnn_version="$1"
  local cuda_version="$2"
  local cuda_major
  cuda_major="$(echo "$cuda_version" | cut -d'.' -f1)"

  # cuDNN full version 결정 (major 버전으로 최신 patch 사용)
  local cudnn_full_version
  cudnn_full_version="$(_resolve_cudnn_full_version "$cudnn_version" "$cuda_major")"

  local codename="${UBUNTU_CODENAME[$UBUNTU_SERIES]:-}"
  if [[ -z "$codename" ]]; then
    log_error "알 수 없는 Ubuntu series: ${UBUNTU_SERIES}"
    exit 1
  fi

  # .deb 파일명: cudnn-local-repo-ubuntu2204-9.x.x_1.0-1_amd64.deb
  local deb_filename="cudnn-local-repo-${codename}-${cudnn_full_version}_1.0-1_amd64.deb"
  local deb_url="${CUDNN_LOCAL_REPO_BASE}/${cudnn_full_version}/local_installers/${deb_filename}"
  local deb_path="/tmp/${deb_filename}"

  log_info "cuDNN .deb 다운로드 중..."
  log_info "URL: ${deb_url}"

  if ! download_file "$deb_url" "$deb_path"; then
    log_error "cuDNN .deb 다운로드 실패."
    log_error "수동 다운로드: https://developer.nvidia.com/cudnn-downloads"
    log_error "다운로드 후: sudo dpkg -i ${deb_filename}"
    exit 1
  fi

  log_info "cuDNN local repo 등록 중..."
  sudo dpkg -i "$deb_path"

  # local repo keyring 복사
  local keyring_path="/var/cudnn-local-repo-${codename}-${cudnn_full_version}/cudnn-local-*.gpg"
  # shellcheck disable=SC2086
  sudo cp ${keyring_path} /usr/share/keyrings/ 2>/dev/null || true

  sudo apt-get update -qq

  # runtime + dev 설치
  sudo apt-get install -y "libcudnn${cudnn_version}" "libcudnn${cudnn_version}-dev"

  rm -f "$deb_path"
}

_resolve_cudnn_full_version() {
  local cudnn_major="$1"
  local cuda_major="$2"

  # 알려진 full version 매핑
  # 새 버전이 나오면 여기만 업데이트하면 됨
  case "${cudnn_major}-${cuda_major}" in
    "9-12") echo "9.10.1.4" ;;
    "8-11") echo "8.9.7.29" ;;
    "8-12") echo "8.9.7.29" ;;
    *)
      log_warn "cuDNN ${cudnn_major} (CUDA ${cuda_major}) 의 full version 매핑이 없습니다."
      log_warn "config/compatibility.conf 의 CUDNN_FULL_VERSION 항목을 추가하거나"
      log_warn "https://developer.nvidia.com/cudnn-downloads 에서 직접 다운로드하세요."
      # fallback: major.0.0.0 시도
      echo "${cudnn_major}.0.0.0"
      ;;
  esac
}

# ---- 공통 helper -------------------------------------------

_is_cudnn_installed() {
  local cudnn_version="$1"
  local cuda_version="$2"
  local cuda_major
  cuda_major="$(echo "$cuda_version" | cut -d'.' -f1)"

  # apt 방식으로 설치된 경우
  if dpkg -l "libcudnn${cudnn_version}-cuda-${cuda_major}" 2>/dev/null | grep -q "^ii"; then
    return 0
  fi
  # local deb 방식으로 설치된 경우
  if dpkg -l "libcudnn${cudnn_version}" 2>/dev/null | grep -q "^ii"; then
    return 0
  fi
  return 1
}

_cudnn_detect_cuda_version() {
  if command_exists nvcc; then
    nvcc --version 2>/dev/null \
      | grep -oP 'release \K[0-9]+\.[0-9]+'
  fi
}

# ---- 상태 확인 ---------------------------------------------

status_cudnn() {
  echo -e "\033[1;36mcuDNN:\033[0m"
  local installed
  installed="$(dpkg -l 'libcudnn*' 2>/dev/null | grep '^ii' | awk '{print $2, $3}')"
  if [[ -z "$installed" ]]; then
    echo "  미설치"
  else
    echo "$installed" | while read -r pkg ver; do
      echo "  ${pkg}: ${ver}"
    done
  fi
}
