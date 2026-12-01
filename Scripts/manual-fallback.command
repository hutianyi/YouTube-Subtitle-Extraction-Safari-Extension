#!/bin/zsh

# Optional Terminal fallback. Pass a URL as the first argument, or enter one.
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:${PATH:-}"
VIDEO_URL="${1:-}"
if [[ -z "$VIDEO_URL" ]]; then
  print -n "YouTube video URL: "
  IFS= read -r VIDEO_URL
fi
VIDEO_URL="${VIDEO_URL#"${VIDEO_URL%%[![:space:]]*}"}"
VIDEO_URL="${VIDEO_URL%"${VIDEO_URL##*[![:space:]]}"}"

SCRIPT_ROOT="${0:A:h:h}"
EXTRACTOR="$SCRIPT_ROOT/Source/YouTube 字幕总结/Resources/SubtitleExtractor.sh"
if [[ ! -f "$EXTRACTOR" ]]; then
  print -u2 -- "Keep this script in the repository's Scripts folder."
  exit 1
fi

TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/youtube-manual.XXXXXX")" || exit 1
trap '/bin/rm -rf -- "$TEMP_DIR"' EXIT HUP INT TERM

# Explicit opt-in for this trusted, user-configured Terminal fallback only.
# yt-dlp reads Safari's cookie database; it does not export a cookie file.
if ! YTSUB_ALLOW_SAFARI_COOKIE_FALLBACK=1 /bin/zsh "$EXTRACTOR" "$VIDEO_URL" "$TEMP_DIR/transcript.txt"; then
  exit 1
fi

if ! {
  print -r -- "这期节目讲了什么？"
  print -r -- "$VIDEO_URL"
  print ""
  /bin/cat <<'PROMPT'
请根据下方字幕，用中文总结这期节目。按以下顺序输出：

1. 第一行单独放一个可点击的 Markdown 链接，链接文字为「观看原视频」，地址使用上面的完整 YouTube 链接，原样保留所有参数。
2. 空一行后，开始写节目总结。
3. 总结写完后空一行，在最后一行原样重复开头的「观看原视频」链接。

字幕全文
PROMPT
  /bin/cat "$TEMP_DIR/transcript.txt"
} | /usr/bin/pbcopy; then
  print -u2 -- "Could not copy the transcript to the clipboard."
  exit 1
fi

print -- "Prompt copied. Paste it in ChatGPT with Command-V."
/usr/bin/open -a Safari "https://chatgpt.com/"
