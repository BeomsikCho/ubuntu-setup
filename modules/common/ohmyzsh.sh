#!/usr/bin/env bash
# ============================================================
# modules/common/ohmyzsh.sh — oh-my-zsh 설치
# ============================================================

install_ohmyzsh() {
  log_step "oh-my-zsh 설치"

  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    log_warn "oh-my-zsh 이미 설치되어 있습니다: $HOME/.oh-my-zsh"
    record_installed "ohmyzsh" "already"
    return 0
  fi

  if ! command_exists zsh; then
    log_error "oh-my-zsh 설치 전에 zsh 가 필요합니다. 먼저 zsh 를 설치하세요."
    exit 1
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "oh-my-zsh installer (RUNZSH=no CHSH=no KEEP_ZSHRC=yes)"
    log_dry "clone zsh-autosuggestions"
    log_dry "clone zsh-syntax-highlighting"
    return 0
  fi

  apt_install curl git

  # ZSHRC 없으면 미리 생성 (installer 가 덮어쓰는 걸 방지)
  [[ ! -f "$HOME/.zshrc" ]] && touch "$HOME/.zshrc"

  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

  local zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

  # zsh-autosuggestions
  if [[ ! -d "$zsh_custom/plugins/zsh-autosuggestions" ]]; then
    log_info "zsh-autosuggestions 설치 중..."
    git clone --depth=1 \
      https://github.com/zsh-users/zsh-autosuggestions \
      "$zsh_custom/plugins/zsh-autosuggestions"
  fi

  # zsh-syntax-highlighting
  if [[ ! -d "$zsh_custom/plugins/zsh-syntax-highlighting" ]]; then
    log_info "zsh-syntax-highlighting 설치 중..."
    git clone --depth=1 \
      https://github.com/zsh-users/zsh-syntax-highlighting \
      "$zsh_custom/plugins/zsh-syntax-highlighting"
  fi

  # powerlevel10k 테마 설치
  _install_powerlevel10k

  # .zshrc 설정 적용
  _configure_zshrc

  record_installed "ohmyzsh" "latest"
  log_info "oh-my-zsh 설치 완료"
  log_info "터미널 재시작 후 powerlevel10k 설정 마법사가 자동으로 실행됩니다."
}

_install_powerlevel10k() {
  local zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
  local p10k_dir="$zsh_custom/themes/powerlevel10k"

  if [[ -d "$p10k_dir" ]]; then
    log_warn "powerlevel10k 이미 설치되어 있습니다."
    return 0
  fi

  log_info "powerlevel10k 설치 중..."
  git clone --depth=1 \
    https://github.com/romkatv/powerlevel10k.git \
    "$p10k_dir"
}

_configure_zshrc() {
  local zshrc="$HOME/.zshrc"

  # 1. ZSH_THEME 을 powerlevel10k 로 교체
  if grep -q '^ZSH_THEME=' "$zshrc"; then
    sed -i 's|^ZSH_THEME=.*|ZSH_THEME="powerlevel10k/powerlevel10k"|' "$zshrc"
    log_info ".zshrc ZSH_THEME → powerlevel10k"
  else
    echo 'ZSH_THEME="powerlevel10k/powerlevel10k"' >> "$zshrc"
  fi

  # 2. plugins 블록 교체
  #    oh-my-zsh 기본 .zshrc 는 plugins=(git) 한 줄짜리이므로
  #    sed 로 해당 라인을 멀티라인 블록으로 교체한다.
  if grep -q '^plugins=' "$zshrc"; then
    # plugins=(...) 전체를 원하는 블록으로 교체
    # 멀티라인 대응: plugins=(...)가 여러 줄에 걸쳐 있을 수 있으므로
    # Python 한 줄로 안전하게 처리
    python3 - "$zshrc" <<'EOF'
import re, sys

path = sys.argv[1]
with open(path, 'r') as f:
    content = f.read()

new_plugins = (
    "plugins=(\n"
    "    git\n"
    "    zsh-syntax-highlighting\n"
    "    zsh-autosuggestions\n"
    ")"
)

# plugins=(...) 블록 전체를 교체 (멀티라인 포함)
content = re.sub(
    r'plugins=\(.*?\)',
    new_plugins,
    content,
    flags=re.DOTALL
)

with open(path, 'w') as f:
    f.write(content)

print("plugins 블록 업데이트 완료")
EOF
  else
    cat >> "$zshrc" <<'ZSHPLUGINS'
plugins=(
    git
    zsh-syntax-highlighting
    zsh-autosuggestions
)
ZSHPLUGINS
  fi

  log_info ".zshrc plugins 업데이트 완료"
}

status_ohmyzsh() {
  echo -e "\033[1;36moh-my-zsh:\033[0m"
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    # HEAD commit hash로 버전 대체 (oh-my-zsh는 별도 버전 없음)
    local commit
    commit="$(git -C "$HOME/.oh-my-zsh" rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
    echo "  설치됨: $HOME/.oh-my-zsh (commit: ${commit})"

    # 테마 확인
    local theme
    theme="$(grep '^ZSH_THEME=' "$HOME/.zshrc" 2>/dev/null | cut -d'"' -f2 || echo '미설정')"
    echo "  테마: ${theme}"

    # powerlevel10k 확인
    local zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    if [[ -d "$zsh_custom/themes/powerlevel10k" ]]; then
      local p10k_commit
      p10k_commit="$(git -C "$zsh_custom/themes/powerlevel10k" rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
      echo "  powerlevel10k: 설치됨 (commit: ${p10k_commit})"
    else
      echo "  powerlevel10k: 미설치"
    fi

    # 플러그인 확인 — python3 로 plugins=(...) 블록만 정확하게 파싱
    local plugins
    plugins="$(python3 - "$HOME/.zshrc" <<'PYEOF' 2>/dev/null
import re, sys
try:
    content = open(sys.argv[1]).read()
    m = re.search(r'plugins=\((.*?)\)', content, re.DOTALL)
    if m:
        items = m.group(1).split()
        print(' '.join(items))
    else:
        print('미설정')
except Exception:
    print('파싱 실패')
PYEOF
)"
    echo "  plugins: ${plugins:-미설정}"
  else
    echo "  미설치"
  fi
}