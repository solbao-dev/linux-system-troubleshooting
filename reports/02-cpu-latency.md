# 02. CPU Latency (Central Processing Unit, 중앙처리장치)

## Description (실험 설명)

이 단락은 **CPU 조건을 어떻게 바꾸어 비교했는지** 설명한다.

`CPU_MAX_OCCUPY`만 40에서 80으로 바꾸고 앱 내부 부하 임계값의 반응을 비교했다. Before와 After 모두 `MEMORY_LIMIT=500`, `MULTI_THREAD_ENABLE=false`로 실행해 메모리 제한과 멀티스레드 여부를 동일하게 유지했다. 따라서 결과의 차이는 CPU 설정 변화에 따른 것으로 해석했다.

## Evidence & Logs (증거와 로그)

이 단락은 **앱 로그와 Linux 관찰 로그에서 어떤 결과를 확인했는지** 설명한다.

Before와 After의 핵심 증거를 양옆으로 비교한다. 링크를 클릭하면 해당 원본 로그를 열 수 있다.

| Before: CPU 기준 40% | After: CPU 기준 80% |
|---|---|
| [핵심 증거](../evidence/cpu-before/key-evidence.txt) · [앱 로그](../evidence/cpu-before/application.log) · [Linux 관찰](../evidence/cpu-before/monitor.log) | [핵심 증거](../evidence/cpu-after/key-evidence.txt) · [앱 로그](../evidence/cpu-after/application.log) · [Linux 관찰](../evidence/cpu-after/monitor.log) |
| `Current Load: 40.00%`<br>`Peak reached (40.00%). Starting cooldown...` | `Current Load: 53.99%`<br>`CPU Threshold Violated!`<br>`PROCESS_EXITED` |

Before에서는 앱 내부 CPU 부하가 설정된 임계값 40%에 도달했지만, cooldown 로직이 작동해 부하를 낮추고 실행을 계속했다. After에서는 `CPU_MAX_OCCUPY=80` 조건에서 앱 내부 부하가 53.99%까지 상승했고, `CPU Threshold Violated!`를 기록한 뒤 프로세스가 종료됐다. 두 실행의 `monitor.log`에서 Linux `%CPU`는 약 1~2% 수준이었으므로 앱 내부 `Current Load`와 Linux `%CPU`는 서로 다른 지표로 해석해야 한다.

## Root Cause Analysis (원인 분석)

이 단락은 **CPU 문제가 실제로 어떤 기준을 넘어서 발생했는지** 설명한다.

After에서 앱 내부 CPU 임계값 위반이 발생한 원인은 작업 부하가 앱의 보호 기준을 초과했기 때문이다. 이 앱은 내부 부하를 계산해 기준을 넘으면 보호 종료하고, Linux 관찰 도구는 운영체제가 측정한 실제 프로세스 CPU 사용률을 별도로 보여준다.

## Workaround & Verification (우회 방법과 확인)

이 단락은 **설정 변경 후 어떤 로그로 결과를 확인했는지** 설명한다.

40% 조건에서는 cooldown 로직이 작동해 실행이 계속됐고, 80% 조건에서는 임계값 위반 로그와 프로세스 종료를 재현했다. 결과를 확인할 때는 `key-evidence.txt`에서 설정과 핵심 문장을 먼저 보고, `application.log`의 `CPU Threshold Violated`와 `monitor.log`의 `PROCESS_EXITED`를 원본으로 확인한다.

## 쉽게 설명하면

앱 안에는 “부하가 이 기준을 넘으면 위험하다고 보고 조절하거나 멈추자”라는 안전 기준이 있다. 40% 조건에서는 기준에 도달하자 잠시 속도를 낮춰 계속 실행했고, 80% 조건에서는 앱 내부 부하가 53.99%까지 올라가 보호 종료됐다. Linux의 실제 CPU 사용률은 높지 않았으므로, 컴퓨터 전체가 과열된 것이 아니라 **앱 내부 부하 계산값이 보호 기준을 넘은 상황**이다. 개발자 언어로 정리하면 “앱 내부 CPU 임계값 초과로 보호 종료가 발생했다”고 말할 수 있다.
