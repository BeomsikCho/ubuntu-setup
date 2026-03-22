# 새 모듈 추가 가이드

새로운 도구를 설치 스크립트에 추가하는 방법을 설명한다.

---

## 전체 흐름

새 모듈을 추가할 때 수정하는 파일은 최대 5곳이다.

```
1. modules/common/<name>.sh        새로 생성  — 실제 설치 로직
   modules/gpu/<name>.sh           (GPU 관련 모듈이라면 gpu/ 아래)

2. main.sh                         수정       — source + dispatch case 추가

3. lib/cli.sh                      수정       — usage Modules 섹션 설명 추가
                                              — 새 CLI 옵션이 필요하면 parse_args() 추가

4. profiles/<profile>.sh           수정       — 필요한 프로파일에 호출 추가 (선택)
                                              — 새 프로파일이라면 파일 생성 + main.sh 등록

5. docs/modules.md                 수정       — 모듈 목록 표에 한 줄 추가
   README.md                       수정       — 프로파일 표에 포함됐다면 업데이트 (선택)
```

---

## Step 1 — 모듈 파일 생성

### 어느 디렉토리에 넣을지

| 디렉토리 | 기준 |
|----------|------|
| `modules/common/` | OS 버전과 무관한 일반 도구 (git, vscode, docker 등) |
| `modules/gpu/` | GPU 스택 관련 (driver, cuda, cudnn) |
| `modules/ros2/` | ROS2 관련 |

새 도구가 일반 개발 도구라면 `modules/common/` 에 넣는다.

### 템플릿 복사

```bash
cp modules/common/TEMPLATE.sh modules/common/<name>.sh
```

파일 안의 `__TOOL__`, `__tool__`, `template` 을 실제 이름으로 교체한다.

```bash
# 예: fzf 추가
cp modules/common/TEMPLATE.sh modules/common/fzf.sh
sed -i 's/__TOOL__/fzf/g; s/__tool__/fzf/g; s/template/fzf/g' modules/common/fzf.sh
```

그 다음 파일을 열어서 설치 로직을 작성한다.

### 설치 방식별 패턴

**apt 단순 설치**
```bash
install_fzf() {
  log_step "fzf 설치"

  if command_exists fzf; then
    log_warn "fzf 이미 설치되어 있습니다: $(fzf --version)"
    record_installed "fzf" "$(fzf --version)"
    return 0
  fi

  if [[ "${DRY_RUN:-false}" == "true" ]]; then
    log_dry "apt-get install -y fzf"
    return 0
  fi

  apt_install fzf
  record_installed "fzf" "$(fzf --version)"
  log_info "fzf 설치 완료"
}
```

**GitHub Releases .deb 다운로드**
```bash
install_fzf() {
  # ...

  local version
  version="$(curl -fsSL \
    https://api.github.com/repos/junegunn/fzf/releases/latest \
    | grep '"tag_name"' | head -1 | grep -oP '[\d.]+')"

  local deb_url="https://github.com/junegunn/fzf/releases/download/v${version}/fzf-${version}-linux_amd64.tar.gz"
  # ...
}
```

**공식 installer script**
```bash
install_fzf() {
  # ...
  curl -fsSL https://raw.githubusercontent.com/junegunn/fzf/master/install \
    | bash -s -- --all --no-fish
  # ...
}
```

### 반드시 지켜야 할 규칙

| 규칙 | 이유 |
|------|------|
| 함수 시작부에 이미 설치 여부 확인 | 같은 스크립트 두 번 실행해도 안전해야 함 (idempotent) |
| `DRY_RUN` 분기 필수 | `--dry-run` 옵션 지원 |
| `record_installed` 호출 | `state/install-state.log` 기록 |
| `status_<name>()` 함수 작성 | `--status` 출력에서 사용 |
| `log_step` 으로 시작 | 출력 일관성 |

### 공용 함수 목록 (`lib/common.sh`)

| 함수 | 설명 |
|------|------|
| `log_info "msg"` | 초록색 `[INFO]` 출력 |
| `log_warn "msg"` | 노란색 `[WARN]` 출력 |
| `log_error "msg"` | 빨간색 `[ERROR]` 출력 (stderr) |
| `log_step "msg"` | 섹션 구분선 출력 |
| `log_dry "msg"` | `[DRY-RUN]` 출력 |
| `command_exists <cmd>` | 명령 존재 여부 확인 |
| `apt_install <pkg...>` | apt 설치 래퍼 (dry-run 지원) |
| `download_file <url> <path>` | curl/wget 다운로드 (dry-run 지원) |
| `ensure_line_in_file <line> <file>` | 중복 없이 파일에 줄 추가 |
| `confirm "msg"` | yes/no 프롬프트 (`--yes` 옵션 지원) |
| `require_sudo` | sudo 권한 확인 |
| `record_installed <name> <version>` | 설치 기록 저장 |

---

## Step 2 — main.sh 수정

두 곳을 수정한다.

### 2-1. 모듈 source 추가

`modules/common/` 섹션에 추가한다. 알파벳 순서 또는 관련 모듈 근처에 넣는다.

```bash
# main.sh — 공통 모듈 로드 섹션
source "$BASE_DIR/modules/common/cmake.sh"
source "$BASE_DIR/modules/common/fzf.sh"    # ← 추가
source "$BASE_DIR/modules/common/gdb.sh"
source "$BASE_DIR/modules/common/utils.sh"
```

### 2-2. module dispatch case 추가

