# ROS2 설치 가이드

---

## Ubuntu 버전별 distro 매핑

distro는 Ubuntu 버전으로 자동 결정된다. 별도 지정 불필요.

| Ubuntu | ROS2 distro | 상태 |
|--------|------------|------|
| 20.04  | Galactic   | EOL — 설치 시 경고 출력, 계속 여부 확인 |
| 22.04  | Humble     | LTS ✅ (권장) |
| 24.04  | Jazzy      | LTS ✅ (권장) |

---

## 설치 타입

| 타입 | 명령 | 설명 |
|------|------|------|
| `desktop` | `--ros2-install-type desktop` (기본값) | rqt, rviz2, demos 포함. 일반 개발용 |
| `base` | `--ros2-install-type base` | 통신 라이브러리만. headless 서버/임베디드용 |

```bash
# desktop 설치 (기본)
./main.sh --module ros2

# base 설치 (headless 서버)
./main.sh --module ros2 --ros2-install-type base
```

---

## 설치 내용

`ros-<distro>-desktop` 또는 `ros-<distro>-base` 외에 아래 도구가 함께 설치된다.

- `python3-colcon-common-extensions` — 빌드 도구
- `python3-argcomplete` — 쉘 자동완성
- `ros-dev-tools` — rosdep, vcstool 등
- `rosdep` — 의존성 관리 도구 (초기화 포함)

---

## 환경 설정

설치 후 `~/.bashrc` 와 `~/.zshrc` 에 아래 줄이 자동으로 추가된다.

```bash
source /opt/ros/<distro>/setup.bash
source /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash
```

적용은 재로그인 또는 `source ~/.bashrc` 로 한다.

---

## 설치 후 확인

```bash
# ROS2 버전 확인
ros2 --version

# 토픽 목록 (데몬 없어도 동작 확인용)
ros2 topic list

# talker / listener 예제 (터미널 두 개)
ros2 run demo_nodes_cpp talker
ros2 run demo_nodes_cpp listener
```

---

## rosdep 사용

```bash
# 워크스페이스 의존성 일괄 설치
cd ~/ros2_ws
rosdep install --from-paths src --ignore-src -r -y
```

---

## 워크스페이스 생성 예시

```bash
mkdir -p ~/ros2_ws/src
cd ~/ros2_ws
colcon build
source install/setup.bash
```