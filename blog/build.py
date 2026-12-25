#!/usr/bin/env python3
"""Build the static CountLens blog (index, posts, RSS, sitemap).

Usage:
    /usr/bin/python3 blog/build.py                 # builds into blog/dist
    /usr/bin/python3 blog/build.py --out <dir>     # builds into <dir>/blog

Article sources live in blog/posts/*.md (Markdown + YAML front matter).
"""
from __future__ import annotations

import argparse
import html
import json
import math
import re
import shutil
import sys
from datetime import date, datetime, timezone
from email.utils import format_datetime
from pathlib import Path
from xml.sax.saxutils import escape as xml_escape

import markdown
import yaml

HERE = Path(__file__).resolve().parent
POSTS_DIR = HERE / "posts"
ASSETS_DIR = HERE / "assets"

SITE = "https://umerwaqas92.github.io/countlens"
BLOG_URL = f"{SITE}/blog/"
LANDING = f"{SITE}/landing/"
DEMO = f"{SITE}/"
CODECANYON = "https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292"
GUMROAD = "https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app"
APK = "https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk"
ICON = f"{SITE}/landing/assets/icon.png"
AUTHOR = "Umer Waqas"
PUBLISH_DATE = date(2026, 12, 23)

SLUG_ORDER = [
    "count-objects-in-a-photo-android",
    "why-chatgpt-miscounts-objects",
    "things-you-can-count-with-your-camera",
    "countlens-flutter-object-counting-app",
    "count-coins-from-photo",
    "flutter-object-counting-app-source-code",
    "count-objects-without-tensorflow",
    "store-gemini-api-key-flutter-secure-storage",
    "sell-flutter-app-on-codecanyon",
    "codecanyon-soft-rejection-fixes",
]

RELATED = {
    "count-objects-in-a-photo-android": ["why-chatgpt-miscounts-objects", "count-coins-from-photo", "things-you-can-count-with-your-camera"],
    "why-chatgpt-miscounts-objects": ["count-objects-without-tensorflow", "count-objects-in-a-photo-android", "count-coins-from-photo"],
    "things-you-can-count-with-your-camera": ["count-objects-in-a-photo-android", "count-coins-from-photo", "flutter-object-counting-app-source-code"],
    "countlens-flutter-object-counting-app": ["flutter-object-counting-app-source-code", "count-objects-without-tensorflow", "codecanyon-soft-rejection-fixes"],
    "count-coins-from-photo": ["count-objects-in-a-photo-android", "why-chatgpt-miscounts-objects", "things-you-can-count-with-your-camera"],
    "flutter-object-counting-app-source-code": ["count-objects-without-tensorflow", "store-gemini-api-key-flutter-secure-storage", "sell-flutter-app-on-codecanyon"],
    "count-objects-without-tensorflow": ["flutter-object-counting-app-source-code", "store-gemini-api-key-flutter-secure-storage", "why-chatgpt-miscounts-objects"],
    "store-gemini-api-key-flutter-secure-storage": ["flutter-object-counting-app-source-code", "count-objects-without-tensorflow", "codecanyon-soft-rejection-fixes"],
    "sell-flutter-app-on-codecanyon": ["codecanyon-soft-rejection-fixes", "flutter-object-counting-app-source-code", "countlens-flutter-object-counting-app"],
    "codecanyon-soft-rejection-fixes": ["sell-flutter-app-on-codecanyon", "store-gemini-api-key-flutter-secure-storage", "flutter-object-counting-app-source-code"],
}

IMAGE_RE = re.compile(r"!\[([^\]]*)\]\(([^)\s]+)\)")
FIGURE_RE = re.compile(r"^!\[([^\]]*)\]\(([^)\s]+)\)\s*\n\*([^\n]+?)\*\s*$", re.M)

