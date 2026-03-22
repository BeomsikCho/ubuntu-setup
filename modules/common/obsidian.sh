#!/usr/bin/env bash
# ============================================================
# modules/common/obsidian.sh — Obsidian 설치
# 공식 .deb 직접 다운로드 방식
# GitHub Releases 최신 버전 자동 감지
# ============================================================

install_obsidian() {
  log_step "Obsidian 설치"

  if command_exists obsidian; then
    log_warn "Obsidian 이미 설치되어 있습니다."
    record_installed "obsidian" "installed"
    return 0
  fi

  # AppImage나 .deb로 설치된 경우 확인
  if dpkg -l obsidian 2>/dev/null | grep -q "^ii"; then
    log_warn "Obsidian (deb) 이미 설치되어 있습니다."
    record_installed "obsidian" "installed"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "GitHub API 에서 Obsidian 최신 버전 확인"
    log_dry "download obsidian_<ver>_amd64.deb"
    log_dry "apt-get install -y ./obsidian_<ver>_amd64.deb"
    return 0
  fi

  require_sudo
  apt_install curl wget

  local version deb_url deb_path

  # GitHub API로 최신 릴리스 버전 자동 감지
  version="$(_obsidian_latest_version)"

  if [[ -z "$version" ]]; then
    log_error "Obsidian 최신 버전 조회 실패."
    log_error "수동 다운로드: https://obsidian.md/download"
    exit 1
  fi

  log_info "Obsidian 최신 버전: ${version}"

  deb_url="https://github.com/obsidianmd/obsidian-releases/releases/download/v${version}/obsidian_${version}_amd64.deb"
  deb_path="/tmp/obsidian_${version}_amd64.deb"

  log_info "Obsidian .deb 다운로드 중..."
  download_file "$deb_url" "$deb_path"

  sudo apt-get install -y "$deb_path"
  sudo apt-get install -f -y   # 의존성 정리

  rm -f "$deb_path"

  record_installed "obsidian" "$version"
  log_info "Obsidian ${version} 설치 완료"
}

_obsidian_latest_version() {
  # GitHub releases API로 최신 tag 이름 조회
  # v1.7.7 → 1.7.7
  curl -fsSL \
    "https://api.github.com/repos/obsidianmd/obsidian-releases/releases/latest" \
    2>/dev/null \
    | grep '"tag_name"' \
    | head -1 \
    | grep -oP '[\d.]+'
}

status_obsidian() {
  echo -e "\033[1;36mObsidian:\033[0m"
  if dpkg -l obsidian 2>/dev/null | grep -q "^ii"; then
    local ver
    ver="$(dpkg -l obsidian 2>/dev/null | grep '^ii' | awk '{print $3}')"
    echo "  버전: ${ver}"
  elif command_exists obsidian; then
    echo "  설치됨 (버전 확인 불가)"
  else
    echo "  미설치"
  fi
}