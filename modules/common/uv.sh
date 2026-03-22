#!/usr/bin/env bash
# ============================================================
# modules/common/uv.sh — uv 설치 (Python 패키지 매니저)
# 공식 installer script (curl) 방식
# 설치 경로: ~/.cargo/bin/uv (또는 ~/.local/bin/uv)
# ============================================================

install_uv() {
  log_step "uv 설치"

  if command_exists uv; then
    log_warn "uv 이미 설치되어 있습니다: $(uv --version)"
    record_installed "uv" "$(uv --version | awk '{print $2}')"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "curl -LsSf https://astral.sh/uv/install.sh | sh"
    log_dry "PATH 에 ~/.cargo/bin 추가 → ~/.bashrc, ~/.zshrc"
    return 0
  fi

  apt_install curl

  log_info "uv 공식 installer 실행 중..."
  curl -LsSf https://astral.sh/uv/install.sh | sh

  # installer는 ~/.cargo/bin 또는 ~/.local/bin 에 설치함
  # 두 경로 모두 PATH에 추가 (중복은 ensure_line_in_file이 방지)
  _uv_setup_path

  # 현재 셸에도 즉시 적용
  export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

  if command_exists uv; then
    record_installed "uv" "$(uv --version | awk '{print $2}')"
    log_info "uv 설치 완료: $(uv --version)"
  else
    log_warn "uv 설치 후 PATH 인식 안됨. 재로그인 후 확인하세요."
    log_warn "경로 확인: ls ~/.cargo/bin/uv ~/.local/bin/uv"
  fi
}

_uv_setup_path() {
  local cargo_path='export PATH="$HOME/.cargo/bin:$PATH"'
  local local_path='export PATH="$HOME/.local/bin:$PATH"'

  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ ! -f "$rc" ]] && continue
    ensure_line_in_file "$cargo_path" "$rc"
    ensure_line_in_file "$local_path" "$rc"
    log_info "uv PATH 추가: $rc"
  done
}

status_uv() {
  echo -e "\033[1;36muv:\033[0m"

  # command_exists 는 현재 셸 PATH 기준이라
  # ~/.local/bin 이 PATH에 없으면 설치됐어도 못 찾음
  # → 실제 설치 경로를 직접 확인
  local uv_bin=""
  if command_exists uv; then
    uv_bin="$(which uv)"
  elif [[ -x "$HOME/.local/bin/uv" ]]; then
    uv_bin="$HOME/.local/bin/uv"
  elif [[ -x "$HOME/.cargo/bin/uv" ]]; then
    uv_bin="$HOME/.cargo/bin/uv"
  fi

  if [[ -n "$uv_bin" ]]; then
    echo "  $("$uv_bin" --version)"
    echo "  경로: ${uv_bin}"
    if ! command_exists uv; then
      echo "  ⚠ PATH 미적용 — 재로그인 또는 'source ~/.bashrc' 필요"
    fi
  else
    echo "  미설치"
  fi
}