CSS = r"""
@font-face { font-family: 'PJS'; src: url('https://umerwaqas92.github.io/countlens/landing/assets/fonts/PlusJakartaSans.ttf') format('truetype'); font-weight: 200 800; font-display: swap; }
@font-face { font-family: 'SG'; src: url('https://umerwaqas92.github.io/countlens/landing/assets/fonts/SpaceGrotesk.ttf') format('truetype'); font-weight: 300 700; font-display: swap; }
:root { --ink:#0b1220; --text:#3b4b64; --muted:#5f708a; --line:#dbe4f6; --blue:#2F6BFF; --blue-dark:#1d4ed8; --amber:#FFB020; --green:#0E9F6E; --bg:#ffffff; --soft:#f4f8ff; }
* { box-sizing: border-box; }
html { scroll-behavior: smooth; }
body { margin:0; font-family:'PJS', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif; color:var(--ink); background:var(--bg); line-height:1.65; -webkit-font-smoothing:antialiased; }
a { color:var(--blue-dark); text-decoration:none; }
a:hover { text-decoration:underline; }
img { max-width:100%; }
.wrap { width:min(1120px, calc(100% - 40px)); margin:0 auto; }
.narrow { width:min(780px, calc(100% - 40px)); margin:0 auto; }
header.site { position:sticky; top:0; z-index:50; background:rgba(255,255,255,.9); backdrop-filter:blur(14px); border-bottom:1px solid rgba(219,228,246,.8); }
.nav { display:flex; align-items:center; justify-content:space-between; gap:18px; height:68px; }
.brand { display:flex; align-items:center; gap:11px; font-family:'SG', sans-serif; font-weight:700; font-size:21px; letter-spacing:-.4px; color:var(--ink); }
.brand:hover { text-decoration:none; }
.brand img { width:38px; height:38px; border-radius:10px; box-shadow:0 7px 16px rgba(47,107,255,.25); }
.navlinks { display:flex; align-items:center; gap:24px; font-weight:700; font-size:14px; color:#3c4c65; }
.navlinks a { color:inherit; }
.navlinks a:hover { color:var(--blue-dark); text-decoration:none; }
.navlinks a[aria-current="page"] { color:var(--blue-dark); }
.btn { display:inline-flex; align-items:center; justify-content:center; gap:9px; padding:13px 21px; border-radius:14px; font-weight:800; font-size:15px; line-height:1.1; border:1px solid transparent; transition:transform .15s ease; }
.btn:hover { transform:translateY(-2px); text-decoration:none; }
.btn-primary { color:#fff; background:linear-gradient(180deg,#3b82f6 0%,#1d4ed8 100%); box-shadow:0 12px 24px rgba(47,107,255,.30), inset 0 1px 0 rgba(255,255,255,.25); }
.btn-amber { color:#251302; background:linear-gradient(140deg,#FFD166,#FFA51F); box-shadow:0 12px 24px rgba(255,165,31,.28), inset 0 1px 0 rgba(255,255,255,.6); }
.btn-ghost { color:var(--ink); background:#fff; border-color:var(--line); box-shadow:0 8px 18px rgba(15,30,70,.06); }
.nav .btn { padding:11px 17px; font-size:14px; }

/* Blog index */
.blog-hero { padding:56px 0 30px; background:radial-gradient(46% 82% at 92% 8%, rgba(47,107,255,.16), rgba(47,107,255,0) 62%), radial-gradient(42% 66% at 0% 100%, rgba(255,176,32,.14), rgba(255,176,32,0) 62%), var(--soft); border-bottom:1px solid var(--line); }
.eyebrow { display:inline-flex; align-items:center; gap:8px; padding:7px 13px; border-radius:999px; background:linear-gradient(135deg,#3b82f6,#1d4ed8); color:#fff; font-weight:800; font-size:11.5px; letter-spacing:1.1px; text-transform:uppercase; box-shadow:0 8px 18px rgba(47,107,255,.25); }
.blog-hero h1 { font-family:'SG', sans-serif; font-size:clamp(32px, 5vw, 48px); line-height:1.08; letter-spacing:-1.4px; margin:16px 0 12px; }
.blog-hero p { max-width:720px; margin:0; color:var(--text); font-size:18px; }
.blog-list { padding:36px 0 10px; }
.grid { display:grid; grid-template-columns:repeat(2, minmax(0,1fr)); gap:22px; margin-top:22px; }
.post-card { display:flex; flex-direction:column; background:#fff; border:1px solid var(--line); border-radius:20px; overflow:hidden; box-shadow:0 14px 34px rgba(15,30,70,.06); transition:transform .15s ease, box-shadow .15s ease; color:inherit; }
.post-card:hover { transform:translateY(-3px); box-shadow:0 20px 44px rgba(15,30,70,.11); text-decoration:none; }
.thumb { aspect-ratio:16/9; background:linear-gradient(135deg,#eaf1ff,#f7faff); overflow:hidden; border-bottom:1px solid var(--line); }
.thumb img { width:100%; height:100%; object-fit:cover; object-position:center; display:block; }
.post-card .body { padding:20px 22px 24px; display:flex; flex-direction:column; gap:10px; flex:1; }
.post-card h2, .post-card h3 { font-family:'SG', sans-serif; font-size:21px; line-height:1.25; letter-spacing:-.3px; margin:0; color:var(--ink); }
.post-card p { margin:0; color:var(--text); font-size:15px; flex:1; }
.meta { display:flex; flex-wrap:wrap; align-items:center; gap:8px 12px; color:var(--muted); font-size:13px; font-weight:600; }
.chip { display:inline-flex; align-items:center; padding:4px 10px; border-radius:999px; background:var(--soft); border:1px solid var(--line); color:#3c4c65; font-weight:700; font-size:12px; }
.featured { display:grid; grid-template-columns:1.05fr 1fr; background:#fff; border:1px solid var(--line); border-radius:24px; overflow:hidden; box-shadow:0 20px 48px rgba(15,30,70,.09); color:inherit; }
.featured:hover { text-decoration:none; }
.featured .thumb { aspect-ratio:auto; height:400px; min-height:0; border-bottom:0; border-right:1px solid var(--line); }
.featured .thumb img { object-position:center; }
.featured .body { padding:30px 32px; display:flex; flex-direction:column; gap:12px; justify-content:center; }
.featured h2 { font-family:'SG', sans-serif; font-size:30px; line-height:1.15; letter-spacing:-.7px; margin:0; color:var(--ink); }
.featured p { margin:0; color:var(--text); font-size:16px; }
.pill-row { display:flex; flex-wrap:wrap; gap:8px; }
.section-title { font-family:'SG', sans-serif; font-size:24px; letter-spacing:-.4px; margin:40px 0 4px; }
.sub { color:var(--muted); font-size:15px; margin:0; }

/* Post page */
.post-head { padding:34px 0 10px; background:linear-gradient(180deg, var(--soft), #fff); border-bottom:1px solid var(--line); }
.crumbs { display:flex; flex-wrap:wrap; align-items:center; gap:8px; font-size:13px; font-weight:700; color:var(--muted); margin-bottom:18px; }
.crumbs a { color:var(--muted); }
.crumbs span.sep { opacity:.5; }
.post-head h1 { font-family:'SG', sans-serif; font-size:clamp(30px, 4.6vw, 44px); line-height:1.1; letter-spacing:-1.2px; margin:0 0 14px; }
.dek { font-size:19px; color:var(--text); margin:0 0 20px; }
.byline { display:flex; flex-wrap:wrap; align-items:center; gap:8px 14px; padding:16px 0 22px; color:var(--muted); font-size:14px; font-weight:600; }
.avatar { width:36px; height:36px; border-radius:50%; background:linear-gradient(135deg,#3b82f6,#1d4ed8); color:#fff; display:inline-flex; align-items:center; justify-content:center; font-weight:800; font-size:13px; }
.byline strong { color:var(--ink); }
.article-wrap { padding:26px 0 30px; }
.prose { font-size:18px; line-height:1.78; color:#26354d; }
.prose > *:first-child { margin-top:0; }
.prose p { margin:0 0 20px; }
.prose h2 { font-family:'SG', sans-serif; font-size:29px; line-height:1.2; letter-spacing:-.6px; color:var(--ink); margin:44px 0 14px; }
.prose h3 { font-family:'SG', sans-serif; font-size:21px; line-height:1.3; letter-spacing:-.2px; color:var(--ink); margin:30px 0 10px; }
.prose ul, .prose ol { margin:0 0 22px; padding-left:24px; }
.prose li { margin:8px 0; }
.prose li::marker { color:var(--blue); font-weight:700; }
.prose strong { color:var(--ink); }
.prose a { font-weight:700; text-decoration:underline; text-decoration-color:rgba(47,107,255,.35); text-underline-offset:3px; }
.prose a:hover { text-decoration-color:var(--blue-dark); }
.prose figure { margin:30px 0; padding:16px; border:1px solid var(--line); border-radius:20px; background:#fbfdff; box-shadow:0 16px 36px rgba(15,30,70,.07); }
.prose figure img { display:block; max-width:100%; max-height:680px; width:auto; height:auto; margin:0 auto; border-radius:14px; }
.prose figcaption { margin-top:12px; text-align:center; color:var(--muted); font-size:14px; font-weight:600; line-height:1.5; }
.prose code { font-family:ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size:.88em; background:#eef3ff; color:#17347a; padding:2px 6px; border-radius:6px; }
.prose pre { background:#0b1220; color:#e6edf7; border-radius:16px; padding:20px 22px; overflow-x:auto; margin:26px 0; font-size:14.5px; line-height:1.6; box-shadow:0 16px 34px rgba(11,18,32,.16); }
.prose pre code { background:transparent; color:inherit; padding:0; font-size:inherit; }
.table-wrap { overflow-x:auto; margin:26px 0; border:1px solid var(--line); border-radius:16px; background:#fff; }
.prose table { width:100%; border-collapse:collapse; font-size:15.5px; line-height:1.5; min-width:520px; }
.prose th { text-align:left; background:var(--soft); color:var(--ink); font-weight:800; padding:12px 16px; border-bottom:1px solid var(--line); }
.prose td { padding:12px 16px; border-bottom:1px solid #e9effb; vertical-align:top; }
.prose tr:last-child td { border-bottom:0; }
.prose blockquote { margin:24px 0; padding:4px 20px; border-left:4px solid var(--blue); color:var(--text); font-style:italic; }

/* CTA + related */
.cta-box { margin:38px 0 10px; padding:28px 30px; border-radius:22px; background:linear-gradient(135deg,#0b1220 0%,#15264a 100%); color:#dbe6ff; box-shadow:0 22px 50px rgba(11,18,32,.20); }
.cta-box h2 { font-family:'SG', sans-serif; color:#fff; font-size:26px; letter-spacing:-.5px; margin:0 0 8px; }
.cta-box p { margin:0 0 18px; font-size:15.5px; color:#c6d5f5; }
.cta-row { display:flex; flex-wrap:wrap; gap:12px; }
.cta-box .btn-ghost { background:rgba(255,255,255,.08); color:#fff; border-color:rgba(255,255,255,.22); box-shadow:none; }
.cta-box .cta-note { margin:16px 0 0; font-size:12.5px; color:#9fb2d9; }
.related { margin:44px 0 10px; }
.related h2 { font-family:'SG', sans-serif; font-size:24px; letter-spacing:-.4px; margin:0 0 6px; color:var(--ink); }
.related .grid { margin-top:18px; }

footer.site { margin-top:46px; padding:28px 0 36px; border-top:1px solid var(--line); color:var(--muted); font-size:13.5px; font-weight:600; background:#fbfdff; }
footer.site .wrap { display:flex; flex-wrap:wrap; align-items:center; justify-content:space-between; gap:14px; }
footer.site nav { display:flex; flex-wrap:wrap; gap:18px; }
footer.site a { color:var(--muted); }
footer.site a:hover { color:var(--blue-dark); }

@media (max-width: 860px) {
  .navlinks { display:none; }
  .grid { grid-template-columns:1fr; }
  .featured { grid-template-columns:1fr; }
  .featured .thumb { height:auto; aspect-ratio:16/9; border-right:0; border-bottom:1px solid var(--line); }
  .featured h2 { font-size:25px; }
  .featured .body { padding:22px 22px 26px; }
}
@media (max-width: 640px) {
  .nav .btn span.long { display:none; }
  .post-head { padding-top:24px; }
  .prose { font-size:17px; }
  .prose h2 { font-size:25px; margin-top:36px; }
  .cta-box { padding:22px 20px; }
  .prose figure { padding:10px; }
  .byline { padding-bottom:18px; }
}
"""


