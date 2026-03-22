#!/usr/bin/env bash
# ============================================================
# modules/common/gdb.sh — GDB + 디버깅 도구 설치
# ============================================================

install_gdb() {
  log_step "GDB 설치"

  if command_exists gdb; then
    log_warn "GDB 이미 설치되어 있습니다: $(gdb --version | head -1)"
    record_installed "gdb" "$(gdb --version | head -1 | grep -oP '[\d.]+'  | head -1)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y gdb gdbserver valgrind strace ltrace"
    return 0
  fi

  apt_install \
    gdb \
    gdbserver \
    valgrind \
    strace \
    ltrace

  local ver
  ver="$(gdb --version | head -1)"
  record_installed "gdb" "$ver"
  log_info "GDB 설치 완료: ${ver}"
  log_info "함께 설치된 도구: gdbserver, valgrind, strace, ltrace"
}

status_gdb() {
  echo -e "\033[1;36mGDB:\033[0m"
  if command_exists gdb; then
    echo "  $(gdb --version | head -1)"
  else
    echo "  미설치"
  fi
}