```bash
# main.sh — module) case 블록
      gdb)      install_gdb ;;
      fzf)      install_fzf ;;    # ← 추가
      utils)    install_utils ;;
```

새 CLI 옵션 인자가 있는 모듈이라면 인자도 전달한다.

```bash
      mytool)   install_mytool "$REQUESTED_MYTOOL_VERSION" ;;
```

---

## Step 3 — lib/cli.sh 수정

### 3-1. usage Modules 섹션에 설명 추가

```bash
# lib/cli.sh — print_usage() 내부 Modules 섹션
  gdb           GDB + valgrind + strace 설치
  fzf           fzf fuzzy finder 설치          # ← 추가
  utils         htop, tmux, neovim, build-essential 한 번에 설치
```

### 3-2. 새 CLI 옵션이 필요한 경우

버전 선택 등 별도 인자가 필요하다면 `parse_args()` 에 추가한다.

```bash
# lib/cli.sh — parse_args() while 루프 내부
      --fzf-version)
        REQUESTED_FZF_VERSION="${2:?'--fzf-version 뒤에 버전이 필요합니다'}"
        shift 2
        ;;
```

그리고 함수 끝의 `export` 줄에도 추가한다.

```bash
export REQUESTED_FZF_VERSION
```

단순 설치 도구라면 3-2는 생략해도 된다.

---

## Step 4 — 프로파일에 추가 (선택)

### 기존 프로파일에 추가

새 도구를 기존 프로파일에 포함시키고 싶다면 해당 파일에 추가한다.

```bash
# profiles/dev.sh
profile_dev() {
  # ...
  install_gdb
  install_fzf    # ← 추가
  install_utils
  # ...
}
```

### 새 프로파일 생성

새 프로파일 파일을 만들고:

```bash
# profiles/myprofile.sh
profile_myprofile() {
  log_step "Profile: myprofile"

  install_git
  install_zsh
  install_fzf
  # ...

  log_info "Profile myprofile 완료"
}
```

`main.sh` 에 source + dispatch를 추가한다.

```bash
# main.sh — 프로파일 로드 섹션
source "$BASE_DIR/profiles/myprofile.sh"    # ← source 추가

# main.sh — profile) case 블록
      robot)       profile_robot ;;
      myprofile)   profile_myprofile ;;     # ← dispatch 추가
```

---

## Step 5 — 문서 업데이트

### 5-1. docs/modules.md 수정 (필수)

모듈 목록 표에 한 줄 추가한다.

```markdown
<!-- docs/modules.md — 개발 도구 표 -->
| `gdb`     | `--module gdb`     | apt | valgrind + strace + ltrace 포함 |
| `fzf`     | `--module fzf`     | apt | fuzzy finder                   |  ← 추가
| `utils`   | `--module utils`   | ... | ...                             |
```

### 5-2. README.md 수정 (프로파일에 추가한 경우)

프로파일 표에 포함된 모듈 목록이 바뀌었다면 README.md 의 프로파일 표도 업데이트한다.

```markdown
<!-- README.md — 프로파일 표 -->
| `dev` | git, zsh, ohmyzsh, cmake, gdb, fzf, utils, uv, docker, vscode, chrome, obsidian |
```

새 프로파일을 만들었다면 프로파일 표에 행을 추가한다.

```markdown
| `myprofile` | git, zsh, fzf, ... |
```

---

## GPU 버전 추가 (CUDA / cuDNN / Driver)

새 버전 추가는 코드 수정 없이 `config/compatibility.conf` 만 수정하면 된다.

```bash
# 예: Ubuntu 24.04에 CUDA 12.8 추가

SUPPORTED_CUDA_ubuntu2404=("12.4" "12.6" "12.8")   # 목록에 추가

SUPPORTED_CUDNN_FOR_CUDA_12_8=("9")
DEFAULT_CUDNN_FOR_CUDA_12_8="9"

MIN_DRIVER_FOR_CUDA_12_8="570"
```

cuDNN full version 매핑이 필요하면 `modules/gpu/cudnn.sh` 의
`_resolve_cudnn_full_version()` 에도 한 줄 추가한다.

```bash
case "${cudnn_major}-${cuda_major}" in
  "9-12") echo "9.10.1.4" ;;
  "8-11") echo "8.9.7.29" ;;
  "9-12") echo "9.x.x.x" ;;    # ← 실제 릴리스 버전으로 업데이트
  *)
    echo "${cudnn_major}.0.0.0"
    ;;
esac
```

그리고 `docs/gpu-stack.md` 의 버전 매트릭스 표도 업데이트한다.

---

## 체크리스트

새 모듈을 추가한 뒤 아래 항목을 확인한다.

```bash
# 1. 문법 오류 없는지 확인
bash -n modules/common/<name>.sh

# 2. dry-run 으로 동작 확인
./main.sh --module <name> --dry-run

# 3. 실제 설치 후 status 확인
./main.sh --module <name>
./main.sh --status
```

| 항목 | 확인 |
|------|------|
| `bash -n` 문법 오류 없음 | ☐ |
| 이미 설치된 상태에서 재실행해도 오류 없음 (idempotent) | ☐ |
| `--dry-run` 시 실제 설치 없이 계획만 출력 | ☐ |
| `--yes` 시 confirm 없이 자동 진행 | ☐ |
| `--status` 에 해당 도구 상태 출력 | ☐ |
| `state/install-state.log` 에 기록됨 | ☐ |
| `docs/modules.md` 업데이트 | ☐ |
| `README.md` 프로파일 표 업데이트 (해당되는 경우) | ☐ |