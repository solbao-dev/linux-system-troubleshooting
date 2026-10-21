# 첫 실습: 두 터미널로 같은 Linux에 접속하기

## 준비 완료 상태

- 작업 파일: 로컬 프로젝트 폴더
- Docker Desktop 4.96.0, 실행 엔진 29.9.1
- 컨테이너 이름: `b4-2-lab`
- Linux 계정: `learner` (관리자가 아닌 일반 사용자)
- Windows 작업 폴더는 컨테이너의 `/work`와 연결되어 있다.
- 실행 파일과 필수 환경변수 파일 준비 완료. 아직 장애 실험은 실행하지 않았다.

## 1. VS Code에서 폴더 열기

VS Code(Visual Studio Code, 파일 편집기)를 실행하고 메뉴의 File → Open Folder(파일 → 폴더 열기)에서 바탕화면의 `4-2`를 선택한다.

Terminal → New Terminal(터미널 → 새 터미널)을 누르면 아래쪽에 명령어 창이 열린다. 터미널 오른쪽 위의 분할 아이콘(Split Terminal)으로 하나 더 연다. 왼쪽을 A, 오른쪽을 B로 부른다.

## 2. A와 B에서 각각 같은 명령 입력

처음 열리는 PowerShell은 Windows의 셸(명령을 해석하는 프로그램)이다. 아래 명령으로 실행 중인 Linux 컨테이너 안에 접속한다.

```powershell
& 'C:\Program Files\Docker\Docker\resources\bin\docker.exe' exec -it b4-2-lab bash
```

- `&`: PowerShell에서 따옴표로 감싼 실행 파일 경로를 실행하는 연산자.
- `docker.exe`: Docker 명령 프로그램. 전체 경로를 써서 명령을 찾지 못하는 문제를 피한다.
- `exec`: 이미 실행 중인 컨테이너 안에서 새 명령을 실행한다.
- `-i`: interactive, 키보드 입력을 전달한다.
- `-t`: terminal, 대화형 터미널을 할당한다.
- `b4-2-lab`: 같은 컨테이너의 이름이다.
- `bash`: Bourne Again SHell. Linux 명령을 해석할 셸이다.

두 창 모두 `learner@...:/work$`와 비슷한 프롬프트가 표시된다. 프롬프트(prompt)는 다음 명령을 입력할 수 있다는 표시다. A와 B는 같은 컨테이너에 접속하지만 각각 독립된 셸이다.

## 3. 각 창에서 환경변수 불러오기

아래부터는 Windows PowerShell이 아니라 접속한 Linux Bash에서 실행한다.

```bash
source /work/.runtime/agent-home/agent.env
whoami
pwd
```

- `source`: 파일에 적힌 설정을 현재 셸에 적용한다. 두 창에 각각 적용해야 한다.
- `agent.env`: 실행 파일 위치·작업 경로·포트 등이 적힌 환경변수 설정 파일.
- `whoami`: who am I. 현재 사용자 이름을 출력한다. 예상 결과는 `learner`다.
- `pwd`: print working directory. 현재 작업 디렉터리를 출력한다. 예상 결과는 `/work`다.
- 디렉터리(directory): 폴더와 같은 뜻이다.

여기까지는 앱을 실행하지 않았다. 두 창에 연결하고 설정을 적용한 것뿐이다. 다음 단계에서 A에서만 앱을 실행하고 B에서 그 실행을 관찰한다.

## 다음 날 다시 시작할 때

1. Windows 시작 메뉴에서 Docker Desktop을 실행한다.
2. 엔진이 준비되면 PowerShell에서 아래 명령을 실행한다.

```powershell
& 'C:\Program Files\Docker\Docker\resources\bin\docker.exe' start b4-2-lab
```

`start`는 이미 만든 컨테이너를 켠다. `run`은 새 컨테이너를 만드는 명령이므로 반복하지 않는다. 그다음 두 터미널에서 위의 `exec -it`와 `source`를 실행한다.
