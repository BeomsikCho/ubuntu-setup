#!/usr/bin/env bash
# ============================================================
# modules/common/TEMPLATE.sh — 새 모듈 작성 템플릿
#
# 사용법:
#   1. 이 파일을 복사한다
#      cp modules/common/TEMPLATE.sh modules/common/<name>.sh
#
#   2. TEMPLATE / template / __TOOL__ 을 실제 이름으로 교체한다
#
#   3. main.sh 에 source 줄 추가
#      source "$BASE_DIR/modules/common/<name>.sh"
#
#   4. main.sh 의 module dispatch case 에 항목 추가
#      <name>) install_<name> ;;
#
#   5. 필요한 프로파일의 install 함수 호출 추가
#      profiles/dev.sh 등에 install_<name> 추가
#
#   6. lib/cli.sh 의 usage Modules 섹션에 설명 추가
#
# 자세한 내용: docs/adding-module.md
# ============================================================

# install_ 함수명 규칙: install_<모듈명>
# 예) install_htop, install_neovim, install_myapp

install_template() {
  log_step "__TOOL__ 설치"

  # ---- 이미 설치됐는지 확인 (idempotent) ------------------
  # 방법 A: 실행 파일 존재 여부
  if command_exists __tool__; then
    log_warn "__TOOL__ 이미 설치되어 있습니다: $(__tool__ --version 2>/dev/null | head -1)"
    record_installed "template" "$(__tool__ --version 2>/dev/null | head -1)"
    return 0
  fi

  # 방법 B: dpkg로 설치 여부 확인 (apt로 설치하는 경우)
  # if dpkg -l __package-name__ 2>/dev/null | grep -q "^ii"; then
  #   log_warn "__TOOL__ 이미 설치되어 있습니다."
  #   return 0
  # fi

  # ---- dry-run 처리 ---------------------------------------
  # 실제 설치 없이 무엇을 할지만 출력
  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y __package-name__"
    # 또는
    # log_dry "curl ... | sh"
    # log_dry "dpkg -i __file__.deb"
    return 0
  fi

  # ---- 실제 설치 ------------------------------------------
  require_sudo

  # 방법 A: apt 단순 설치
  apt_install __package-name__

  # 방법 B: 외부 repo 등록 후 설치
  # _template_register_repo
  # sudo apt-get update -qq
  # sudo apt-get install -y __package-name__

  # 방법 C: .deb 직접 다운로드
  # local version
  # version="$(_template_latest_version)"
  # local deb_path="/tmp/__tool__-${version}.deb"
  # download_file "https://example.com/__tool__-${version}.deb" "$deb_path"
  # sudo apt-get install -y "$deb_path"
  # rm -f "$deb_path"

  # 방법 D: 공식 installer script
  # curl -fsSL https://example.com/install.sh | sh

  # ---- 환경 변수 설정 (필요한 경우) -----------------------
  # local export_line='export PATH="$HOME/.local/bin:$PATH"'
  # for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  #   [[ -f "$rc" ]] && ensure_line_in_file "$export_line" "$rc"
  # done

  # ---- 설치 기록 ------------------------------------------
  local ver
  ver="$(__tool__ --version 2>/dev/null | head -1 || echo 'installed')"
  record_installed "template" "$ver"
  log_info "__TOOL__ 설치 완료: ${ver}"
}

# ---- 내부 helper (필요한 경우만 작성) ----------------------

# GitHub Releases 최신 버전 조회 패턴
# _template_latest_version() {
#   curl -fsSL \
#     "https://api.github.com/repos/<owner>/<repo>/releases/latest" \
#     2>/dev/null \
#     | grep '"tag_name"' \
#     | head -1 \
#     | grep -oP '[\d.]+'
# }

# 외부 apt repo 등록 패턴
# _template_register_repo() {
#   if [[ -f /etc/apt/sources.list.d/__tool__.list ]]; then
#     log_info "__TOOL__ repo 이미 등록되어 있습니다."
#     return 0
#   fi
#   log_info "__TOOL__ apt repo 등록 중..."
#   curl -fsSL https://example.com/gpg.key \
#     | sudo gpg --dearmor -o /etc/apt/keyrings/__tool__.gpg
#   echo "deb [signed-by=/etc/apt/keyrings/__tool__.gpg] \
# https://example.com/apt stable main" \
#     | sudo tee /etc/apt/sources.list.d/__tool__.list >/dev/null
# }

# ---- 상태 확인 (--status 에서 호출) -----------------------
# 함수명 규칙: status_<모듈명>

status_template() {
  echo -e "\033[1;36m__TOOL__:\033[0m"
  if command_exists __tool__; then
    echo "  $(__tool__ --version 2>/dev/null | head -1)"
    echo "  경로: $(which __tool__)"
  else
    echo "  미설치"
  fi
}