#!/usr/bin/env bash
# ============================================================
# lib/registry.sh — 버전 지원 여부 조회 함수
# config/compatibility.conf 의 데이터를 기반으로 동작
# ============================================================

# "12.4" -> "12_4" (배열 키 형식으로 변환)
version_to_key() {
  echo "$1" | tr '.' '_'
}

# ---- Driver ------------------------------------------------

is_supported_driver_for_os() {
  local os="$1"
  local version="$2"
  local var="${os}_DRIVER[@]"
  # indirect expansion: SUPPORTED_DRIVER_ubuntu2404[@]
  local arr_name="SUPPORTED_DRIVER_${os}[@]"
  local arr=("${!arr_name}")
  local item
  for item in "${arr[@]}"; do
    [[ "$item" == "$version" ]] && return 0
  done
  return 1
}

get_supported_drivers_for_os() {
  local os="$1"
  local arr_name="SUPPORTED_DRIVER_${os}[@]"
  echo "${!arr_name}"
}

get_default_driver_for_os() {
  local os="$1"
  local var="DEFAULT_DRIVER_${os}"
  echo "${!var}"
}

# ---- CUDA --------------------------------------------------

is_supported_cuda_for_os() {
  local os="$1"
  local version="$2"
  local arr_name="SUPPORTED_CUDA_${os}[@]"
  local arr=("${!arr_name}")
  local item
  for item in "${arr[@]}"; do
    [[ "$item" == "$version" ]] && return 0
  done
  return 1
}

get_supported_cuda_for_os() {
  local os="$1"
  local arr_name="SUPPORTED_CUDA_${os}[@]"
  echo "${!arr_name}"
}

get_default_cuda_for_os() {
  local os="$1"
  local var="DEFAULT_CUDA_${os}"
  echo "${!var}"
}

# ---- cuDNN -------------------------------------------------

is_supported_cudnn_for_cuda() {
  local cuda_version="$1"
  local cudnn_version="$2"
  local key
  key="$(version_to_key "$cuda_version")"
  local arr_name="SUPPORTED_CUDNN_FOR_CUDA_${key}[@]"
  local arr=("${!arr_name}")
  local item
  for item in "${arr[@]}"; do
    [[ "$item" == "$cudnn_version" ]] && return 0
  done
  return 1
}

get_supported_cudnn_for_cuda() {
  local cuda_version="$1"
  local key
  key="$(version_to_key "$cuda_version")"
  local arr_name="SUPPORTED_CUDNN_FOR_CUDA_${key}[@]"
  echo "${!arr_name}"
}

get_default_cudnn_for_cuda() {
  local cuda_version="$1"
  local key
  key="$(version_to_key "$cuda_version")"
  local var="DEFAULT_CUDNN_FOR_CUDA_${key}"
  echo "${!var}"
}

# ---- Driver-CUDA minimum check ----------------------------

get_min_driver_for_cuda() {
  local cuda_version="$1"
  local key
  key="$(version_to_key "$cuda_version")"
  local var="MIN_DRIVER_FOR_CUDA_${key}"
  echo "${!var}"
}

# ---- list supported (출력용) ------------------------------

print_supported_versions() {
  local os="${UBUNTU_SERIES:-}"

  if [[ -z "$os" ]]; then
    log_warn "OS 감지 전에는 전체 목록을 출력합니다."
    for series in ubuntu2004 ubuntu2204 ubuntu2404; do
      _print_supported_for_series "$series"
    done
  else
    _print_supported_for_series "$os"
  fi
}

_print_supported_for_series() {
  local series="$1"
  local arr_name

  echo ""
  echo -e "\033[1;36m[ $series ]\033[0m"

  arr_name="SUPPORTED_DRIVER_${series}[@]"
  echo "  NVIDIA Driver : ${!arr_name}"

  arr_name="SUPPORTED_CUDA_${series}[@]"
  local cuda_list=("${!arr_name}")
  echo "  CUDA          : ${cuda_list[*]}"

  for cuda_ver in "${cuda_list[@]}"; do
    local key
    key="$(version_to_key "$cuda_ver")"
    arr_name="SUPPORTED_CUDNN_FOR_CUDA_${key}[@]"
    echo "    cuDNN (CUDA ${cuda_ver}): ${!arr_name}"
  done
}
