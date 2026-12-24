#!/usr/bin/env python3
import json
import os
import re
import sys
from datetime import datetime

try:
    from playwright.sync_api import sync_playwright
except ImportError:
    print(
        "Playwright가 설치되어 있지 않습니다.\n"
        "아래 명령으로 설치해 주세요:\n"
        "  pip3 install playwright && python3 -m playwright install chromium",
        file=sys.stderr,
    )
    sys.exit(1)

DEFAULT_URL = "https://gemini.google.com/app"
URL_FILE = os.path.expanduser("~/.gemini_target_url.txt")
PROFILE_DIR = os.path.expanduser("~/.gemini_chrome_profile")
DATA_FILE = os.path.expanduser("~/.gemini_quota.json")


def get_target_url():
    if os.path.exists(URL_FILE):
        with open(URL_FILE, "r", encoding="utf-8") as f:
            url = f.read().strip()
            if url:
                return url
    return DEFAULT_URL


def parse_quota(text):
    pcts = re.findall(r"(\d+)%\s*사용됨", text)
    resets = re.findall(
        r"(?:\d+월\s*\d+일\s*)?(?:오전|오후)\s*\d{1,2}:\d{2}에?\s*초기화", text
    )

    # 영어 UI fallback
    if not pcts:
        pcts = re.findall(r"(\d+)%\s*used", text, flags=re.IGNORECASE)
    if not resets:
        resets = re.findall(
            r"Resets?\s+(?:at\s+)?[^\n]+", text, flags=re.IGNORECASE
        )

    return {
        "session_pct": int(pcts[0]) if len(pcts) > 0 else None,
        "weekly_pct": int(pcts[1]) if len(pcts) > 1 else None,
        "session_reset_text": resets[0].strip() if len(resets) > 0 else "알 수 없음",
        "weekly_reset_text": resets[1].strip() if len(resets) > 1 else "알 수 없음",
        "updated_at": datetime.now().strftime("%H:%M"),
    }


def save_json_atomic(path, data):
    tmp_path = f"{path}.tmp"
    with open(tmp_path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp_path, path)


def main():
    login_mode = "--login" in sys.argv
    target_url = DEFAULT_URL if login_mode else get_target_url()

    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(
            PROFILE_DIR,
            headless=not login_mode,
            args=["--disable-blink-features=AutomationControlled"],
        )
        page = context.pages[0] if context.pages else context.new_page()
        page.goto(target_url, wait_until="domcontentloaded")

        if login_mode:
            print("1. 열린 크롬 창에서 구글 로그인을 진행하세요.")
            print("2. 평소 보던 '사용량 한도' 화면(팝업 또는 페이지)을 띄우세요.")
            print("3. 화면이 보이면 터미널로 돌아와 Enter를 누르세요.")
            input()
            # 현재 보고 있는 실제 URL 자동 저장
            with open(URL_FILE, "w", encoding="utf-8") as f:
                f.write(page.url)
            print("저장된 주소:", page.url)
            page_text = page.inner_text("body")
        else:
            page.wait_for_timeout(4000)
            page_text = page.inner_text("body")

        data = parse_quota(page_text)

        if data["session_pct"] is not None:
            save_json_atomic(DATA_FILE, data)
            print("업데이트 성공:", data)
        else:
            print("한도 텍스트를 찾지 못했습니다. (현재 URL:", page.url, ")")

        context.close()


if __name__ == "__main__":
    main()
