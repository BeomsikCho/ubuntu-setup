# 모듈 목록

모든 모듈은 `./main.sh --module <n>` 으로 단독 설치할 수 있다.

---

## 개발 도구

| 모듈 | 명령 | 설치 방식 | 비고 |
|------|------|----------|------|
| `git` | `--module git` | apt | git-lfs, 기본 alias 포함 |
| `zsh` | `--module zsh` | apt | 기본 셸 변경 포함 |
| `ohmyzsh` | `--module ohmyzsh` | 공식 installer script | powerlevel10k + zsh-autosuggestions + zsh-syntax-highlighting |
| `vscode` | `--module vscode` | Microsoft 공식 apt repo | — |
| `chrome` | `--module chrome` | 공식 .deb 직접 다운로드 | — |
| `obsidian` | `--module obsidian` | GitHub Releases 최신 .deb | 버전 자동 감지 |
| `docker` | `--module docker` | Docker 공식 apt repo | docker-compose-plugin 포함, GPU 감지 시 NVIDIA Container Toolkit 자동 제안 |
| `uv` | `--module uv` | 공식 installer script (curl) | `~/.cargo/bin` 또는 `~/.local/bin` 에 설치 |
| `cmake` | `--module cmake` | Kitware 공식 apt repo | ubuntu repo 버전이 낡아서 별도 repo 사용 |
| `gdb` | `--module gdb` | apt | valgrind + strace + ltrace 포함 |

---

## 시스템 유틸리티 (`utils`)

`--module utils` 로 아래 4개를 한 번에 설치한다.
각 항목은 단독으로도 설치할 수 있다.

| 모듈 | 명령 | 설치 방식 | 비고 |
|------|------|----------|------|
| `build-essential` | (`utils` 내 포함) | apt | pkg-config 포함 |
| `htop` | `--module htop` | apt | — |
| `tmux` | `--module tmux` | apt | — |
| `neovim` | `--module neovim` | GitHub Releases 최신 .deb | ubuntu repo 버전이 낡아서 직접 다운로드, 실패 시 repo fallback |

---

## GPU 스택

버전을 지정하지 않으면 OS별 기본 추천값이 사용된다.
지원 버전 전체 목록은 [gpu-stack.md](./gpu-stack.md) 참고.

| 모듈 | 명령 예시 | 설치 방식 |
|------|----------|----------|
| `nvidia` | `--module nvidia --driver-version 560` | apt (`nvidia-driver-<ver>`) |
| `cuda` | `--module cuda --cuda-version 12.4` | NVIDIA 공식 keyring apt repo |
| `cudnn` | `--module cudnn --cudnn-version 9 --cuda-version 12.4` | apt 우선, 실패 시 local .deb fallback |

---

## ROS2

distro는 Ubuntu 버전으로 자동 결정된다. 자세한 내용은 [ros2.md](./ros2.md) 참고.

| 모듈 | 명령 예시 | 비고 |
|------|----------|------|
| `ros2` | `--module ros2` | desktop 설치 (기본) |
| `ros2` | `--module ros2 --ros2-install-type base` | headless 서버용 |

---

## oh-my-zsh 상세

설치 시 아래 항목이 자동으로 구성된다.

**테마**: powerlevel10k

**플러그인**:
```
plugins=(
    git
    zsh-syntax-highlighting
    zsh-autosuggestions
)
```

터미널 재시작 후 powerlevel10k 설정 마법사가 자동으로 실행된다.
폰트는 [MesloLGS NF](https://github.com/romkatv/powerlevel10k#meslo-nerd-font-patched-for-powerlevel10k) 설치를 권장한다.

---

## Docker 상세

설치 내용:
- `docker-ce`, `docker-ce-cli`, `containerd.io`
- `docker-buildx-plugin`, `docker-compose-plugin`
- 현재 유저를 `docker` 그룹에 추가 (sudo 없이 사용 가능)

NVIDIA GPU가 감지되면 NVIDIA Container Toolkit 설치를 자동으로 제안한다.
설치하면 Docker 컨테이너 안에서 GPU를 사용할 수 있다.

```bash
# GPU 컨테이너 실행 예시
docker run --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi
```

> docker 그룹 적용을 위해 재로그인이 필요하다.
> 또는 현재 세션에서 즉시 적용: `newgrp docker`