def header_html(active: str = "") -> str:
    def cur(key: str) -> str:
        return ' aria-current="page"' if active == key else ""

    return f"""
<header class="site">
  <div class="wrap nav">
    <a class="brand" href="{LANDING}" aria-label="CountLens home">
      <img src="{ICON}" alt="CountLens app icon" width="38" height="38" />
      <span>CountLens</span>
    </a>
    <nav class="navlinks" aria-label="Main navigation">
      <a href="{LANDING}">Home</a>
      <a href="{LANDING}#features">Features</a>
      <a href="{LANDING}#screenshots">Screenshots</a>
      <a href="{LANDING}#pricing">Pricing</a>
      <a href="{BLOG_URL}"{cur("blog")}>Blog</a>
      <a href="{DEMO}">Live demo</a>
    </nav>
    <a class="btn btn-amber" href="{GUMROAD}" target="_blank" rel="noopener">Get CountLens <span class="long">— $18</span></a>
  </div>
</header>"""


def footer_html() -> str:
    return f"""
<footer class="site">
  <div class="wrap">
    <span>© 2026 CountLens · Built with Flutter for Android, iOS &amp; Web</span>
    <nav aria-label="Footer links">
      <a href="{LANDING}">CountLens home</a>
      <a href="{BLOG_URL}">Blog</a>
      <a href="{GUMROAD}" target="_blank" rel="noopener">Gumroad</a>
      <a href="{CODECANYON}" target="_blank" rel="noopener">CodeCanyon</a>
      <a href="{DEMO}" target="_blank" rel="noopener">Web demo</a>
      <a href="{APK}" target="_blank" rel="noopener">Android APK</a>
      <a href="mailto:vovokhan@gmail.com">Support</a>
    </nav>
  </div>
</footer>"""


