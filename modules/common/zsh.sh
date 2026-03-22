#!/usr/bin/env bash
# ============================================================
# modules/common/zsh.sh — zsh 설치
# ============================================================

install_zsh() {
  log_step "zsh 설치"

  if command_exists zsh; then
    log_warn "zsh 이미 설치되어 있습니다: $(zsh --version)"
    record_installed "zsh" "$(zsh --version | awk '{print $2}')"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y zsh git curl"
    log_dry "chsh -s /usr/bin/zsh"
    return 0
  fi

  apt_install zsh git curl

  local zsh_path
  zsh_path="$(command -v zsh)"

  if [[ "$SHELL" != "$zsh_path" ]]; then
    if confirm "기본 셸을 zsh 로 변경하시겠습니까? (재로그인 필요)"; then
      chsh -s "$zsh_path"
      log_info "기본 셸이 zsh 로 변경되었습니다. 재로그인 후 적용됩니다."
    fi
  else
    log_warn "zsh 이미 기본 셸입니다."
  fi

  record_installed "zsh" "$(zsh --version | awk '{print $2}')"
  log_info "zsh 설치 완료"
}

status_zsh() {
  echo -e "\033[1;36mzsh:\033[0m"
  if command_exists zsh; then
    echo "  버전: $(zsh --version)"
    echo "  경로: $(which zsh)"
    if [[ "$SHELL" == "$(which zsh)" ]]; then
      echo "  기본 셸: 설정됨 ✓"
    else
      echo "  기본 셸: 미설정 (현재 $SHELL)"
    fi
  else
    echo "  미설치"
  fi
}