# ubuntu-setup

Ubuntu 20.04 / 22.04 / 24.04 개발 환경 자동 설치 스크립트.

개발 기본 도구부터 GPU 스택(NVIDIA Driver / CUDA / cuDNN), ROS2, Docker까지
프로파일 또는 모듈 단위로 선택해서 설치할 수 있다.

---

## 빠른 시작


```bash
chmod +x main.sh

# 지원 버전 확인
./main.sh --list-supported

# 현재 설치 상태 확인
./main.sh --status

# 개발 기본 환경
./main.sh --profile dev

# AI 풀 스택
./main.sh --profile ai-full --driver-version 560 --cuda-version 12.4 --cudnn-version 9

# 로보틱스 환경
./main.sh --profile robot

# 실제 설치 없이 계획만 확인
./main.sh --profile ai-full --driver-version 560 --cuda-version 12.4 --cudnn-version 9 --dry-run
```

→ 자세한 내용: **[docs/getting-started.md](docs/getting-started.md)**

---

## 프로파일

| Profile | 포함 모듈 |
|---------|----------|
| `dev` | git, zsh, ohmyzsh, cmake, gdb, utils, uv, docker, vscode, chrome, obsidian |
| `ai-minimal` | dev + nvidia-driver |
| `ai-full` | dev + nvidia-driver + cuda + cudnn |
| `robot` | dev + ros2 |

---

## 문서

| 문서 | 내용 |
|------|------|
| [docs/getting-started.md](docs/getting-started.md) | 빠른 시작, CLI 옵션 전체, 모듈 단독 설치 |
| [docs/modules.md](docs/modules.md) | 전체 모듈 목록, 설치 방식, 상세 설명 |
| [docs/gpu-stack.md](docs/gpu-stack.md) | GPU 버전 매트릭스, PyTorch 관계, 구버전 CUDA 대응 |
| [docs/ros2.md](docs/ros2.md) | ROS2 distro 매핑, 설치 타입, 환경 설정 |
| [docs/adding-module.md](docs/adding-module.md) | 새 모듈/버전 추가 방법, 체크리스트 |

---

## 프로젝트 구조

```
ubuntu-setup/
├── main.sh                     # 진입점 (여기만 직접 실행)
├── config/
│   └── compatibility.conf      # 지원 버전 + 호환성 매트릭스 (버전 추가 시 여기만 수정)
├── lib/                        # 공용 함수, OS 감지, CLI 파싱, 검증
├── modules/
│   ├── common/                 # OS 무관 공통 모듈
│   │   └── TEMPLATE.sh         # 새 모듈 작성용 템플릿
│   ├── gpu/                    # NVIDIA Driver / CUDA / cuDNN
│   └── ros2/                   # ROS2
├── profiles/                   # 모듈 조합 (dev, ai-full, robot...)
├── docs/                       # 상세 문서
└── state/
    └── install-state.log       # 설치 기록 (자동 생성)
```

---

## 설계 원칙

- `main.sh` 만 직접 실행한다. 나머지 `.sh` 는 함수 라이브러리로 `source` 된다.
- 지원 버전·호환성 정보는 코드가 아닌 `config/compatibility.conf` 에서 관리한다.
- 새 모듈 추가는 `modules/common/TEMPLATE.sh` 를 복사해서 시작한다.
- 같은 스크립트를 두 번 실행해도 안전하다 (idempotent).