#!/usr/bin/env bash
# ============================================================
# main.sh — Ubuntu Setup Script (진입점)
# 지원 OS: Ubuntu 20.04 / 22.04 / 24.04
# ============================================================
set -Eeuo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export BASE_DIR

# ---- 라이브러리 로드 ----------------------------------------
source "$BASE_DIR/lib/common.sh"
source "$BASE_DIR/lib/os.sh"
source "$BASE_DIR/lib/cli.sh"
source "$BASE_DIR/lib/registry.sh"
source "$BASE_DIR/lib/validate.sh"
source "$BASE_DIR/config/compatibility.conf"

# ---- OS 감지 -----------------------------------------------
detect_os

# ---- 공통 모듈 로드 ----------------------------------------
source "$BASE_DIR/modules/common/git.sh"
source "$BASE_DIR/modules/common/zsh.sh"
source "$BASE_DIR/modules/common/ohmyzsh.sh"
source "$BASE_DIR/modules/common/vscode.sh"
source "$BASE_DIR/modules/common/chrome.sh"
source "$BASE_DIR/modules/common/obsidian.sh"
source "$BASE_DIR/modules/common/docker.sh"
source "$BASE_DIR/modules/common/uv.sh"
source "$BASE_DIR/modules/common/cmake.sh"
source "$BASE_DIR/modules/common/gdb.sh"
source "$BASE_DIR/modules/common/utils.sh"

# ---- GPU 모듈 로드 (버전별 구현 없음: 공통 모듈에서 OS 분기 처리) ----
source "$BASE_DIR/modules/gpu/nvidia-driver.sh"
source "$BASE_DIR/modules/gpu/cuda.sh"
source "$BASE_DIR/modules/gpu/cudnn.sh"

# ---- ROS2 모듈 로드 ----------------------------------------
source "$BASE_DIR/modules/robot/ros2.sh"

# ---- 프로파일 로드 ------------------------------------------
source "$BASE_DIR/profiles/dev.sh"
source "$BASE_DIR/profiles/ai-minimal.sh"
source "$BASE_DIR/profiles/ai-full.sh"
source "$BASE_DIR/profiles/robot.sh"

# ---- CLI 파싱 -----------------------------------------------
parse_args "$@"

# ---- 특수 명령 처리 -----------------------------------------

# --list-supported
if [[ "${LIST_SUPPORTED:-false}" == "true" ]]; then
  print_supported_versions
  exit 0
fi

# --status
if [[ "${SHOW_STATUS:-false}" == "true" ]]; then
  echo ""
  echo -e "\033[1;36m=== Dev Tools ===\033[0m"
  status_git
  status_zsh
  status_ohmyzsh
  status_vscode
  status_chrome
  status_cmake
  status_gdb
  status_uv
  status_docker
  status_utils
  echo ""
  echo -e "\033[1;36m=== GPU Stack ===\033[0m"
  status_nvidia_driver
  status_cuda
  status_cudnn
  echo ""
  echo -e "\033[1;36m=== ROS2 ===\033[0m"
  status_ros2
  echo ""
  echo -e "\033[1;36m=== Install Log ===\033[0m"
  state_file="$BASE_DIR/state/install-state.log"
  if [[ -f "$state_file" ]]; then
    cat "$state_file"
  else
    echo "  설치 기록 없음"
  fi
  exit 0
fi

# ---- action 이 없으면 usage ---------------------------------
if [[ -z "${ACTION_TYPE:-}" ]]; then
  print_usage
  exit 1
fi

# ---- Validation --------------------------------------------
validate_all

# ---- dry-run 헤더 ------------------------------------------
if [[ "${DRY_RUN:-false}" == "true" ]]; then
  echo ""
  echo -e "\033[1;35m========== DRY-RUN MODE ==========\033[0m"
  echo -e "\033[1;35m실제 설치는 수행되지 않습니다.\033[0m"
  echo -e "\033[1;35m==================================\033[0m"
  echo ""
fi

# ---- 실행 --------------------------------------------------
case "$ACTION_TYPE" in
  profile)
    case "$ACTION_NAME" in
      dev)         profile_dev ;;
      ai-minimal)  profile_ai_minimal ;;
      ai-full)     profile_ai_full ;;
      robot)       profile_robot ;;
      *)
        log_error "알 수 없는 profile: ${ACTION_NAME}"
        print_usage
        exit 1
        ;;
    esac
    ;;

  module)
    case "$ACTION_NAME" in
      git)      install_git ;;
      zsh)      install_zsh ;;
      ohmyzsh)  install_ohmyzsh ;;
      vscode)   install_vscode ;;
      chrome)   install_chrome ;;
      obsidian) install_obsidian ;;
      docker)   install_docker ;;
      uv)       install_uv ;;
      cmake)    install_cmake ;;
      gdb)      install_gdb ;;
      utils)    install_utils ;;
      htop)     install_htop ;;
      tmux)     install_tmux ;;
      neovim)   install_neovim ;;
      nvidia)   install_nvidia_driver "$REQUESTED_DRIVER_VERSION" ;;
      cuda)     install_cuda "$REQUESTED_CUDA_VERSION" ;;
      cudnn)    install_cudnn "$REQUESTED_CUDNN_VERSION" "$REQUESTED_CUDA_VERSION" ;;
      ros2)     install_ros2 ;;
      *)
        log_error "알 수 없는 module: ${ACTION_NAME}"
        print_usage
        exit 1
        ;;
    esac
    ;;
esac