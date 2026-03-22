#!/usr/bin/env bash
# ============================================================
# profiles/ai-full.sh — AI 풀 스택 환경
# dev + nvidia-driver + cuda + cudnn
# ============================================================

profile_ai_full() {
  log_step "Profile: ai-full"

  install_git
  install_zsh
  install_ohmyzsh
  install_cmake
  install_gdb
  install_uv
  install_docker
  install_vscode
  install_chrome
  install_obsidian
  install_nvidia_driver "$REQUESTED_DRIVER_VERSION"
  install_cuda "$REQUESTED_CUDA_VERSION"
  install_cudnn "$REQUESTED_CUDNN_VERSION" "$REQUESTED_CUDA_VERSION"

  log_info "Profile ai-full 완료."
  log_warn "NVIDIA Driver 설치 후 재부팅이 권장됩니다."
}