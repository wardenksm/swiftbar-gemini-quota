# SwiftBar Gemini Quota

macOS 상단 메뉴 바에서 **Gemini 사용량(세션 한도 / 주간 한도 / 초기화 시간)**을 실시간으로 확인할 수 있는 [SwiftBar](https://github.com/swiftbar/SwiftBar) 플러그인입니다.

- 메뉴 바에 `G 24%` 형태로 표시되며 사용량에 따라 색상이 자동 변경됩니다.
  - 0% ~ 49%: 초록
  - 50% ~ 79%: 주황
  - 80% 이상: 빨강
- 클릭하면 현재 사용량, 주간 한도, 초기화 시간, 자동 갱신 주기 확인 및 수동 새로고침 / 재로그인이 가능합니다.

---

## 1. 사전 준비 (SwiftBar & Playwright 설치)

### 1) SwiftBar 설치

Homebrew가 있다면 터미널에서 바로 설치할 수 있습니다.

```bash
brew install --cask swiftbar
```

Homebrew를 쓰지 않는다면 [SwiftBar Releases](https://github.com/swiftbar/SwiftBar/releases)에서 `.zip`을 받아 응용 프로그램 폴더에 넣어주세요.

### 2) Playwright 및 Chromium 설치

사용량 페이지를 백그라운드에서 읽어오기 위해 Python `playwright`와 Chromium 브라우저가 필요합니다.

```bash
pip3 install playwright
python3 -m playwright install chromium
```

> **참고:** Apple Silicon 맥에서 `pip3` 실행 시 `externally-managed-environment` 오류가 난다면 가상환경(venv)을 쓰거나 `--break-system-packages` 옵션을 붙여 설치하세요. `install.sh`는 Playwright가 설치된 Python 경로를 자동으로 찾아 등록합니다.

---

## 2. 플러그인 설치 (한 번에 끝내기)

저장소를 다운로드(또는 클론)한 뒤 `install.sh`를 실행하면 파일 배치, 실행 권한 부여(`chmod +x`), `crontab` 자동 갱신 등록까지 한 번에 완료됩니다.

```bash
git clone https://github.com/wardenksm/swiftbar-gemini-quota.git
cd swiftbar-gemini-quota
chmod +x install.sh
./install.sh
```

실행 중 자동 갱신 주기를 고를 수 있습니다.

```text
  1) 5분마다 (기본값 · 배터리 권장)
  2) 1분마다 (빠른 반영 · 맥북 배터리 소모 주의)
  3) 자동 갱신 등록 안 함 (수동 갱신만 사용)
```

설치가 끝나면 **SwiftBar**를 실행하고 플러그인 폴더를 아래 경로로 지정하세요.

```text
~/Documents/SwiftBarPlugins
```

---

## 3. 최초 1회 로그인 (`--login`)

최초 1회만 크롬 창을 띄워 구글 로그인과 한도 페이지 주소를 저장해 두면, 이후에는 백그라운드(headless)로 자동 갱신됩니다.

터미널에서 아래 명령을 실행하거나, SwiftBar 메뉴 바의 `G ?%` → **데이터 없음 (클릭해서 로그인)**을 클릭하세요.

```bash
python3 ~/.fetch_gemini_quota.py --login
```

1. 새 크롬 창이 열리면 **구글 계정으로 로그인**합니다.
2. 평소 확인하던 **Gemini 사용량 한도 화면(팝업 또는 페이지)**을 화면에 띄웁니다. (`XX% 사용됨` 문구가 보이는 상태)
3. 터미널로 돌아와 **Enter** 키를 누르면 현재 주소와 사용량이 저장되고 완료됩니다.

---

## 4. 알아두기 & 주의사항

### 왜 수집기(`~/.fetch_gemini_quota.py`)를 홈 폴더(`~`)에 두나요?

macOS의 개인정보 보호 권한(TCC) 정책 때문에 백그라운드에서 도는 `cron`은 기본적으로 `~/Documents`(문서) 폴더에 접근할 때 `Operation not permitted` 오류가 발생합니다.

이를 피하기 위해:
- **데이터 수집기**: `~/.fetch_gemini_quota.py` (홈 폴더에 배치 → `cron`이 별도 전체 디스크 접근 권한 없이도 안정적으로 실행)
- **SwiftBar 표시 플러그인**: `~/Documents/SwiftBarPlugins/gemini_quota.1m.py` (홈 폴더의 `~/.gemini_quota.json`만 가볍게 읽어서 메뉴 바에 표시)

이렇게 역할을 분리해 두었습니다.

### 1분 주기 설정 시 배터리 주의사항

`crontab`을 **1분마다**로 설정하면 매분 백그라운드에서 Headless Chromium을 띄워 페이지를 로드합니다.
- 전원 어댑터를 연결한 데스크톱(Mac mini / iMac / 클램쉘) 환경에서는 큰 문제가 없지만,
- **맥북을 배터리로 사용할 때는 전력 소모와 발열이 눈에 띄게 늘 수 있습니다.**

배터리 사용 시간이 중요하다면 **기본값인 5분 주기**를 권장합니다. 주기를 바꾸고 싶을 때는 `./install.sh`를 다시 실행해 원하는 번호만 고르면 기존 `crontab` 항목을 덮어씌워 깔끔하게 변경됩니다.

---

## 5. 생성되는 로컬 파일 & 보안 안내

이 플러그인은 외부 서버로 어떤 데이터도 전송하지 않으며, 로그인 세션과 결과 파일은 모두 내 맥의 홈 폴더에만 저장됩니다.

| 파일 경로 | 용도 |
| :--- | :--- |
| `~/.fetch_gemini_quota.py` | 사용량 수집 스크립트 |
| `~/Documents/SwiftBarPlugins/gemini_quota.1m.py` | SwiftBar 메뉴 바 표시 플러그인 |
| `~/.gemini_quota.json` | 최근 수집된 사용량 JSON 캐시 |
| `~/.gemini_target_url.txt` | `--login` 시 저장된 한도 페이지 URL |
| `~/.gemini_chrome_profile/` | Playwright 전용 로컬 크롬 로그인 세션 |
| `~/.gemini_python_bin` | 설치 시 감지된 Python 3 실행 경로 |
| `/tmp/gemini_cron.log` | `cron` 실행 로그 (문제 해결용) |

---

## 6. 문제 해결 & 삭제

### 갱신이 안 될 때

1. 로그 확인:
   ```bash
   tail -n 30 /tmp/gemini_cron.log
   ```
2. 로그인 세션이 만료되었다면 메뉴 바에서 **로그인 세션 갱신**을 누르거나 아래 명령을 다시 실행하세요.
   ```bash
   python3 ~/.fetch_gemini_quota.py --login
   ```

### 완전 삭제 방법

```bash
# 1. crontab 항목 제거
(crontab -l 2>/dev/null | grep -v 'fetch_gemini_quota.py') | crontab -

# 2. 설치된 파일 및 로컬 캐시/프로필 삭제
rm -rf ~/.fetch_gemini_quota.py \
       ~/Documents/SwiftBarPlugins/gemini_quota.1m.py \
       ~/.gemini_quota.json \
       ~/.gemini_target_url.txt \
       ~/.gemini_python_bin \
       ~/.gemini_chrome_profile \
       /tmp/gemini_cron.log
```
