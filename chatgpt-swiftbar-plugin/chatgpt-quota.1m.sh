#!/bin/bash
# <swiftbar.title>ChatGPT 사용량</swiftbar.title>
# <swiftbar.version>1.0</swiftbar.version>
# <swiftbar.author>OpenAI</swiftbar.author>
# <swiftbar.desc>Codex CLI의 ChatGPT 사용 한도</swiftbar.desc>
# <swiftbar.refresh>1m</swiftbar.refresh>

set -u

if [[ "${1:-}" == "--install" ]]; then
  plugin_dir="$HOME/Documents/SwiftBarPlugins-ChatGPT"
  mkdir -p "$plugin_dir" || { echo "플러그인 폴더를 만들 수 없습니다."; exit 1; }
  cp "$0" "$plugin_dir/chatgpt-quota.1m.sh" || exit 1
  chmod +x "$plugin_dir/chatgpt-quota.1m.sh"
  echo "설치 완료: $plugin_dir/chatgpt-quota.1m.sh"
  echo "SwiftBar 설정에서 플러그인 폴더를 $plugin_dir 로 지정하세요."
  exit 0
fi

CODEX_BIN="$(command -v codex 2>/dev/null || true)"
if [[ -z "$CODEX_BIN" ]]; then
  for candidate in "/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex" "$HOME/.local/bin/codex"; do
    if [[ -x "$candidate" ]]; then CODEX_BIN="$candidate"; break; fi
  done
fi

if [[ "${1:-}" == "--login" ]]; then
  if [[ -n "$CODEX_BIN" ]]; then exec "$CODEX_BIN" login; fi
  echo "Codex CLI를 찾을 수 없습니다."
  exit 1
fi

CODEX_BIN="$CODEX_BIN" /usr/bin/python3 <<'PY'
import datetime, json, sys
import os
import urllib.error
import urllib.request

auth_path=os.path.expanduser("~/.codex/auth.json")
try:
    with open(auth_path, encoding="utf-8") as f:
        auth=json.load(f)
    tokens=auth.get("tokens") or {}
    access=tokens.get("access_token")
    account=tokens.get("account_id") or auth.get("account_id")
    if not access:
        raise RuntimeError("not logged in")
    headers={"Authorization":"Bearer "+access,"Accept":"application/json","User-Agent":"swiftbar-chatgpt-quota/1.0"}
    if account:
        headers["ChatGPT-Account-Id"]=account
    req=urllib.request.Request("https://chatgpt.com/backend-api/wham/usage",headers=headers)
    with urllib.request.urlopen(req,timeout=15) as response:
        data=json.load(response)
except Exception as e:
    reason="로그인이 필요합니다" if isinstance(e, urllib.error.HTTPError) and e.code in (401,403) else "네트워크 또는 조회 오류"
    print("ChatGPT: 사용량 확인 실패 | color=gray")
    print("---")
    print(reason+". 터미널에서 codex login status 확인")
    print("지금 새로고침 | refresh=true")
    sys.exit(0)

def reset_text(ts):
    if not ts:
        return "초기화 시간 정보 없음"
    try:
        when=datetime.datetime.fromtimestamp(int(ts))
        period="오전" if when.hour < 12 else "오후"
        hour=when.hour % 12 or 12
        clock=f"{period} {hour}:{when.minute:02d}에 초기화"
        today=datetime.datetime.now().date()
        return clock if when.date() == today else f"{when.month}월 {when.day}일 {clock}"
    except Exception:
        return "초기화 시간 정보 없음"

def first(obj, *names):
    for name in names:
        if name in obj and obj[name] is not None:
            return obj[name]
    return None

try:
    buckets=data.get("rate_limits_by_limit_id") or data.get("rateLimitsByLimitId") or {}
    snap=buckets.get("codex") or data.get("rate_limit") or data.get("rateLimits") or {}
    def label_for(key,w):
        mins=first(w,"window_duration_mins","windowDurationMins")
        seconds=first(w,"limit_window_seconds","window_duration_seconds","windowDurationSeconds")
        if mins is None and isinstance(seconds,(int,float)):
            mins=round(seconds/60)
        if mins == 300: return "5시간 한도"
        if mins == 10080: return "주간 한도"
        if isinstance(mins,(int,float)) and mins >= 1440:
            days=max(1,round(mins/1440))
            return f"{days}일 한도"
        return "사용 한도"
    def window(key):
        w=snap.get(key) or snap.get(key+"_window")
        if not isinstance(w,dict): return None
        used=first(w,"used_percent","usedPercent")
        reset=first(w,"reset_at","resets_at","resetsAt")
        return (label_for(key,w),max(0,min(100,round(used))),reset) if isinstance(used,(int,float)) else None
    p=window("primary")
    s=window("secondary")
    windows=[]
    if p: windows.append(p)
    if s: windows.append(s)
    if not windows: raise ValueError("quota fields unavailable")
    max_used=max(v for _,v,_ in windows)
    color="green" if max_used < 50 else "orange" if max_used < 80 else "red"
    print(f"GPT {max_used}% | color={color}")
    print("---")
    updated=datetime.datetime.now().strftime("%H:%M")
    primary=next((w for w in windows if w[0] != "주간 한도"), windows[0])
    label,used,reset=primary
    print(f"ChatGPT ({label} · 업데이트: {updated} · 자동 1분마다) | size=12 color=gray")
    color="green" if used < 50 else "orange" if used < 80 else "red"
    print(f"현재 사용량: {used}% | color={color}")
    print(f"↳ {reset_text(reset)} | size=12 color=gray")
    secondary=next((w for w in windows if w is not primary), None)
    if secondary:
        label,used,reset=secondary
        print("---")
        color="green" if used < 50 else "orange" if used < 80 else "red"
        title="주간 한도" if label == "주간 한도" else label
        print(f"{title}: {used}% | color={color}")
        print(f"↳ {reset_text(reset)} | size=12 color=gray")
    print("---")
    print("지금 새로고침 | refresh=true")
    login_script=os.path.expanduser("~/Documents/SwiftBarPlugins-ChatGPT/chatgpt-quota.1m.sh")
    if os.environ.get("CODEX_BIN"):
        print(f"로그인 세션 갱신 | bash={login_script} param1=--login terminal=true")
except Exception:
    print("ChatGPT: 사용량 정보 없음 | color=gray")
    print("Codex 로그인 및 CLI 버전을 확인하세요 | length=60")
PY
