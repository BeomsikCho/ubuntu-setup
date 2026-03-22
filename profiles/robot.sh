#!/usr/bin/env bash
# ============================================================
# profiles/robot.sh — 로보틱스 개발 환경
# dev + cmake + gdb + ros2
# ============================================================

profile_robot() {
  log_step "Profile: robot"

  install_git
  install_zsh
  install_ohmyzsh
  install_cmake
  install_gdb
  install_utils
  install_uv
  install_docker
  install_vscode
  install_chrome
  install_obsidian
  install_ros2

  log_info "Profile robot 완료"
  log_info "'source ~/.bashrc' 또는 재로그인 후 ROS2 환경이 활성화됩니다."
}