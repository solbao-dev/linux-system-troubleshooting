# 증거 파일 읽는 법

최종 보고서는 이 폴더의 실제 실험 결과를 사용한다. 각 장애는 `before`와 `after` 폴더로 비교한다.

```text
evidence/
├── oom-before/
├── oom-after/
├── cpu-before/
├── cpu-after/
├── deadlock-before/
└── deadlock-after/
```

각 실험 폴더에는 평가에 필요한 핵심 파일 세 개만 둔다.

1. `application.log`: 애플리케이션이 기록한 장애 현상과 종료 이유
2. `key-evidence.txt`: 설정값과 핵심 로그 줄을 짧게 모은 요약본
3. `monitor.log`: `monitor.sh`가 기록한 Linux 프로세스 상태, 메모리, CPU, 생존 여부

실행 파일과 환경 파일은 프로젝트 루트의 `.runtime/agent-home/`에 보관한다. 최종 판단은 장애별 여섯 폴더의 로그를 기준으로 한다.

애플리케이션의 `Current Load`는 앱 내부 계산값이고, `monitor.log`의 `%CPU`는 Linux가 측정한 실제 CPU 사용률이다. 두 값은 같은 측정값으로 해석하지 않는다.