def base_page(*, title: str, description: str, canonical: str, body: str, head_extra: str = "", og_type: str = "website", og_image: str = "", og_image_alt: str = "", published: str = "", modified: str = "", active: str = "", jsonld: list | None = None) -> str:
    og_image = og_image or f"{SITE}/landing/assets/cover.png"
    ld = ""
    for item in jsonld or []:
        ld += f'\n<script type="application/ld+json">{json.dumps(item, ensure_ascii=False)}</script>'
    article_meta = ""
    if og_type == "article":
        article_meta = f"""
<meta property="article:published_time" content="{published}" />
<meta property="article:modified_time" content="{modified or published}" />
<meta property="article:author" content="{AUTHOR}" />
<meta property="article:section" content="CountLens Guides" />"""
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(description)}" />
<meta name="author" content="{AUTHOR}" />
<meta name="robots" content="index, follow, max-image-preview:large" />
<link rel="canonical" href="{canonical}" />
<link rel="icon" type="image/png" href="{ICON}" />
<link rel="apple-touch-icon" href="{ICON}" />
<link rel="alternate" type="application/rss+xml" title="CountLens Blog" href="{BLOG_URL}feed.xml" />
<meta property="og:type" content="{og_type}" />
<meta property="og:site_name" content="CountLens Blog" />
<meta property="og:title" content="{html.escape(title)}" />
<meta property="og:description" content="{html.escape(description)}" />
<meta property="og:url" content="{canonical}" />
<meta property="og:image" content="{og_image}" />
<meta property="og:image:alt" content="{html.escape(og_image_alt or title)}" />
<meta property="og:locale" content="en_US" />{article_meta}
<meta name="twitter:card" content="summary_large_image" />
<meta name="twitter:title" content="{html.escape(title)}" />
<meta name="twitter:description" content="{html.escape(description)}" />
<meta name="twitter:image" content="{og_image}" />{head_extra}{ld}
<style>{CSS}</style>
</head>
<body>
{header_html(active)}
{body}
{footer_html()}
</body>
</html>
"""


def word_count(md_body: str) -> int:
    text = IMAGE_RE.sub(" ", md_body)
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"[#*_>`|\-]+", " ", text)
    return len(re.findall(r"\b[\w'’]+\b", text))


def read_minutes(words: int) -> int:
    return max(1, math.ceil(words / 200))


def fix_figures(md_body: str) -> str:
    def repl(m: re.Match) -> str:
        alt, url, caption = (html.escape(x.strip()) for x in m.groups())
        return (
            f'\n<figure>\n  <img src="{url}" alt="{alt}" loading="lazy" decoding="async" />\n'
            f"  <figcaption>{caption}</figcaption>\n</figure>\n"
        )

    return FIGURE_RE.sub(repl, md_body)


def md_to_html(md_text: str) -> str:
    md = markdown.Markdown(extensions=["extra", "sane_lists"], output_format="html")
    out = md.convert(md_text)
    out = out.replace("<table>", '<div class="table-wrap"><table>').replace("</table>", "</table></div>")
    return out


def plain_text(md_text: str) -> str:
    text = IMAGE_RE.sub(" ", md_text)
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    text = re.sub(r"[*_`>#|]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def parse_post(path: Path) -> dict:
    raw = path.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", raw, re.S)
    if not m:
        raise ValueError(f"{path.name}: missing front matter")
    meta = yaml.safe_load(m.group(1))
    body_md = m.group(2).strip()
    meta["body_md"] = body_md
    meta["slug"] = meta.get("slug") or path.stem
    meta["url"] = f"{BLOG_URL}{meta['slug']}/"
    meta["words"] = word_count(body_md)
    meta["minutes"] = read_minutes(meta["words"])
    first_img = IMAGE_RE.search(body_md)
    meta["thumb"] = meta.get("thumb") or (first_img.group(2) if first_img else meta.get("hero"))
    meta["thumb_is_portrait"] = "/screens/" in meta["thumb"]
    meta["tags"] = meta.get("tags") or []
    meta["date"] = PUBLISH_DATE
    meta["date_iso"] = f"{PUBLISH_DATE.isoformat()}T09:00:00+05:00"
    return meta


def extract_faq(body_md: str) -> list[dict]:
    m = re.search(r"^## Frequently asked questions\s*$\n(.*?)(?=^## |\Z)", body_md, re.M | re.S)
    if not m:
        return []
    section = m.group(1)
    parts = re.split(r"^### (.+?)\s*$\n", section, flags=re.M)
    faqs = []
    for i in range(1, len(parts) - 1, 2):
        q = parts[i].strip()
        a = plain_text(parts[i + 1])
        if q and a:
            faqs.append({"q": q, "a": a})
    return faqs


def post_card_html(post: dict, heading: str = "h3", show_excerpt: bool = True) -> str:
    thumb_cls = "thumb"
    tag_chips = "".join(f'<span class="chip">{html.escape(t)}</span>' for t in post["tags"][:3])
    heading_html = f'<{heading}>{html.escape(post["title"])}</{heading}>'
    return f"""
