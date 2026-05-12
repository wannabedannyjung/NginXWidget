# NginxWidget

Windows 환경에서 로컬 Nginx 인스턴스를 제어하는 가벼운 WPF 위젯입니다. 시작 / 중지 / 리로드 / 재시작 / 설정 검사를 항상-최상위로 떠 있는 작은 패널에서 바로 수행합니다.

> 언어: [English](README.md) · **한국어**(이 파일)

[![최신 빌드 다운로드](https://img.shields.io/badge/download-latest-blue)](https://github.com/wannabedannyjung/NginXWidget/releases/latest/download/NginxWidget.exe)

## 실행 화면

| 풀 모드 | 컴팩트(위젯) 모드 |
| --- | --- |
| ![Full mode](docs/images/full.png) | ![Compact mode](docs/images/compact.png) |

## 주요 기능

- **Nginx 직접 제어** — Start, Stop, Reload, Restart, Check Config 버튼. 각각 `nginx -c`, `-s reload`, `-t`, 그리고 "hard-reset(프로세스 강제 종료 후 새 설정으로 재기동)"에 매핑됩니다.
- **실시간 상태 표시** — 2초마다 `nginx.exe` 프로세스를 폴링하여 running/stopped와 프로세스 개수를 표시합니다.
- **컬러 로그** — `OK / INFO / WARN / FAIL / STEP / SKIP` 레벨을 가진 인앱 로그(원본 `run.bat`의 색상 레벨을 그대로 매핑).
- **컴팩트 위젯 모드** — 캡션을 더블클릭하면 아이콘 전용 위젯으로 축소됩니다(Start/Stop/Restart 아이콘 + 상태만 표시). 한 번 더 더블클릭하면 원상 복귀. 타이틀과 버전 텍스트는 양쪽 모드에서 항상 보여서 시각적 일관성을 유지합니다.
- **Always-on-top + frameless** — 기본적으로 화면 우상단에 고정되며, 캡션을 드래그하여 이동 가능.
- **단일 파일 self-contained exe** — `NginxWidget.exe` 한 파일(~68 MB, .NET 8, win-x64)로 배포. 런타임 설치 불필요.
- **`run.bat` 임베디드 리소스** — 첫 실행 시 exe 옆에 `run.bat`이 없으면, 임베드된 사본을 자동으로 추출하여 기존 CLI 메뉴를 그대로 사용할 수 있게 합니다.

## 다운로드

- **최신 릴리스 직접 다운로드**: <https://github.com/wannabedannyjung/NginXWidget/releases/latest/download/NginxWidget.exe>
- **모든 릴리스 보기**: <https://github.com/wannabedannyjung/NginXWidget/releases>

`NginxWidget.exe`를 Nginx 홈 폴더(또는 원하는 위치)에 두고 실행하면 됩니다.

## 설정

Nginx 경로는 `nginx-widget/MainWindow.xaml.cs`에 하드코딩되어 있습니다:

```csharp
private const string NginxHome = @"C:\Project\nginx-1.30.0";
private static readonly string NginxExe  = Path.Combine(NginxHome, "nginx.exe");
private static readonly string NginxConf = Path.Combine(NginxHome, "conf", "nginx.conf");
```

다른 경로를 사용한다면 위 상수만 수정하고 다시 빌드하세요.

## 소스 빌드

요구사항: Windows + .NET SDK 8.0 이상.

```bat
cd nginx-widget
build.bat
```

`build.bat` 동작:

1. `publish/` 폴더 클린업.
2. `dotnet publish` 수행 — `PublishSingleFile=true`, `--self-contained true`, `-r win-x64`, 압축 활성화.
3. 결과 exe를 다음 위치로 복사:
   - `C:\Project\nginx-1.30.0\NginxWidget.exe` (배포 대상 — 실행 중인 위젯은 먼저 종료)
   - `C:\Project\NginxWidget\NginxWidget.exe` (프로젝트 루트)

산출물: `nginx-widget/publish/NginxWidget.exe` (~68 MB 단일 파일 self-contained).

## `run.bat` 임베드 동작 방식

- `nginx-widget/NginxWidget.csproj`에서 `..\run.bat`을 `<EmbeddedResource>`로 포함하고 `LogicalName=run.bat`으로 지정.
- 실행 시 `App.OnStartup`에서 `EnsureRunBat()` 호출. exe 같은 폴더(`AppContext.BaseDirectory\run.bat`)에 파일이 없으면 `Assembly.GetManifestResourceStream("run.bat")`로 리소스를 읽어 디스크에 씁니다. 실패해도 조용히 무시 (시작을 절대 차단하지 않음).

## 컴팩트 모드 내부 구현

캡션을 더블클릭하면 `MainWindow.xaml.cs`의 `ToggleCompactMode()`가 호출됩니다:

- `ReloadBtn`, `CheckBtn`, `LogBorder`, `FooterBorder`를 `Collapsed` 처리.
- 표시 중인 액션 버튼을 아이콘 전용 라벨(▶ / ■ / ⟲)로 교체하고 패딩을 축소.
- 로그 행 높이를 0으로(`LogRow.Height = 0`) 만들고 `SizeToContent = WidthAndHeight`로 전환.
- 위젯의 우측 가장자리 위치를 고정한 채로 좌측이 줄어들도록 `Left`를 재계산.

복귀 시에는 위 모든 단계를 되돌리고 저장해둔 width / height / 위치로 되돌아갑니다.

`ResizeMode`는 양쪽 모드 모두 `NoResize`로 고정 — WPF가 `CanResizeWithGrip`에서 그리는 1px 리사이즈 보더(캡션 위에 희미한 흰 선처럼 보이던 문제)를 제거합니다.

## 프로젝트 구조

```
NginxWidget/
├── NginxWidget.exe          # 사전 빌드된 단일 파일 바이너리 (Release로도 배포)
├── run.bat                  # 빌드 시 exe 내부에 임베드되는 원본
├── nginx-widget/            # WPF 프로젝트 소스 (.NET 8)
│   ├── App.xaml / .cs       # OnStartup → 누락 시 임베드된 run.bat 추출
│   ├── MainWindow.xaml / .cs
│   ├── NginxWidget.csproj
│   ├── build.bat
│   └── app.ico
└── docs/
    ├── images/              # README 스크린샷
    ├── capture.ps1          # 스크린샷 캡처 헬퍼
    └── toggle.ps1           # 컴팩트 모드 토글 헬퍼 (더블클릭 자동화)
```

## 라이선스

별도 라이선스 파일은 포함되어 있지 않습니다. 별도 명시가 없는 한 모든 권리는 작성자에게 있습니다.
