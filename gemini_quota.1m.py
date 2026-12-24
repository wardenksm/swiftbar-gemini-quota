#!/usr/bin/env python3
import json
import os
import re
import shutil
import subprocess

DATA_FILE = os.path.expanduser("~/.gemini_quota.json")
FETCH_SCRIPT = os.path.expanduser("~/.fetch_gemini_quota.py")
PYTHON_BIN_FILE = os.path.expanduser("~/.gemini_python_bin")


def sb_val(value):
    return f'"{value}"' if " " in value else value


def get_python_bin():
    if os.path.exists(PYTHON_BIN_FILE):
        try:
            with open(PYTHON_BIN_FILE, "r", encoding="utf-8") as f:
                saved = f.read().strip()
                if saved and os.path.exists(saved):
                    return saved
        except OSError:
            pass
    for candidate in (
        "/opt/homebrew/bin/python3",
        "/usr/local/bin/python3",
        "/usr/bin/python3",
    ):
        if os.path.exists(candidate):
            return candidate
    return shutil.which("python3") or "/usr/bin/python3"


def get_auto_interval():
    try:
        out = subprocess.check_output(
            ["/usr/bin/crontab", "-l"], stderr=subprocess.DEVNULL
        ).decode("utf-8")
        for line in out.splitlines():
            if "fetch_gemini_quota.py" in line and not line.strip().startswith("#"):
                parts = line.strip().split()
                if len(parts) >= 5:
                    minute, hour = parts[0], parts[1]
                    if minute == "*" and hour == "*":
                        return "자동 1분마다"
                    m = re.match(r"^\*/(\d+)$", minute)
                    if m and hour == "*":
                        return f"자동 {m.group(1)}분마다"
                    h = re.match(r"^\*/(\d+)$", hour)
                    if h:
                        return f"자동 {h.group(1)}시간마다"
                    return f"자동({minute} {hour})"
    except Exception:
        pass
    return "자동 꺼짐"


def main():
    python_bin = sb_val(get_python_bin())
    fetch_script = sb_val(FETCH_SCRIPT)

    if not os.path.exists(DATA_FILE):
        print("G ?% | sfimage=sparkles")
        print("---")
        print(
            f"데이터 없음 (클릭해서 로그인) | bash={python_bin} param1={fetch_script} param2=--login terminal=true"
        )
        return

    try:
        with open(DATA_FILE, "r", encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, json.JSONDecodeError):
        print("G ! | color=#FF9500 sfimage=sparkles")
        print("---")
        print("데이터 파일을 읽지 못했습니다 | color=red")
        print(
            f"지금 한도 다시 읽어오기 | bash={python_bin} param1={fetch_script} terminal=false refresh=true"
        )
        print(
            f"로그인 세션 갱신 | bash={python_bin} param1={fetch_script} param2=--login terminal=true"
        )
        return

    s_pct = data.get("session_pct")
    w_pct = data.get("weekly_pct")
    s_reset = data.get("session_reset_text", "-")
    w_reset = data.get("weekly_reset_text", "-")
    updated = data.get("updated_at", "-")
    interval = get_auto_interval()

    if s_pct is None:
        print("G ?% | sfimage=sparkles")
        print("---")
        print(f"Gemini PRO (업데이트: {updated} · {interval}) | size=12 color=gray")
        print("사용량 정보를 불러오지 못했습니다")
    else:
        color = "#34C759"  # 초록
        if s_pct >= 80:
            color = "#FF3B30"  # 빨강
        elif s_pct >= 50:
            color = "#FF9500"  # 주황

        print(f"G {s_pct}% | color={color} sfimage=sparkles")
        print("---")
        print(f"Gemini PRO (업데이트: {updated} · {interval}) | size=12 color=gray")
        print(f"현재 사용량: {s_pct}%")
        print(f"  ↳ {s_reset} | size=12 color=gray")
        print("---")
        w_display = f"{w_pct}%" if w_pct is not None else "-"
        print(f"주간 한도: {w_display}")
        print(f"  ↳ {w_reset} | size=12 color=gray")

    print("---")
    print(
        f"지금 한도 다시 읽어오기 | bash={python_bin} param1={fetch_script} terminal=false refresh=true"
    )
    print(
        f"로그인 세션 갱신 | bash={python_bin} param1={fetch_script} param2=--login terminal=true"
    )


if __name__ == "__main__":
    main()