<a class="post-card" href="{post['url']}">
  <div class="{thumb_cls}"><img src="{post['thumb']}" alt="{html.escape(post['hero_alt'])}" loading="lazy" decoding="async" /></div>
  <div class="body">
    <div class="meta"><span>{post['date'].strftime('%b %d, %Y')}</span><span>·</span><span>{post['minutes']} min read</span></div>
    {heading_html}
    {f'<p>{html.escape(post["description"])}</p>' if show_excerpt else ''}
    <div class="pill-row">{tag_chips}</div>
  </div>
</a>"""


def build_index(posts: list[dict]) -> str:
    featured = posts[0]
    rest = posts[1:]
    featured_thumb = "thumb"
    body = f"""
<main>
  <section class="blog-hero">
    <div class="wrap">
      <span class="eyebrow">CountLens Blog</span>
      <h1>Counting objects with your camera, Flutter &amp; the lessons in between</h1>
      <p>Practical guides on counting coins, pipes, pills and inventory with your phone camera, how CountLens works under the hood, and what we learned shipping a Flutter app on CodeCanyon, Gumroad and Product Hunt.</p>
    </div>
  </section>
  <section class="blog-list">
    <div class="wrap">
      <a class="featured" href="{featured['url']}">
        <div class="{featured_thumb}"><img src="{featured['thumb']}" alt="{html.escape(featured['hero_alt'])}" /></div>
        <div class="body">
          <div class="meta"><span class="chip">Featured guide</span><span>{featured['date'].strftime('%b %d, %Y')}</span><span>·</span><span>{featured['minutes']} min read</span></div>
          <h2>{html.escape(featured['title'])}</h2>
          <p>{html.escape(featured['description'])}</p>
          <div class="pill-row">{''.join(f'<span class="chip">{html.escape(t)}</span>' for t in featured['tags'])}</div>
        </div>
      </a>
      <h2 class="section-title">Latest articles</h2>
      <p class="sub">Ten guides — {sum(p['words'] for p in posts):,} words on camera object counting, Flutter and selling source code.</p>
      <div class="grid">
        {''.join(post_card_html(p) for p in rest)}
      </div>
    </div>
  </section>
