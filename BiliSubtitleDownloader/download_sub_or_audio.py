from __future__ import annotations

import argparse
import json
import math
import re
import shutil
import subprocess
import sys
import urllib.parse
import urllib.request
from pathlib import Path

OUT_DIR = Path(r"F:\Appdata\Video_subtitle")

URLS = [
    "https://space.bilibili.com/516262565/lists/217368?type=series",
    "https://space.bilibili.com/516262565/lists/3685491?type=series",
    "https://space.bilibili.com/516262565/lists/199698?type=season",
    "https://space.bilibili.com/516262565/lists/2019624?type=season",
    "https://space.bilibili.com/516262565/lists/747521?type=season",
    "https://space.bilibili.com/516262565/lists/9362130?type=season",
    "https://space.bilibili.com/516262565/lists/7027793?type=season",
]

AUDIO_EXTS = {".m4a", ".mp3", ".flac", ".aac", ".mp4", ".mkv", ".mov"}
OPENER = urllib.request.build_opener(urllib.request.ProxyHandler({}))

ZH_LANG_CODE_RE = re.compile(r"^(?:ai[-_])?(?:zh(?:[-_](?:cn|hk|tw|sg|hans|hant))?|chs|cht|cmn)$", re.IGNORECASE)
EN_LANG_CODE_RE = re.compile(r"^(?:ai[-_])?en(?:[-_](?:us|gb|au|ca))?$", re.IGNORECASE)
JA_LANG_CODE_RE = re.compile(r"^(?:ai[-_])?(?:ja|jp)(?:[-_]jp)?$", re.IGNORECASE)

ORIG_KEYWORDS = ("原文", "原声", "original")
ZH_KEYWORDS = ("中文", "简体", "繁体", "汉语", "漢語", "国语", "普通话", "粤语")
EN_KEYWORDS = ("english", "英语", "英文")
JA_KEYWORDS = ("日本語", "日语", "日文", "japanese")
AI_KEYWORDS = ("自动生成", "ai-", "ai_", "(ai)", "（ai）")


def subtitle_priority(path: Path) -> tuple[int, str] | None:
    """
    判定字幕优先级（数字越小优先级越高），不在允许范围内返回 None：
      0: 原文 / 原声
     10: 中文（11 为 AI/自动生成中文）
     20: 英文（21 为 AI/自动生成英文）
     30: 日文（31 为 AI/自动生成日文）
    """
    if path.suffix.lower() != ".srt":
        return None
    stem = path.stem
    lang = stem.rsplit(".", 1)[1].strip() if "." in stem else ""
    lang_lower = lang.lower()

    if any(k in lang_lower for k in ORIG_KEYWORDS) or stem.endswith(("_原文", "-原文")):
        return (0, "原文")

    if not lang:
        return None

    ai_penalty = 1 if any(k in lang_lower for k in AI_KEYWORDS) else 0

    if any(k in lang for k in ZH_KEYWORDS) or ZH_LANG_CODE_RE.match(lang):
        return (10 + ai_penalty, "中文")
    if any(k in lang_lower for k in EN_KEYWORDS) or EN_LANG_CODE_RE.match(lang):
        return (20 + ai_penalty, "英文")
    if any(k in lang_lower for k in JA_KEYWORDS) or JA_LANG_CODE_RE.match(lang):
        return (30 + ai_penalty, "日文")
    return None


def filter_episode_subtitles(srt_files: list[Path]) -> tuple[Path | None, str | None, int]:
    """
    从同一集（或同一分 P）的所有 .srt 中按 原文 > 中文 > 英文 > 日文 只保留最高优先级的一份，
    删除其余低优先级或非目标语种的 .srt。
    返回: (保留的文件或 None, 保留语种标签或 None, 删除的文件数量)
    """
    if not srt_files:
        return None, None, 0

    candidates: list[tuple[int, str, Path]] = []
    for p in srt_files:
        prio = subtitle_priority(p)
        if prio is not None:
            candidates.append((prio[0], prio[1], p))

    if not candidates:
        for p in srt_files:
            p.unlink(missing_ok=True)
        return None, None, len(srt_files)

    candidates.sort(key=lambda item: (item[0], item[2].name))
    _, kept_label, kept_path = candidates[0]

    removed = 0
    for p in srt_files:
        if p != kept_path:
            p.unlink(missing_ok=True)
            removed += 1
    return kept_path, kept_label, removed


