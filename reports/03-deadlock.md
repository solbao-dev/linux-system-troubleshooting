# 03. Deadlock (교착상태)

## Description (실험 설명)

이 단락은 **스레드 사용 여부를 바꾸어 무엇을 비교했는지** 설명한다.

`MULTI_THREAD_ENABLE`만 `true`에서 `false`로 바꾸어 스레드 간 자원 대기를 비교했다. Before와 After 모두 `MEMORY_LIMIT=500`, `CPU_MAX_OCCUPY=40`으로 실행해 메모리 제한과 CPU 설정을 동일하게 유지했다. 따라서 결과의 차이는 멀티스레드 설정 변화에 따른 것으로 해석했다.

## Evidence & Logs (증거와 로그)

이 단락은 **서로 기다리는 현상과 작업 완료를 어느 로그에서 확인했는지** 설명한다.

Before와 After의 핵심 증거를 양옆으로 비교한다. 링크를 클릭하면 해당 원본 로그를 열 수 있다.

| Before | After |
|---|---|
| [핵심 증거](../evidence/deadlock-before/key-evidence.txt) · [앱 로그](../evidence/deadlock-before/application.log) · [Linux 관찰](../evidence/deadlock-before/monitor.log) | [핵심 증거](../evidence/deadlock-after/key-evidence.txt) · [앱 로그](../evidence/deadlock-after/application.log) · [Linux 관찰](../evidence/deadlock-after/monitor.log) |
| `MULTI_THREAD_ENABLE=true`<br>`MEMORY_LIMIT=500`<br>`CPU_MAX_OCCUPY=40`<br><br>`LOCK ACQUIRED: [Shared_Memory_A]`<br>`LOCK ACQUIRED: [Socket_Pool_B]`<br>`WAITING for [Socket_Pool_B]... (Status: BLOCKED)`<br>`WAITING for [Shared_Memory_A]... (Status: BLOCKED)` | `MULTI_THREAD_ENABLE=false`<br>`MEMORY_LIMIT=500`<br>`CPU_MAX_OCCUPY=40`<br><br>`[Scheduler] All tasks completed.` |

Before 로그에서 `LOCK ACQUIRED`는 각 스레드가 자원 하나를 이미 확보했다는 뜻이다. 그 다음 Thread-1은 `WAITING for [Socket_Pool_B]`, Thread-2는 `WAITING for [Shared_Memory_A]`를 기록했다. 즉, Thread-1은 A를 가진 채 B를 기다리고, Thread-2는 B를 가진 채 A를 기다린다. 둘 다 이미 하나의 자원을 점유한 상태라서 그것을 놓지 않고 상대방의 자원을 기다리며, 이 순환 대기 때문에 작업이 `WAITING`과 `BLOCKED`에서 멈춘다. `monitor.log`의 CPU와 메모리가 낮고 안정적인 것도 계산 중이 아니라 대기 중이라는 사실과 맞는다. After에서는 `MULTI_THREAD_ENABLE=false`와 `[Scheduler] All tasks completed.`를 확인했다.

## Root Cause Analysis (원인 분석)

이 단락은 **작업이 왜 서로 멈추게 되었는지** 설명한다.

Before는 서로 자원을 보유한 채 상대 자원을 기다리는 순환 대기다. 이는 교착상태의 네 조건인 상호 배제, 점유 후 대기, 비선점, 순환 대기를 로그의 자원 이름과 함께 설명할 수 있다.

## Workaround & Verification (우회 방법과 확인)

이 단락은 **설정 변경 후 작업이 끝났는지 확인한 방법**을 설명한다.

`MULTI_THREAD_ENABLE=false`로 실행하면 작업이 동시에 자원을 점유하지 않아 순환 대기가 만들어지지 않고 모든 작업이 완료된다. 이것은 멀티스레드 실행을 끄는 **우회 방법**이다. 실제 서비스 코드의 근본 수정은 모든 스레드가 자원을 같은 순서로 확보하도록 **잠금 획득 순서(lock ordering)**를 통일하는 것이다. 예를 들어 항상 A를 먼저 잠그고 B를 나중에 잠그면, 한 스레드는 A를 가진 채 B를 기다리고 다른 스레드는 B를 가진 채 A를 기다리는 순환을 만들 수 없다.

## 쉽게 설명하면

원탁에 여러 철학자가 둘러앉아 식사하는 **식사하는 철학자 문제(Dining Philosophers Problem)**로 생각하면 쉽다. 포크는 철학자와 철학자 사이에 하나씩 놓여 있고, 각 철학자는 식사하려면 왼쪽 포크와 오른쪽 포크를 모두 가져야 한다. 모든 철학자가 동시에 왼쪽 포크를 먼저 집으면 각자 포크 하나만 가진 채 오른쪽 포크를 기다리게 된다. 포크가 없는 것이 아니라, 필요한 포크가 이미 옆 철학자의 손에 잡혀 있어서 아무도 식사를 시작하지 못하는 상황이다. 이것이 **자원 점유 후 대기**와 **순환 대기**다. 한 명씩 식사하게 하거나, 모든 철학자가 포크를 집는 순서를 일관되게 정하면 이 교착상태를 피할 수 있다. 개발자식으로는 **여러 스레드가 자원을 점유한 채 서로의 자원을 기다리는 순환 대기(Deadlock)**라고 말할 수 있다.