</main>"""

    item_list = {
        "@context": "https://schema.org",
        "@type": "ItemList",
        "name": "CountLens Blog articles",
        "itemListElement": [
            {"@type": "ListItem", "position": i + 1, "url": p["url"], "name": p["title"]}
            for i, p in enumerate(posts)
        ],
    }
    blog_ld = {
        "@context": "https://schema.org",
        "@type": "Blog",
        "name": "CountLens Blog",
        "url": BLOG_URL,
        "description": "Guides on counting objects with your camera, Flutter development and selling source code.",
        "publisher": {"@type": "Organization", "name": "CountLens", "logo": {"@type": "ImageObject", "url": ICON}},
        "blogPost": [
            {"@type": "BlogPosting", "headline": p["title"], "url": p["url"], "datePublished": p["date_iso"], "author": {"@type": "Person", "name": AUTHOR}}
            for p in posts
        ],
    }
    return base_page(
        title="CountLens Blog — Camera Object Counting, Flutter & Source Code Guides",
        description="Guides on counting objects with your camera, how CountLens works without TensorFlow, Flutter tutorials, and lessons from selling a Flutter app on CodeCanyon.",
        canonical=BLOG_URL,
        body=body,
        og_image=f"{SITE}/landing/assets/cover.png",
        og_image_alt="CountLens — Flutter object counting app",
        active="blog",
        jsonld=[blog_ld, item_list],
    )


def build_post(post: dict, by_slug: dict[str, dict]) -> str:
    body_html = md_to_html(fix_figures(post["body_md"]))
    faqs = extract_faq(post["body_md"])
    related = [by_slug[s] for s in RELATED.get(post["slug"], []) if s in by_slug][:3]
    if len(related) < 3:
        for p in by_slug.values():
            if p["slug"] != post["slug"] and p not in related:
                related.append(p)
            if len(related) == 3:
                break

    cta = f"""
