#!/usr/bin/env bash
# ============================================================
# lib/validate.sh — 버전/호환성 검증
# ============================================================

# Driver 버전 검증
validate_driver_request() {
  [[ -z "$REQUESTED_DRIVER_VERSION" ]] && return 0

  if ! is_supported_driver_for_os "$UBUNTU_SERIES" "$REQUESTED_DRIVER_VERSION"; then
    local supported
    supported="$(get_supported_drivers_for_os "$UBUNTU_SERIES")"
    log_error "Driver ${REQUESTED_DRIVER_VERSION} 은 ${UBUNTU_SERIES} 에서 지원되지 않습니다."
    log_error "지원 버전: ${supported}"
    exit 1
  fi

  log_info "Driver version OK: ${REQUESTED_DRIVER_VERSION}"
}

# CUDA 버전 검증
validate_cuda_request() {
  [[ -z "$REQUESTED_CUDA_VERSION" ]] && return 0

  if ! is_supported_cuda_for_os "$UBUNTU_SERIES" "$REQUESTED_CUDA_VERSION"; then
    local supported
    supported="$(get_supported_cuda_for_os "$UBUNTU_SERIES")"
    log_error "CUDA ${REQUESTED_CUDA_VERSION} 은 ${UBUNTU_SERIES} 에서 지원되지 않습니다."
    log_error "지원 버전: ${supported}"
    exit 1
  fi

  log_info "CUDA version OK: ${REQUESTED_CUDA_VERSION}"
}

# cuDNN 버전 검증
validate_cudnn_request() {
  [[ -z "$REQUESTED_CUDNN_VERSION" ]] && return 0

  if [[ -z "$REQUESTED_CUDA_VERSION" ]]; then
    log_error "cuDNN 설치를 위해 --cuda-version 이 필요합니다."
    exit 1
  fi

  if ! is_supported_cudnn_for_cuda "$REQUESTED_CUDA_VERSION" "$REQUESTED_CUDNN_VERSION"; then
    local supported
    supported="$(get_supported_cudnn_for_cuda "$REQUESTED_CUDA_VERSION")"
    log_error "cuDNN ${REQUESTED_CUDNN_VERSION} 은 CUDA ${REQUESTED_CUDA_VERSION} 에서 지원되지 않습니다."
    log_error "지원 버전: ${supported}"
    exit 1
  fi

  log_info "cuDNN version OK: ${REQUESTED_CUDNN_VERSION} (CUDA ${REQUESTED_CUDA_VERSION})"
}

# Driver-CUDA 호환성 검증
validate_driver_cuda_compatibility() {
  [[ -z "$REQUESTED_DRIVER_VERSION" ]] && return 0
  [[ -z "$REQUESTED_CUDA_VERSION" ]] && return 0

  local min_driver
  min_driver="$(get_min_driver_for_cuda "$REQUESTED_CUDA_VERSION")"

  if [[ -z "$min_driver" ]]; then
    log_warn "CUDA ${REQUESTED_CUDA_VERSION} 에 대한 최소 Driver 버전 정보가 없습니다."
    return 0
  fi

  if [[ "$REQUESTED_DRIVER_VERSION" -lt "$min_driver" ]]; then
    log_error "CUDA ${REQUESTED_CUDA_VERSION} 는 Driver ${min_driver} 이상이 필요합니다."
    log_error "요청한 Driver: ${REQUESTED_DRIVER_VERSION}"
    exit 1
  fi

  log_info "Driver-CUDA compatibility OK: Driver ${REQUESTED_DRIVER_VERSION} >= ${min_driver}"
}

# GPU 존재 여부 검증 (nvidia / cuda / cudnn 설치 전에 호출)
validate_gpu_presence() {
  if ! has_nvidia_gpu; then
    log_warn "NVIDIA GPU 가 감지되지 않았습니다."
    if ! confirm "GPU 없이 계속 진행하시겠습니까?"; then
      log_info "설치를 취소합니다."
      exit 0
    fi
  fi
}

# 전체 검증 한 번에
validate_all() {
  validate_driver_request
  validate_cuda_request
  validate_cudnn_request
  validate_driver_cuda_compatibility
}
