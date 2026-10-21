# 01. OOM Crash (Out Of Memory, 메모리 부족)

## Description (실험 설명)

이 단락은 **무엇을 비교한 실험인지** 설명한다.

`MEMORY_LIMIT`을 250 MB에서 500 MB로 바꾸고 메모리 증가 작업의 종료 양상을 비교했다. 250 MB는 앱의 보호 종료가 발생하는 조건이고, 500 MB는 한 번 캐시를 정리한 뒤 작업을 계속하는 조건이다.

## Evidence & Logs (증거와 로그)

이 단락은 **판단의 근거가 실제로 어느 파일에 있는지** 알려준다.

Before와 After의 핵심 증거를 양옆으로 비교한다. 링크를 클릭하면 해당 원본 로그를 열 수 있다.

| Before: 제한 250 MB | After: 제한 500 MB |
|---|---|
| [핵심 증거](../evidence/oom-before/key-evidence.txt) · [앱 로그](../evidence/oom-before/application.log) · [Linux 관찰](../evidence/oom-before/monitor.log) | [핵심 증거](../evidence/oom-after/key-evidence.txt) · [앱 로그](../evidence/oom-after/application.log) · [Linux 관찰](../evidence/oom-after/monitor.log) |
| `Current Heap: 250MB`<br>`Memory limit exceeded`<br>`Self-terminating process`<br>`PROCESS_EXITED` | `Current Heap: 500MB`<br>`Memory Cache Flushed`<br>`MEMORY RECOVERED`<br>`Current Heap: 25MB` |

Before 로그는 Heap이 25 MB씩 증가해 250 MB에 도달한 뒤 `Memory limit exceeded (250MB >= 250MB)`와 `Self-terminating process`를 기록했다. 따라서 Before는 메모리 제한에 도달한 후 PID(Process ID, 프로세스 식별 번호)가 종료되어 `PROCESS_EXITED`가 기록됐다. After 로그는 500 MB 도달 후 `Memory Cache Flushed. Process Stabilized.`와 `MEMORY RECOVERED (Cache Cleared)`를 기록하고, 바로 뒤에 Heap이 25 MB로 감소한다. 개발자 관점에서는 “일부 메모리를 비웠다”보다 **캐시 정리로 Heap 메모리가 회수되어 앱 내부 Heap 사용량이 초기 수준으로 감소했다**고 표현하는 것이 정확하다. 다만 이 로그만으로 운영체제의 RSS(Resident Set Size, 실제 상주 메모리)가 같은 크기로 줄었다고 단정하지는 않는다. After는 실험에서 정한 관찰 시간 동안 PID가 계속 살아 있었으며, 이는 영원히 실행된다는 뜻이 아니라 해당 관찰 구간 안에 종료되지 않았다는 뜻이다.

After 로그의 전체 흐름은 다음과 같다. 앱이 먼저 6단계 부팅 검사를 모두 통과하고(`All Boot Checks Passed!`), 안정성 테스트에서 Thread-A/B/C 작업을 완료한다(`All tasks completed.`). 그 다음 `MemoryWorker`가 25 MB부터 25 MB씩 Heap을 늘린다. 이 과정에서 `CpuWorker`도 함께 동작하며, CPU 내부 부하가 40%에 도달하면 `Starting cooldown`을 출력하고 잠시 낮춘다. CPU 쿨다운은 메모리 장애와 별개인 보호 동작이며, 메모리 증가는 계속되어 500 MB에 도달한다. 이후 `Starting cleanup` → `Memory Cache Flushed` → `MEMORY RECOVERED` → `Current Heap: 25MB` 순서로 메모리 정리가 확인된다.

## Root Cause Analysis (원인 분석)

이 단락은 **왜 문제가 발생했는지** 원인을 설명한다.

250 MB 조건에서는 앱의 메모리 보호 임계값과 현재 Heap이 같아져 안전 종료 경로가 실행됐다. 이는 Linux 커널의 OOM Killer가 컨테이너를 강제 종료한 증거가 아니라, 애플리케이션 내부 `MemoryGuard`가 스스로 종료한 사례다.

## Workaround & Verification (우회 방법과 확인)

이 단락은 **무엇을 바꿔 다시 실행했고, 문제가 줄었는지 어떻게 확인했는지** 설명한다.

`MEMORY_LIMIT=500`으로 완화하면 앱이 캐시를 비우고 작업을 계속한다. 따라서 관찰 범위 안에서 안정화는 확인했지만, 메모리 누수를 수정한 근본 해결은 아니다. 핵심 설정과 로그 줄은 `key-evidence.txt`, 자세한 원문은 `application.log`와 `monitor.log`에서 확인한다.

## 쉽게 설명하면

앱이 작업을 할 때는 잠깐 다시 사용할 데이터를 **임시 서랍(캐시)**에 보관한다. 이 서랍이 있는 메모리 공간이 **Heap(힙)**이다.

처음에는 Heap 사용량이 25 MB였고, 작업이 진행되면서 25 MB씩 늘어났다. 250 MB 설정에서는 사용할 수 있는 공간에 도달하자 앱이 안전을 위해 스스로 종료했다. 500 MB 설정에서는 Heap이 500 MB에 도달한 뒤 앱이 캐시를 비웠고, Heap 사용량이 다시 25 MB로 감소했다.

개발자 언어로 정리하면 **“캐시를 정리하여 Heap 메모리를 회수하고, 앱 내부 Heap 사용량이 초기 수준으로 감소했다”**고 말할 수 있다. 다만 이것은 쌓인 데이터를 정리한 우회 동작이며, 메모리가 계속 증가하는 원인 자체를 수정한 것은 아니다.