<section class="cta-box" aria-label="Try CountLens">
  <h2>Count anything in one shot</h2>
  <p>Try a live count in your browser for free, or get the complete Flutter source code (Android, iOS &amp; Web), buyer docs and annotated slides for $18 one-time.</p>
  <div class="cta-row">
    <a class="btn btn-amber" href="{GUMROAD}" target="_blank" rel="noopener">Buy source code — $18</a>
    <a class="btn btn-ghost" href="{DEMO}" target="_blank" rel="noopener">Try the live web demo →</a>
    <a class="btn btn-ghost" href="{APK}" target="_blank" rel="noopener">Download Android APK</a>
  </div>
  <p class="cta-note">Also on <a href="{CODECANYON}" target="_blank" rel="noopener" style="color:#dbe6ff;text-decoration:underline">CodeCanyon</a> (Regular License $18) · No paywall, no ads, no sign-up · Optional Gemini AI usage may add costs beyond the purchase price.</p>
</section>"""

    related_html = ""
    if related:
        related_html = f"""
<section class="related" aria-label="Related articles">
  <h2>Keep reading</h2>
  <div class="grid">
    {''.join(post_card_html(p) for p in related)}
  </div>
</section>"""

    body = f"""
<main>
  <article>
    <header class="post-head">
      <div class="narrow">
        <nav class="crumbs" aria-label="Breadcrumb">
          <a href="{BLOG_URL}">Blog</a><span class="sep">/</span>
          <a href="{BLOG_URL}#articles">Guides</a><span class="sep">/</span>
          <span>{html.escape(post['primary_keyword'])}</span>
        </nav>
        <h1>{html.escape(post['title'])}</h1>
        <p class="dek">{html.escape(post['description'])}</p>
      </div>
      <div class="narrow">
        <div class="byline">
          <span class="avatar" aria-hidden="true">UW</span>
          <span>By <strong>{AUTHOR}</strong></span>
          <span>·</span>
          <time datetime="{post['date'].isoformat()}">{post['date'].strftime('%B %d, %Y')}</time>
          <span>·</span>
          <span>{post['minutes']} min read</span>
          {''.join(f'<span class="chip">{html.escape(t)}</span>' for t in post['tags'])}
        </div>
      </div>
    </header>
    <div class="article-wrap">
      <div class="narrow">
        <div class="prose">
{body_html}
        </div>
        {cta}
        {related_html}
      </div>
    </div>
  </article>
