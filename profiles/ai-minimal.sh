#!/usr/bin/env bash
# ============================================================
# profiles/ai-minimal.sh — AI 환경 (드라이버까지)
# dev + nvidia-driver
# ============================================================

profile_ai_minimal() {
  log_step "Profile: ai-minimal"

  install_zsh
  install_ohmyzsh
  install_vscode
  install_chrome
  install_nvidia_driver "$REQUESTED_DRIVER_VERSION"

  log_info "Profile ai-minimal 완료. 재부팅 후 CUDA 설치를 진행하세요."
}
