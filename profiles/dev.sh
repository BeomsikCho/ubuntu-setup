#!/usr/bin/env bash
# ============================================================
# profiles/dev.sh — 개발 기본 환경
# git, zsh, oh-my-zsh, vscode, chrome, obsidian,
# docker, uv, cmake, gdb
# ============================================================

profile_dev() {
  log_step "Profile: dev"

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

  log_info "Profile dev 완료"
}