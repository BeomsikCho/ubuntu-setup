# GPU 스택 가이드

NVIDIA Driver / CUDA Toolkit / cuDNN 설치 및 버전 관리에 대한 상세 내용.

---

## 지원 버전 매트릭스

버전을 지정하지 않으면 **굵게** 표시된 기본 추천값이 사용된다.

### NVIDIA Driver

| Ubuntu | 지원 버전 | 기본값 |
|--------|----------|--------|
| 20.04  | 535, 550 | **535** |
| 22.04  | 535, 550, 560 | **550** |
| 24.04  | 550, 560, 570 | **560** |

### CUDA Toolkit

| Ubuntu | 지원 버전 | 기본값 |
|--------|----------|--------|
| 20.04  | 11.8, 12.2 | **11.8** |
| 22.04  | 11.8, 12.2, 12.4 | **12.2** |
| 24.04  | 12.4, 12.6 | **12.4** |

### cuDNN

| CUDA | 지원 버전 | 기본값 |
|------|----------|--------|
| 11.8 | 8 | **8** |
| 12.2 | 8, 9 | **9** |
| 12.4 | 9 | **9** |
| 12.6 | 9 | **9** |

### Driver ↔ CUDA 최소 요구 버전

| CUDA | 최소 Driver |
|------|------------|
| 11.8 | 520 |
| 12.2 | 535 |
| 12.4 | 550 |
| 12.6 | 560 |

---

## 하위 호환성 (Backward Compatibility)

NVIDIA Driver는 자신보다 낮은 CUDA 버전을 모두 지원한다.

```
Driver 560 설치 → CUDA 11.8 ~ 12.6 전부 설치 가능  ✅
Driver 535 설치 → CUDA 12.6 설치 불가               ❌
```

따라서 **Driver는 가능한 한 최신 버전을 설치하는 것이 유리하다.**
구버전 CUDA를 써야 하는 경우에도 최신 Driver가 방해되지 않는다.

---

## nvidia-smi 의 CUDA Version 오해

`nvidia-smi` 출력 상단에 표시되는 `CUDA Version: 12.6` 은
**현재 설치된 CUDA Toolkit 버전이 아니다.**
이 Driver가 지원 가능한 **최대 CUDA 버전**을 의미한다.

```bash
nvidia-smi          # Driver 버전 + 지원 가능한 최대 CUDA 버전
nvcc --version      # 실제 설치된 CUDA Toolkit 버전
```

---

## PyTorch와 CUDA 버전 관계

PyTorch는 빌드 시점에 특정 CUDA 버전에 맞게 컴파일된다.
패키지 이름에 버전이 박혀 있다.

```
torch-2.4.0+cu124   ← CUDA 12.4용으로 컴파일된 PyTorch
torch-2.4.0+cu118   ← CUDA 11.8용으로 컴파일된 PyTorch
```

### 매칭 규칙

| 시스템 CUDA | PyTorch 빌드 | 결과 |
|------------|-------------|------|
| 12.4 | +cu124 | ✅ 정상 |
| 12.4 | +cu121 | ✅ 보통 동작 (12.x minor 차이는 호환) |
| 12.4 | +cu118 | ❌ major 버전 불일치 → GPU 인식 오류 |
| Driver만 있음, CUDA 없음 | +cu124 | ✅ PyTorch 내장 런타임 사용 |

> PyTorch는 CUDA Runtime Library를 자체 내장하고 있어서
> `nvcc` 나 시스템 CUDA Toolkit 없이 Driver만 있어도 GPU 연산이 가능하다.
> 시스템 CUDA Toolkit은 커스텀 CUDA 커널을 직접 작성할 때만 필요하다.

### PyTorch 설치 예시

```bash
# 시스템 CUDA 12.4에 맞는 PyTorch
pip install torch --index-url https://download.pytorch.org/whl/cu124

# 버전 확인
python -c "import torch; print(torch.version.cuda); print(torch.cuda.is_available())"
```

---

## Ubuntu 24.04에서 구버전 CUDA가 필요한 경우

Ubuntu 24.04 apt repo에는 CUDA 12.4 이상만 있다.
CUDA 11.8 같은 구버전이 필요하다면 아래 방법을 사용한다.

### 방법 1: Docker (권장)

Driver만 설치하고, 컨테이너 안에서 원하는 CUDA 버전을 사용한다.

```bash
# 로컬: Driver 560만 설치
# 컨테이너 안: CUDA 11.8 환경
docker run --gpus all nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04
```

### 방법 2: conda / pip 내장 CUDA

PyTorch나 TensorFlow를 conda로 설치하면 CUDA Runtime을 자체 포함한다.
시스템 CUDA Toolkit이 없어도 동작한다.

```bash
conda install pytorch torchvision torchaudio pytorch-cuda=11.8 -c pytorch -c nvidia
```

### 방법 3: runfile 직접 설치

패키지 관리자 외부에서 설치하므로 충돌 위험이 있다. 가급적 비권장.

```bash
wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda_11.8.0_520.61.05_linux.run
sudo sh cuda_11.8.0_520.61.05_linux.run --toolkit --silent --override
```

---

## 권장 설치 순서

```
1. ./main.sh --module nvidia --driver-version 560
2. 재부팅
3. ./main.sh --module cuda --cuda-version 12.4
4. ./main.sh --module cudnn --cudnn-version 9 --cuda-version 12.4
5. source ~/.bashrc
```

---

## 새 버전 추가 방법

`config/compatibility.conf` 만 수정하면 된다.

```bash
# 예: Ubuntu 24.04에 CUDA 12.8 추가
SUPPORTED_CUDA_ubuntu2404=("12.4" "12.6" "12.8")

SUPPORTED_CUDNN_FOR_CUDA_12_8=("9")
DEFAULT_CUDNN_FOR_CUDA_12_8="9"

MIN_DRIVER_FOR_CUDA_12_8="570"
```

cuDNN full version 매핑이 필요하면 `modules/gpu/cudnn.sh` 의
`_resolve_cudnn_full_version()` 에도 한 줄 추가한다.

자세한 내용: [adding-module.md](./adding-module.md#step-5--gpu-버전-추가-cudacudnndriver)