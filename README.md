# Linux 시스템 장애 분석

`agent-leak-app`을 격리된 Linux 컨테이너에서 실행하며 **OOM Crash(Out Of Memory, 메모리 부족)**, **CPU Latency(Central Processing Unit 지연)**, **Deadlock(교착상태)** 을 직접 관찰한 실습이다.

앱 로그와 Linux 프로세스 관찰 결과를 함께 기록했다. 원본 증거는 `evidence/`, 장애별 분석은 `reports/`에 보관했다.

## 실습 결과 요약

| 장애 | Before | 변경한 값 | After | 판정 |
|---|---|---|---|---|
| OOM Crash | `MEMORY_LIMIT=250`에서 Heap 증가 후 `MemoryGuard` 자체 종료 | `250 → 500` | 500 MB 도달 후 캐시 정리, 작업 계속 | 보호 종료 회피 확인 |
| CPU Latency | `CPU_MAX_OCCUPY=40`에서 내부 부하 40.00% 후 cooldown | `40 → 80` | 내부 부하 53.99%에서 임계값 위반 후 종료 | 임계값 위반 재현 |
| Deadlock | `MULTI_THREAD_ENABLE=true`에서 두 스레드가 서로 대기 | `true → false` | `[Scheduler] All tasks completed.` | 순환 대기 해소 |

## 실행 환경

- 운영체제: Windows + Docker Desktop 4.96.0
- Docker Engine: 29.9.1
- 컨테이너: `b4-2-lab`, Ubuntu Linux
- 실행 계정: 일반 사용자 `learner` (uid 1001)
- 셸: Bash, CPU: x86_64/amd64
- 앱 포트: `15034`
- 작업 경로: 컨테이너 `/work` ↔ 로컬 프로젝트 폴더

원본 압축 파일은 `assignment/agent-app-leak.zip`, 실행 바이너리와 런타임 파일은 `.runtime/`에 보관한다.

## 환경변수

| 변수 | 실습 범위 | 의미 |
|---|---:|---|
| `MEMORY_LIMIT` | 50~512 | 앱의 메모리 제한(MB) |
| `CPU_MAX_OCCUPY` | 10~100 | 앱 내부 CPU 부하 임계값(%) |
| `MULTI_THREAD_ENABLE` | `true`/`false` | 멀티스레드 작업 사용 여부 |

비교마다 원인 변수 하나만 바꾼 이유는 결과의 변화가 어떤 설정 때문인지 분명하게 확인하기 위해서다. 예를 들어 OOM은 `MEMORY_LIMIT`만 `250 → 500`으로 바꾸고 `CPU_MAX_OCCUPY=40`, `MULTI_THREAD_ENABLE=false`는 유지했다. CPU는 `CPU_MAX_OCCUPY`만 `40 → 80`으로, Deadlock은 `MULTI_THREAD_ENABLE`만 `true → false`로 바꿨다. 각 폴더의 `key-evidence.txt`에서 실제 설정값을 확인할 수 있다.

## 실행 방법

```powershell
& 'C:\Program Files\Docker\Docker\resources\bin\docker.exe' exec -it b4-2-lab bash
```

컨테이너 안에서 공통 환경을 적용한다.

```bash
source /work/.runtime/agent-home/agent.env
echo "$AGENT_BINARY"
```

`source`는 환경변수 파일을 현재 Bash 세션에 적용하는 명령이다. 새 터미널에서는 다시 실행해야 한다.

| 터미널 | 역할 |
|---|---|
| A | 앱 실행과 `application.log` 확인 |
| B | `ps`, `pgrep`, `monitor.sh`로 PID(Process ID, 프로세스 식별 번호) 관찰 |

최종 증거는 `scripts/run_experiment.sh`가 이 흐름을 자동으로 기록했다. 파일별 설명은 [`evidence/README.md`](evidence/README.md)에 있다.

## 장애별 관찰 결과

### OOM Crash

Before(`MEMORY_LIMIT=250`)에서는 Heap이 25 MB씩 증가해 다음 로그와 함께 종료됐다.

```text
Memory limit exceeded (250MB >= 250MB)
Self-terminating process
```

After(`MEMORY_LIMIT=500`)에서는 500 MB 도달 후 `Memory Cache Flushed`와 `MEMORY RECOVERED`를 기록하고, 앱 내부 Heap 사용량이 25 MB로 감소한 뒤 작업을 계속했다. 이는 캐시 정리로 Heap 메모리가 회수된 앱 내부 동작이며, 이 로그만으로 Linux RSS가 같은 크기로 감소했다고 단정하지 않는다. Linux 커널 OOM Killer가 아니라 앱 내부 `MemoryGuard` 보호 동작이며, 메모리 누수 자체를 수정한 것은 아니다. [상세 보고서](reports/01-oom-crash.md)

### CPU Latency

Before는 `CPU_MAX_OCCUPY=40`, After는 `80`이다. After 앱 로그에 다음이 기록됐다.

```text
Current Load: 53.99%
CPU Threshold Violated!
```

`monitor.log`의 Linux `%CPU`는 약 1~2%였으므로 앱 내부 `Current Load`와 운영체제 측정값은 별도 지표로 기록했다. [상세 보고서](reports/02-cpu-latency.md)

### Deadlock

Before(`MULTI_THREAD_ENABLE=true`)에서는 Worker-Thread-1이 `Shared_Memory_A`를 가진 채 `Socket_Pool_B`를 기다리고, Worker-Thread-2가 반대로 대기했다. 두 로그가 `WAITING`과 `BLOCKED`에서 멈춰 순환 대기를 보여준다.

After(`false`)에서는 다음 완료 로그를 확인했다.

```text
[Scheduler] All tasks completed.
```

[상세 보고서](reports/03-deadlock.md)



## 프로젝트 구조

```text
.
├── docs/                    # 용어·요구사항·분할 터미널 안내
│   ├── glossary.md
│   ├── requirements.md
│   └── split-terminal.md
├── scripts/
│   ├── setup.sh             # 실행 환경 준비
│   ├── monitor.sh           # PID CPU·메모리 기록
│   └── run_experiment.sh    # 실험과 증거 수집
├── evidence/
│   ├── oom-before/          # application.log·key-evidence.txt·monitor.log
│   ├── oom-after/
│   ├── cpu-before/
│   ├── cpu-after/
│   ├── deadlock-before/
│   ├── deadlock-after/
│   └── README.md            # 증거 파일 읽는 법
├── reports/                 # 장애별 분석 보고서 3건
├── Dockerfile
├── .gitignore
└── README.md
```


## 참고 자료

- [전문 용어 모음](docs/glossary.md)
- [증거 파일 읽는 법](evidence/README.md)
