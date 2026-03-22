#!/usr/bin/env bash
# ============================================================
# lib/cli.sh — CLI 인자 파싱
# ============================================================

parse_args() {
  ACTION_TYPE=""
  ACTION_NAME=""
  REQUESTED_DRIVER_VERSION=""
  REQUESTED_CUDA_VERSION=""
  REQUESTED_CUDNN_VERSION=""
  ASSUME_YES="false"
  DRY_RUN="false"
  LIST_SUPPORTED="false"
  SHOW_STATUS="false"

  REQUESTED_ROS2_INSTALL_TYPE=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --profile)
        ACTION_TYPE="profile"
        ACTION_NAME="${2:?'--profile 뒤에 이름이 필요합니다'}"
        shift 2
        ;;
      --module)
        ACTION_TYPE="module"
        ACTION_NAME="${2:?'--module 뒤에 이름이 필요합니다'}"
        shift 2
        ;;
      --driver-version)
        REQUESTED_DRIVER_VERSION="${2:?'--driver-version 뒤에 버전이 필요합니다'}"
        shift 2
        ;;
      --cuda-version)
        REQUESTED_CUDA_VERSION="${2:?'--cuda-version 뒤에 버전이 필요합니다'}"
        shift 2
        ;;
      --cudnn-version)
        REQUESTED_CUDNN_VERSION="${2:?'--cudnn-version 뒤에 버전이 필요합니다'}"
        shift 2
        ;;
      --ros2-install-type)
        REQUESTED_ROS2_INSTALL_TYPE="${2:?'--ros2-install-type 뒤에 값이 필요합니다 (desktop|base)'}"
        shift 2
        ;;
      --yes|-y)
        ASSUME_YES="true"
        shift
        ;;
      --dry-run)
        DRY_RUN="true"
        shift
        ;;
      --list-supported)
        LIST_SUPPORTED="true"
        shift
        ;;
      --status)
        SHOW_STATUS="true"
        shift
        ;;
      --help|-h)
        print_usage
        exit 0
        ;;
      *)
        log_error "알 수 없는 옵션: $1"
        print_usage
        exit 1
        ;;
    esac
  done

  export ACTION_TYPE ACTION_NAME
  export REQUESTED_DRIVER_VERSION REQUESTED_CUDA_VERSION REQUESTED_CUDNN_VERSION
  export REQUESTED_ROS2_INSTALL_TYPE
  export ASSUME_YES DRY_RUN LIST_SUPPORTED SHOW_STATUS
}

print_usage() {
  cat <<EOF

Ubuntu Setup Script
===================

Usage:
  ./main.sh --profile <name>  [options]
  ./main.sh --module  <name>  [options]
  ./main.sh --list-supported  [--module <name>]
  ./main.sh --status

Profiles:
  dev           git, zsh, oh-my-zsh, cmake, gdb, uv, docker, vscode, chrome, obsidian
  ai-minimal    dev + nvidia-driver
  ai-full       dev + nvidia-driver + cuda + cudnn
  robot         dev + ros2

Modules:
  git           Git 설치 + 기본 설정
  zsh           zsh 설치 및 기본 셸 변경
  ohmyzsh       oh-my-zsh + powerlevel10k 설치
  vscode        Visual Studio Code 설치
  chrome        Google Chrome 설치
  obsidian      Obsidian 설치
  docker        Docker Engine + NVIDIA Container Toolkit 설치
  uv            uv Python 패키지 매니저 설치
  cmake         CMake 설치 (Kitware 공식 repo)
  gdb           GDB + valgrind + strace 설치
  nvidia        NVIDIA Driver 설치
  cuda          CUDA Toolkit 설치
  cudnn         cuDNN 설치
  ros2          ROS2 설치 (distro 는 Ubuntu 버전으로 자동 결정)

GPU options:
  --driver-version <ver>    예: --driver-version 560
  --cuda-version   <ver>    예: --cuda-version 12.4
  --cudnn-version  <ver>    예: --cudnn-version 9

ROS2 options:
  --ros2-install-type <type>   desktop (기본) | base

Flags:
  --yes, -y     모든 확인 질문에 자동으로 yes
  --dry-run     실제 설치 없이 계획만 출력
  --status      설치된 GPU 스택 버전 확인
  --list-supported  지원 버전 목록 출력

Examples:
  ./main.sh --profile dev
  ./main.sh --profile ai-full --cuda-version 12.4 --cudnn-version 9
  ./main.sh --module cuda --cuda-version 12.4 --yes
  ./main.sh --module cuda --cuda-version 12.4 --dry-run
  ./main.sh --list-supported
  ./main.sh --status

EOF
}