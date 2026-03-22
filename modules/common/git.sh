#!/usr/bin/env bash
# ============================================================
# modules/common/git.sh — Git 설치 + 기본 설정
# ============================================================

install_git() {
  log_step "Git 설치"

  if command_exists git; then
    log_warn "Git 이미 설치되어 있습니다: $(git --version)"
    record_installed "git" "$(git --version | awk '{print $3}')"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y git git-lfs"
    return 0
  fi

  apt_install git git-lfs

  # git-lfs 초기화
  git lfs install --system 2>/dev/null || git lfs install

  record_installed "git" "$(git --version | awk '{print $3}')"
  log_info "Git 설치 완료: $(git --version)"
}

configure_git() {
  log_step "Git 기본 설정"

  if [[ "${ASSUME_YES:-false}" == "true" ]]; then
    log_warn "--yes 모드: git user 설정을 건너뜁니다. 나중에 수동으로 설정하세요."
    log_warn "  git config --global user.name  \"Your Name\""
    log_warn "  git config --global user.email \"you@example.com\""
    return 0
  fi

  local current_name
  current_name="$(git config --global user.name 2>/dev/null || true)"
  local current_email
  current_email="$(git config --global user.email 2>/dev/null || true)"

  if [[ -n "$current_name" && -n "$current_email" ]]; then
    log_warn "Git 이미 설정되어 있습니다: ${current_name} <${current_email}>"
    if ! confirm "다시 설정하시겠습니까?"; then
      return 0
    fi
  fi

  local name email
  read -rp "$(echo -e "\033[1;33m[INPUT]\033[0m Git user.name  : ")" name
  read -rp "$(echo -e "\033[1;33m[INPUT]\033[0m Git user.email : ")" email

  [[ -n "$name" ]]  && git config --global user.name  "$name"
  [[ -n "$email" ]] && git config --global user.email "$email"

  # 기본 branch 이름
  git config --global init.defaultBranch main

  # pull 전략
  git config --global pull.rebase false

  # 자주 쓰는 alias
  git config --global alias.st   status
  git config --global alias.co   checkout
  git config --global alias.br   branch
  git config --global alias.lg   "log --oneline --graph --decorate --all"

  log_info "Git 설정 완료"
  git config --global --list | grep -E "user\.|init\.|pull\.|alias\." \
    | awk '{print "  " $0}'
}

status_git() {
  echo -e "\033[1;36mGit:\033[0m"
  if command_exists git; then
    echo "  $(git --version)"
    local name email
    name="$(git config --global user.name  2>/dev/null || echo '미설정')"
    email="$(git config --global user.email 2>/dev/null || echo '미설정')"
    echo "  user.name  : ${name}"
    echo "  user.email : ${email}"
  else
    echo "  미설치"
  fi
}