def resolve_yutto_bin() -> str:
    candidate = Path(sys.executable).resolve().parent / "Scripts" / "yutto.exe"
    if candidate.exists():
        return str(candidate)
    found = shutil.which("yutto")
    if found:
        return found
    raise FileNotFoundError("未找到 yutto 可执行文件，请在 foo 环境中运行本脚本")


def sanitize_dirname(name: str) -> str:
    cleaned = re.sub(r'[<>:"/\\|?*\x00-\x1f]', "_", name).strip().rstrip(".")
    return cleaned or "untitled"


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with OPENER.open(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    if data.get("code") != 0:
        raise RuntimeError(f"B 站接口返回异常 ({url}): {data}")
    return data


def parse_target_url(raw_url: str) -> tuple[str, dict[str, str]]:
    url = raw_url.strip()
    list_patterns = (
        ("season", r"space\.bilibili\.com/(?P<mid>\d+)/lists/(?P<sid>\d+)\?type=season"),
        ("season", r"space\.bilibili\.com/(?P<mid>\d+)/favlist\?fid=(?P<sid>\d+)&ftype=collect"),
        ("series", r"space\.bilibili\.com/(?P<mid>\d+)/lists/(?P<sid>\d+)\?type=series"),
        ("series", r"www\.bilibili\.com/list/(?P<mid>\d+)\?sid=(?P<sid>\d+)"),
    )
    for kind, pattern in list_patterns:
        if m := re.search(pattern, url):
            return kind, {"mid": m.group("mid"), "sid": m.group("sid"), "url": url}

    if m := re.search(r"bilibili\.com/video/(?P<bvid>BV[0-9A-Za-z]+)", url):
        bvid = m.group("bvid")
        qs = urllib.parse.parse_qs(urllib.parse.urlparse(url).query)
        page = qs.get("p", [None])[0]
        clean_url = f"https://www.bilibili.com/video/{bvid}" + (f"?p={page}" if page else "")
        return "video", {"bvid": bvid, "page": page or "", "url": clean_url}

    if m := re.fullmatch(r"(?P<bvid>BV[0-9A-Za-z]+)", url):
        bvid = m.group("bvid")
        return "video", {"bvid": bvid, "page": "", "url": f"https://www.bilibili.com/video/{bvid}"}

    raise ValueError(f"无法识别的链接或 BV 号: {raw_url}")


def fetch_list_info(kind: str, mid: str, sid: str) -> tuple[str, list[tuple[int, str]]]:
    biz_type = 8 if kind == "season" else 5
    title = fetch_json(
        f"https://api.bilibili.com/x/v1/medialist/info?type={biz_type}&biz_id={sid}"
    )["data"]["title"]

    bvids: list[str] = []
    pn, total_pages, ps = 1, 1, 30
    while pn <= total_pages:
        if kind == "season":
            api = (
                "https://api.bilibili.com/x/polymer/web-space/seasons_archives_list"
                f"?mid={mid}&season_id={sid}&sort_reverse=false&page_num={pn}&page_size={ps}"
            )
        else:
            api = (
                "https://api.bilibili.com/x/series/archives"
                f"?mid={mid}&series_id={sid}&only_normal=true&pn={pn}&ps={ps}"
            )
        data = fetch_json(api)["data"]
        total_pages = max(1, math.ceil(data["page"]["total"] / ps))
        bvids.extend(item["bvid"] for item in data["archives"])
        pn += 1
    return title, list(enumerate(bvids, start=1))


def fetch_video_info(bvid: str) -> tuple[str, list[int]]:
    data = fetch_json(f"https://api.bilibili.com/x/web-interface/view?bvid={bvid}")["data"]
    title = str(data["title"])
    pages = [int(p["page"]) for p in data.get("pages", [])] or [1]
    return title, pages


def run_yutto(yutto_bin: str, args: list[str]) -> int:
    return subprocess.run([yutto_bin, *args]).returncode


def format_lang_stats(counts: dict[str, int]) -> str:
    parts = [f"{k} {counts[k]}" for k in ("原文", "中文", "英文", "日文") if counts.get(k)]
    return " / ".join(parts) if parts else "0"


def process_video(
    yutto_bin: str,
    info: dict[str, str],
    out_dir: Path,
    audio_format: str,
    auth: str | None,
    inspect_only: bool,
) -> None:
    bvid = info["bvid"]
    explicit_page = int(info["page"]) if info["page"].isdigit() else None
    url = info["url"]

    title, all_pages = fetch_video_info(bvid)
    is_multi_page = len(all_pages) > 1 and explicit_page is None
    target_dir = out_dir / sanitize_dirname(title) if is_multi_page else out_dir

    desc = f"{len(all_pages)}P" if is_multi_page else (f"P{explicit_page}" if explicit_page else "单P")
    print(f"\n[video] {bvid} | {title} ({desc}) -> {target_dir}")
    if inspect_only:
        return

    target_dir.mkdir(parents=True, exist_ok=True)
    common_args = ["-d", str(target_dir), "-x", "no"]
    if auth:
        common_args += ["--auth", auth]

    audio_flags = [
        "--audio-only",
        "--no-danmaku",
        "--no-subtitle",
        "--no-cover",
        "--output-format-audio-only",
        audio_format,
    ]

    if not is_multi_page:
        template = f"{{bvid}}_P{explicit_page}_{{title}}" if explicit_page else "{bvid}_{title}"
        token_re = (
            re.compile(rf"{re.escape(bvid)}_P0*{explicit_page}_")
            if explicit_page
            else re.compile(rf"{re.escape(bvid)}_")
        )
        print("  1) 尝试下载字幕（优先级：原文 > 中文 > 英文 > 日文）...")
        run_yutto(yutto_bin, [url, "--subtitle-only", "-tp", template, *common_args])

        matched_srts = [p for p in target_dir.glob("*.srt") if token_re.search(p.name)]
        kept_path, kept_label, removed = filter_episode_subtitles(matched_srts)
        if removed:
            print(f"     已清理 {removed} 个非首选字幕文件")

        if kept_path is not None:
            print(f"  2) 已保留 [{kept_label}] 字幕：{kept_path.name}，跳过音频下载。")
            return

        has_audio = any(
            token_re.search(p.name) and p.suffix.lower() in AUDIO_EXTS
            for p in target_dir.iterdir()
            if p.is_file()
        )
        if has_audio:
            print("  2) 无可用字幕，但本地已有音频，跳过。")
            return

        print("  2) 未获取到原文/中文/英文/日文字幕，补下音频...")
        run_yutto(yutto_bin, [url, "-tp", template, *audio_flags, *common_args])
        return

    # 多 P 视频：按分 P 逐一筛选最佳字幕
    template = "{bvid}_P{id}_{name}"
    print("  1) 尝试下载全部分 P 字幕（优先级：原文 > 中文 > 英文 > 日文）...")
    run_yutto(yutto_bin, ["-b", url, "--subtitle-only", "-tp", template, *common_args])

    all_srts = list(target_dir.rglob("*.srt"))
    audio_names = [p.name for p in target_dir.rglob("*") if p.suffix.lower() in AUDIO_EXTS]

    lang_counts: dict[str, int] = {}
    missing_pages: list[int] = []
    total_removed = 0

    for page in all_pages:
        pat = re.compile(rf"{re.escape(bvid)}_P0*{page}_")
        page_srts = [p for p in all_srts if pat.search(p.name)]
        kept_path, kept_label, removed = filter_episode_subtitles(page_srts)
        total_removed += removed
        if kept_path is not None and kept_label is not None:
            lang_counts[kept_label] = lang_counts.get(kept_label, 0) + 1
        else:
            missing_pages.append(page)

    if total_removed:
        print(f"     已清理 {total_removed} 个非首选字幕文件")

    to_download = [
        p for p in missing_pages
        if not any(re.search(rf"{re.escape(bvid)}_P0*{p}_", name) for name in audio_names)
    ]

    print(
        f"  2) 统计：保留字幕 {len(all_pages) - len(missing_pages)} P（{format_lang_stats(lang_counts)}）"
        f" | 无可用字幕 {len(missing_pages)} P（已有音频跳过 {len(missing_pages) - len(to_download)} P，"
        f"需补下音频 {len(to_download)} P）"
    )
    if not to_download:
        return

    ep_arg = ",".join(str(p) for p in to_download)
    print(f"  3) 补下音频 (-p {ep_arg})...")
    run_yutto(yutto_bin, ["-b", url, "-p", ep_arg, "-tp", template, *audio_flags, *common_args])


def process_list(
    yutto_bin: str,
    kind: str,
    info: dict[str, str],
    out_dir: Path,
    audio_format: str,
    auth: str | None,
    inspect_only: bool,
) -> None:
    url = info["url"]
    title, episodes = fetch_list_info(kind, info["mid"], info["sid"])
    target_dir = out_dir / sanitize_dirname(title)
    print(f"\n[{kind}] {title} ({len(episodes)} 集) -> {target_dir}")
    if inspect_only:
        return

    target_dir.mkdir(parents=True, exist_ok=True)
    common_args = ["-d", str(target_dir), "-x", "no"]
    if auth:
        common_args += ["--auth", auth]

    template = "{bvid}_{title}" if kind == "season" else "{bvid}_{title}_P{id}"
    print("  1) 尝试下载全集字幕（优先级：原文 > 中文 > 英文 > 日文）...")
    run_yutto(yutto_bin, ["-b", url, "--subtitle-only", "-tp", template, *common_args])

    all_srts = list(target_dir.rglob("*.srt"))
    audio_names = [p.name for p in target_dir.rglob("*") if p.suffix.lower() in AUDIO_EXTS]

    lang_counts: dict[str, int] = {}
    missing_all: list[tuple[int, str]] = []
    total_removed = 0

    for idx, bvid in episodes:
        ep_srts = [p for p in all_srts if bvid in p.name]
        kept_path, kept_label, removed = filter_episode_subtitles(ep_srts)
        total_removed += removed
        if kept_path is not None and kept_label is not None:
            lang_counts[kept_label] = lang_counts.get(kept_label, 0) + 1
        else:
            missing_all.append((idx, bvid))

    if total_removed:
        print(f"     已清理 {total_removed} 个非首选字幕文件")

    to_download_audio = [
        (idx, bvid)
        for idx, bvid in missing_all
        if not any(bvid in name for name in audio_names)
    ]

    has_sub_count = len(episodes) - len(missing_all)
    already_audio_count = len(missing_all) - len(to_download_audio)
    print(
        f"  2) 统计：保留字幕 {has_sub_count} 集（{format_lang_stats(lang_counts)}）"
        f" | 无可用字幕 {len(missing_all)} 集（已有音频跳过 {already_audio_count} 集，"
        f"需补下音频 {len(to_download_audio)} 集）"
    )
    if not to_download_audio:
        return

    audio_flags = [
        "--audio-only",
        "--no-danmaku",
        "--no-subtitle",
        "--no-cover",
        "--output-format-audio-only",
        audio_format,
    ]

    if kind == "season":
        ep_arg = ",".join(str(idx) for idx, _ in to_download_audio)
        print(f"  3) 补下音频 (-p {ep_arg})...")
        run_yutto(yutto_bin, ["-b", url, "-p", ep_arg, "-tp", template, *audio_flags, *common_args])
    else:
        print(f"  3) 逐个 BV 补下音频（共 {len(to_download_audio)} 个）...")
        for idx, bvid in to_download_audio:
            print(f"     -> [{idx}/{len(episodes)}] {bvid}")
            run_yutto(
                yutto_bin,
                [
                    "-b",
                    f"https://www.bilibili.com/video/{bvid}",
                    "-tp",
                    template,
                    *audio_flags,
                    *common_args,
                ],
            )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="对 B 站单个视频 / 合集 / 视频列表：按 原文 > 中文 > 英文 > 日文 保留字幕，均无则补下音频"
    )
    parser.add_argument(
        "urls",
        nargs="*",
        help="视频链接、BV 号、合集或视频列表链接；不传则默认处理脚本内的 URLS",
    )
    parser.add_argument("--inspect", action="store_true", help="仅查看标题与集数，不下载")
    parser.add_argument("-d", "--dir", type=Path, default=OUT_DIR, help="输出根目录")
    parser.add_argument("--audio-format", default="infer", help="音频输出格式，如 infer / m4a / mp3")
    parser.add_argument("--auth", default=None, help="可选 Cookie，不传则使用 yutto 默认 auth.toml")
    args = parser.parse_args()

    yutto_bin = resolve_yutto_bin()
    targets = args.urls if args.urls else URLS
    for raw_url in targets:
        try:
            kind, info = parse_target_url(raw_url)
            if kind == "video":
                process_video(yutto_bin, info, args.dir, args.audio_format, args.auth, args.inspect)
            else:
                process_list(yutto_bin, kind, info, args.dir, args.audio_format, args.auth, args.inspect)
        except Exception as e:
            print(f"处理失败 ({raw_url}): {e}", file=sys.stderr)


if __name__ == "__main__":
    main()
