#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

FETCH_SRC="$SCRIPT_DIR/fetch_gemini_quota.py"
PLUGIN_SRC="$SCRIPT_DIR/gemini_quota.1m.py"

FETCH_DEST="$HOME/.fetch_gemini_quota.py"
PLUGIN_DIR="$HOME/Documents/SwiftBarPlugins"
PLUGIN_DEST="$PLUGIN_DIR/gemini_quota.1m.py"
PYTHON_BIN_FILE="$HOME/.gemini_python_bin"
CRON_LOG="/tmp/gemini_cron.log"

echo "=========================================="
echo "  SwiftBar Gemini Quota 플러그인 설치기"
echo "=========================================="
echo ""

# 1. 원본 파일 확인
if [[ ! -f "$FETCH_SRC" || ! -f "$PLUGIN_SRC" ]]; then
  echo "[오류] 필수 파일(fetch_gemini_quota.py, gemini_quota.1m.py)이 현재 폴더에 없습니다."
  exit 1
fi

# 2. Playwright가 설치된 Python 3 경로 탐색
detect_python() {
  local candidates=()
  local current_py
  current_py="$(command -v python3 2>/dev/null || true)"
  [[ -n "$current_py" ]] && candidates+=("$current_py")
  candidates+=("/opt/homebrew/bin/python3" "/usr/local/bin/python3" "/usr/bin/python3")

  local py
  for py in "${candidates[@]}"; do
    if [[ -x "$py" ]] && "$py" -c "import playwright" 2>/dev/null; then
      echo "$py"
      return 0
    fi
  done

  if [[ -n "$current_py" ]]; then
    echo "$current_py"
    return 1
  fi
  echo "/usr/bin/python3"
  return 1
}

PLAYWRIGHT_OK=true
if PYTHON_BIN="$(detect_python)"; then
  echo "[확인] Playwright 사용 가능한 Python 발견: $PYTHON_BIN"
else
  PLAYWRIGHT_OK=false
  echo "[주의] Playwright가 설치된 Python을 찾지 못했습니다. (기본 경로: $PYTHON_BIN)"
  echo "       설치 후 아래 명령으로 Playwright와 Chromium을 설치해 주세요:"
  echo "         $PYTHON_BIN -m pip install playwright"
  echo "         $PYTHON_BIN -m playwright install chromium"
  echo ""
fi

# 3. 파일 배치 및 실행 권한 부여
echo "[1/3] 파일 복사 및 실행 권한 부여 중..."
mkdir -p "$PLUGIN_DIR"

# macOS cron의 ~/Documents 접근 권한(TCC) 문제를 피하기 위해 수집기는 홈 폴더(~)에 배치
cp "$FETCH_SRC" "$FETCH_DEST"
cp "$PLUGIN_SRC" "$PLUGIN_DEST"
chmod +x "$FETCH_DEST" "$PLUGIN_DEST"

# SwiftBar(제한된 PATH 환경)에서도 동일한 Python을 쓰도록 경로 기록
printf '%s\n' "$PYTHON_BIN" > "$PYTHON_BIN_FILE"

echo "  - 수집기 복사 완료: $FETCH_DEST"
echo "  - 플러그인 복사 완료: $PLUGIN_DEST"
echo ""

# 4. crontab 자동 갱신 주기 선택 및 등록
echo "[2/3] crontab 자동 갱신 주기를 선택하세요:"
echo "  1) 5분마다 (기본값 · 배터리 권장)"
echo "  2) 1분마다 (빠른 반영 · 맥북 배터리 소모 주의)"
echo "  3) 자동 갱신 등록 안 함 (수동 갱신만 사용)"
echo ""

CHOICE=""
if [[ "${1:-}" == "--interval" && -n "${2:-}" ]]; then
  case "$2" in
    5) CHOICE="1" ;;
    1) CHOICE="2" ;;
    0|none|off) CHOICE="3" ;;
    *)
      echo "[오류] 지원하지 않는 --interval 값입니다: $2 (5, 1, off 중 선택)"
      exit 1
      ;;
  esac
elif [[ -t 0 ]]; then
  read -r -p "선택 [1/2/3] (Enter = 1): " CHOICE
else
  CHOICE="1"
fi

CHOICE="${CHOICE:-1}"

CRON_SCHEDULE=""
INTERVAL_LABEL=""
case "$CHOICE" in
  1)
    CRON_SCHEDULE="*/5 * * * *"
    INTERVAL_LABEL="5분마다"
    ;;
  2)
    CRON_SCHEDULE="* * * * *"
    INTERVAL_LABEL="1분마다"
    ;;
  3)
    CRON_SCHEDULE=""
    INTERVAL_LABEL="사용 안 함"
    ;;
  *)
    echo "[안내] 올바르지 않은 입력이므로 기본값(5분마다)으로 설정합니다."
    CRON_SCHEDULE="*/5 * * * *"
    INTERVAL_LABEL="5분마다"
    ;;
esac

echo ""
echo "[3/3] crontab 설정 적용 중 ($INTERVAL_LABEL)..."

EXISTING_CRON="$(crontab -l 2>/dev/null || true)"
CLEAN_CRON="$(printf '%s\n' "$EXISTING_CRON" | grep -v 'fetch_gemini_quota\.py' || true)"

if [[ -n "$CRON_SCHEDULE" ]]; then
  CRON_JOB="$CRON_SCHEDULE \"$PYTHON_BIN\" \"$FETCH_DEST\" >> $CRON_LOG 2>&1"
  if [[ -n "$CLEAN_CRON" ]]; then
    printf '%s\n%s\n' "$CLEAN_CRON" "$CRON_JOB" | crontab -
  else
    printf '%s\n' "$CRON_JOB" | crontab -
  fi
  echo "  - crontab 등록 완료: $CRON_JOB"
else
  if [[ -n "$CLEAN_CRON" ]]; then
    printf '%s\n' "$CLEAN_CRON" | crontab -
  else
    crontab -r 2>/dev/null || true
  fi
  echo "  - 기존 자동 갱신 항목을 정리했습니다. (수동 갱신 모드)"
fi

echo ""
echo "=========================================="
echo "  설치가 완료되었습니다!"
echo "=========================================="
echo ""
echo "다음 단계:"
if [[ "$PLAYWRIGHT_OK" == false ]]; then
  echo "  1) Playwright 설치:"
  echo "       $PYTHON_BIN -m pip install playwright"
  echo "       $PYTHON_BIN -m playwright install chromium"
  echo "  2) 최초 1회 로그인 및 한도 페이지 등록:"
  echo "       $PYTHON_BIN $FETCH_DEST --login"
  echo "  3) SwiftBar 실행 후 플러그인 폴더를 '$PLUGIN_DIR'로 지정"
else
  echo "  1) 최초 1회 로그인 및 한도 페이지 등록:"
  echo "       $PYTHON_BIN $FETCH_DEST --login"
  echo "  2) SwiftBar 실행 후 플러그인 폴더를 '$PLUGIN_DIR'로 지정"
fi
echo ""