</main>"""

    article_ld = {
        "@context": "https://schema.org",
        "@type": "BlogPosting",
        "headline": post["title"],
        "description": post["description"],
        "image": [post["hero"]],
        "datePublished": post["date_iso"],
        "dateModified": post["date_iso"],
        "inLanguage": "en-US",
        "mainEntityOfPage": {"@type": "WebPage", "@id": post["url"]},
        "url": post["url"],
        "wordCount": post["words"],
        "keywords": [post["primary_keyword"], *post.get("secondary_keywords", [])],
        "articleSection": "CountLens Guides",
        "author": {"@type": "Person", "name": AUTHOR, "url": "https://umerwaqas92.github.io/countlens/"},
        "publisher": {
            "@type": "Organization",
            "name": "CountLens",
            "logo": {"@type": "ImageObject", "url": ICON},
        },
    }
    breadcrumbs_ld = {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "CountLens", "item": LANDING},
            {"@type": "ListItem", "position": 2, "name": "Blog", "item": BLOG_URL},
            {"@type": "ListItem", "position": 3, "name": post["title"], "item": post["url"]},
        ],
    }
    jsonld = [article_ld, breadcrumbs_ld]
    if faqs:
        jsonld.append({
            "@context": "https://schema.org",
            "@type": "FAQPage",
            "mainEntity": [
                {"@type": "Question", "name": f["q"], "acceptedAnswer": {"@type": "Answer", "text": f["a"]}}
                for f in faqs
            ],
        })

    head_extra = ""
    for t in post["tags"]:
        head_extra += f'\n<meta property="article:tag" content="{html.escape(t)}" />'
    # Keep the page title identical to the story title: Medium's importer uses the
    # page title / og:title as the imported story title.
    meta_title = post["title"]

    return base_page(
        title=meta_title,
        description=post["description"],
        canonical=post["url"],
        body=body,
        og_type="article",
        og_image=post["hero"],
        og_image_alt=post["hero_alt"],
        published=post["date_iso"],
        modified=post["date_iso"],
        active="blog",
        jsonld=jsonld,
        head_extra=head_extra,
    )


def build_rss(posts: list[dict]) -> str:
    pub_dt = datetime(2026, 12, 23, 9, 0, tzinfo=timezone.utc)  # placeholder; replaced below
    # Use a fixed +05:00 timestamp converted to UTC for RFC 822.
    from datetime import timedelta

    pub_dt = datetime(2026, 12, 23, 9, 0, tzinfo=timezone(timedelta(hours=5))).astimezone(timezone.utc)
    items = []
    for p in posts:
        items.append(f"""    <item>
      <title>{xml_escape(p['title'])}</title>
      <link>{p['url']}</link>
      <guid isPermaLink="true">{p['url']}</guid>
      <pubDate>{format_datetime(pub_dt)}</pubDate>
      <dc:creator>{xml_escape(AUTHOR)}</dc:creator>
      <description>{xml_escape(p['description'])}</description>
    </item>""")
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>CountLens Blog</title>
    <link>{BLOG_URL}</link>
    <atom:link href="{BLOG_URL}feed.xml" rel="self" type="application/rss+xml" />
    <description>Guides on camera object counting, Flutter development and selling source code.</description>
    <language>en-us</language>
    <lastBuildDate>{format_datetime(pub_dt)}</lastBuildDate>
{chr(10).join(items)}
  </channel>
</rss>
"""


def build_sitemap(posts: list[dict]) -> str:
    urls = [
        (BLOG_URL, "1.0", "weekly"),
        (LANDING, "1.0", "weekly"),
        (DEMO, "0.8", "monthly"),
    ]
    for p in posts:
        urls.append((p["url"], "0.9", "monthly"))
    entries = "\n".join(
        f"  <url>\n    <loc>{u}</loc>\n    <lastmod>{PUBLISH_DATE.isoformat()}</lastmod>\n    <changefreq>{freq}</changefreq>\n    <priority>{prio}</priority>\n  </url>"
        for u, prio, freq in urls
    )
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
{entries}
</urlset>
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(HERE / "dist"), help="Site root to write into (creates <out>/blog)")
    args = ap.parse_args()
    out_root = Path(args.out)
    blog_out = out_root / "blog"

    files = sorted(POSTS_DIR.glob("*.md"))
    posts = [parse_post(p) for p in files]
    order = {slug: i for i, slug in enumerate(SLUG_ORDER)}
    posts.sort(key=lambda p: (order.get(p["slug"], 999), p["slug"]))
    by_slug = {p["slug"]: p for p in posts}
    missing = [s for s in SLUG_ORDER if s not in by_slug]
    if missing:
        print("WARNING missing posts:", ", ".join(missing))

    if blog_out.exists():
        shutil.rmtree(blog_out)
    blog_out.mkdir(parents=True)

    # diagrams / images used by posts
    if ASSETS_DIR.exists():
        shutil.copytree(ASSETS_DIR, blog_out / "assets")

    (blog_out / "index.html").write_text(build_index(posts), encoding="utf-8")
    for p in posts:
        d = blog_out / p["slug"]
        d.mkdir()
        (d / "index.html").write_text(build_post(p, by_slug), encoding="utf-8")

    (blog_out / "feed.xml").write_text(build_rss(posts), encoding="utf-8")
    (blog_out / "sitemap.xml").write_text(build_sitemap(posts), encoding="utf-8")
    (blog_out / ".nojekyll").write_text("", encoding="utf-8")

    print(f"Built {len(posts)} posts + index into {blog_out}")
    for p in posts:
        print(f"  {p['slug']}: {p['words']} words, {p['minutes']} min")


if __name__ == "__main__":
    main()
