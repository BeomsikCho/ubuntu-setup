# Getting Started

## 요구사항

- Ubuntu 20.04 / 22.04 / 24.04 (x86_64)
- sudo 권한
- curl 또는 wget

---

## 설치

```bash
git clone https://github.com/<your-repo>/ubuntu-setup.git
cd ubuntu-setup
chmod +x main.sh
```

---

## 빠른 시작

```bash
# 지원 버전 확인
./main.sh --list-supported

# 현재 설치 상태 확인
./main.sh --status

# 개발 기본 환경 (git, zsh, cmake, docker, vscode 등)
./main.sh --profile dev

# AI 풀 스택 (dev + NVIDIA Driver + CUDA + cuDNN)
./main.sh --profile ai-full --driver-version 560 --cuda-version 12.4 --cudnn-version 9

# 로보틱스 환경 (dev + ROS2)
./main.sh --profile robot

# 실제 설치 없이 계획만 확인
./main.sh --profile ai-full --driver-version 560 --cuda-version 12.4 --cudnn-version 9 --dry-run
```

---

## CLI 옵션

```
./main.sh --profile <n> [options]
./main.sh --module  <n> [options]
./main.sh --list-supported
./main.sh --status
```

### 공통 플래그

| 옵션 | 설명 |
|------|------|
| `--yes`, `-y` | 모든 확인 질문에 자동으로 yes |
| `--dry-run` | 실제 설치 없이 수행 계획만 출력 |
| `--list-supported` | OS별 지원 버전 목록 출력 |
| `--status` | 현재 설치된 도구 버전 전체 출력 |

### GPU 옵션

| 옵션 | 설명 | 미지정 시 |
|------|------|----------|
| `--driver-version <ver>` | NVIDIA Driver 버전 | OS별 기본값 사용 |
| `--cuda-version <ver>` | CUDA Toolkit 버전 | OS별 기본값 사용 |
| `--cudnn-version <ver>` | cuDNN 버전 | CUDA 버전별 기본값 사용 |

### ROS2 옵션

| 옵션 | 설명 | 기본값 |
|------|------|--------|
| `--ros2-install-type <type>` | `desktop` 또는 `base` | `desktop` |

---

## 모듈 단독 설치

프로파일 없이 특정 도구만 설치할 수 있다.

```bash
# 개발 도구
./main.sh --module git
./main.sh --module zsh
./main.sh --module ohmyzsh
./main.sh --module cmake
./main.sh --module gdb
./main.sh --module utils        # htop + tmux + neovim + build-essential
./main.sh --module htop         # utils 내 항목 단독 설치도 가능
./main.sh --module tmux
./main.sh --module neovim
./main.sh --module uv
./main.sh --module docker
./main.sh --module vscode
./main.sh --module chrome
./main.sh --module obsidian

# GPU 스택
./main.sh --module nvidia --driver-version 560
./main.sh --module cuda   --cuda-version 12.4
./main.sh --module cudnn  --cudnn-version 9 --cuda-version 12.4

# ROS2
./main.sh --module ros2
./main.sh --module ros2 --ros2-install-type base
```

---

## GPU 스택 권장 설치 순서

`ai-full` 프로파일은 한 번에 전부 설치하지만, 엄밀히는 아래 순서가 안전하다.

```
1. nvidia-driver 설치
2. 재부팅
3. cuda 설치
4. cudnn 설치
5. source ~/.bashrc 또는 재로그인
```

> 재부팅 없이 CUDA를 설치해도 패키지 설치 자체는 성공하지만,
> `nvcc`, `nvidia-smi` 가 정상 동작하려면 재부팅이 필요하다.