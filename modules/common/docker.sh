#!/usr/bin/env bash
# ============================================================
# modules/common/docker.sh — Docker Engine 설치
#                           + NVIDIA Container Toolkit (옵션)
#
# Docker 공식 apt repo 방식 사용 (snap/ubuntu repo 아님)
# NVIDIA Container Toolkit은 GPU 감지 시 자동 제안
# ============================================================

install_docker() {
  log_step "Docker Engine 설치"

  if command_exists docker; then
    log_warn "Docker 이미 설치되어 있습니다: $(docker --version)"
    record_installed "docker" "$(docker --version | grep -oP '[\d.]+'  | head -1)"
    # NVIDIA toolkit은 별도로 확인
    _maybe_install_nvidia_container_toolkit
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "Docker 공식 apt repo 등록"
    log_dry "apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
    log_dry "usermod -aG docker \$USER"
    if has_nvidia_gpu; then
      log_dry "NVIDIA Container Toolkit 설치"
    fi
    return 0
  fi

  require_sudo

  # 기존 구버전 제거 (ubuntu 기본 repo 버전)
  _remove_old_docker

  # 공식 repo 등록
  _register_docker_repo

  # 패키지 설치
  sudo apt-get update -qq
  sudo apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

  # 현재 유저를 docker 그룹에 추가 (sudo 없이 사용)
  _add_user_to_docker_group

  # 서비스 활성화
  sudo systemctl enable docker
  sudo systemctl start docker

  local ver
  ver="$(docker --version | grep -oP '[\d.]+' | head -1)"
  record_installed "docker" "$ver"
  log_info "Docker ${ver} 설치 완료"
  log_warn "docker 그룹 적용을 위해 재로그인이 필요합니다."
  log_warn "또는 현재 세션에서 바로 사용: newgrp docker"

  # NVIDIA GPU 있으면 Container Toolkit 추가 설치
  _maybe_install_nvidia_container_toolkit
}

# ---- 기존 Docker 제거 --------------------------------------

_remove_old_docker() {
  local old_pkgs=(docker docker-engine docker.io containerd runc)
  for pkg in "${old_pkgs[@]}"; do
    if dpkg -l "$pkg" 2>/dev/null | grep -q "^ii"; then
      log_info "구버전 패키지 제거: ${pkg}"
      sudo apt-get remove -y "$pkg" 2>/dev/null || true
    fi
  done
}

# ---- Docker 공식 repo 등록 ---------------------------------

_register_docker_repo() {
  if [[ -f /etc/apt/sources.list.d/docker.list ]]; then
    log_info "Docker apt repo 이미 등록되어 있습니다."
    return 0
  fi

  log_info "Docker 공식 apt repo 등록 중..."

  apt_install ca-certificates curl gnupg lsb-release

  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  sudo chmod a+r /etc/apt/keyrings/docker.gpg

  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

  log_info "Docker apt repo 등록 완료"
}

# ---- 유저 그룹 추가 ----------------------------------------

_add_user_to_docker_group() {
  if groups "$USER" | grep -q docker; then
    log_warn "${USER} 이미 docker 그룹에 속해 있습니다."
    return 0
  fi
  sudo usermod -aG docker "$USER"
  log_info "${USER} → docker 그룹 추가 완료"
}

# ---- NVIDIA Container Toolkit ------------------------------

_maybe_install_nvidia_container_toolkit() {
  if ! has_nvidia_gpu; then
    return 0
  fi

  if dpkg -l nvidia-container-toolkit 2>/dev/null | grep -q "^ii"; then
    log_warn "NVIDIA Container Toolkit 이미 설치되어 있습니다."
    return 0
  fi

  log_info "NVIDIA GPU 감지됨 → NVIDIA Container Toolkit 설치를 제안합니다."
  log_info "이 도구가 있으면 Docker 컨테이너 안에서 GPU를 사용할 수 있습니다."

  if ! confirm "NVIDIA Container Toolkit 을 설치하시겠습니까?"; then
    log_info "NVIDIA Container Toolkit 설치를 건너뜁니다."
    return 0
  fi

  install_nvidia_container_toolkit
}

install_nvidia_container_toolkit() {
  log_step "NVIDIA Container Toolkit 설치"

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "NVIDIA Container Toolkit apt repo 등록"
    log_dry "apt-get install -y nvidia-container-toolkit"
    log_dry "nvidia-ctk runtime configure --runtime=docker"
    log_dry "systemctl restart docker"
    return 0
  fi

  require_sudo

  # NVIDIA Container Toolkit repo 등록
  if [[ ! -f /etc/apt/sources.list.d/nvidia-container-toolkit.list ]]; then
    log_info "NVIDIA Container Toolkit repo 등록 중..."

    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
      | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

    curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
      | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
      | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null
  fi

  sudo apt-get update -qq
  sudo apt-get install -y nvidia-container-toolkit

  # Docker runtime 설정
  sudo nvidia-ctk runtime configure --runtime=docker
  sudo systemctl restart docker

  record_installed "nvidia-container-toolkit" "installed"
  log_info "NVIDIA Container Toolkit 설치 완료"
  log_info "GPU 컨테이너 실행 예시: docker run --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi"
}

# ---- 상태 확인 ---------------------------------------------

status_docker() {
  echo -e "\033[1;36mDocker:\033[0m"
  if command_exists docker; then
    echo "  $(docker --version)"
    if sudo docker info >/dev/null 2>&1; then
      echo "  daemon: 실행 중"
    else
      echo "  daemon: 중지됨"
    fi
    if dpkg -l nvidia-container-toolkit 2>/dev/null | grep -q "^ii"; then
      echo "  NVIDIA Container Toolkit: 설치됨"
    else
      echo "  NVIDIA Container Toolkit: 미설치"
    fi
  else
    echo "  미설치"
  fi
}