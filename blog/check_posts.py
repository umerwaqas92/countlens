#!/usr/bin/env python3
"""Validate CountLens blog posts before publishing.

    /usr/bin/python3 blog/check_posts.py
"""
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
POSTS = Path(__file__).resolve().parent / "posts"

ALLOWED_IMAGE_BASES = (
    "https://umerwaqas92.github.io/countlens/landing/assets/screens/",
    "https://umerwaqas92.github.io/countlens/landing/assets/screenshots/",
    "https://umerwaqas92.github.io/countlens/blog/assets/",
)
REQUIRED_KEYS = [
    "title", "slug", "description", "primary_keyword", "secondary_keywords",
    "tags", "medium_tags", "platform", "hero", "hero_alt",
]
SLUGS = [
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
IMAGE_RE = re.compile(r"!\[([^\]]*)\]\(([^)\s]+)\)")
BAD_PHRASES = [
    "if you searched for", "searching for count", "looking for count",
    "as an ai", "in today's fast-paced", "click here", "lorem ipsum", "todo",
]


def parse(path: Path):
    text = path.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    if not m:
        raise ValueError("missing or malformed front matter")
    meta = yaml.safe_load(m.group(1))
    body = m.group(2).strip()
    return meta, body


def word_count(body: str) -> int:
    text = IMAGE_RE.sub(" ", body)
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"[#*_>`|\-]+", " ", text)
    return len(re.findall(r"\b[\w'’]+\b", text))


def check(path: Path, problems: list[str]):
    meta, body = parse(path)
    name = path.stem

    def err(msg):
        problems.append(f"{name}: {msg}")

    for key in REQUIRED_KEYS:
        if not meta.get(key):
            err(f"missing front matter key '{key}'")

    if meta.get("slug") != name:
        err(f"slug '{meta.get('slug')}' does not match filename")
    if meta.get("platform") not in ("medium", "devto"):
        err(f"platform must be medium or devto, got {meta.get('platform')!r}")

    desc = str(meta.get("description", ""))
    if not (150 <= len(desc) <= 160):
        err(f"description length is {len(desc)} (need 150-160): {desc!r}")

    tags = meta.get("tags") or []
    if not (isinstance(tags, list) and len(tags) == 4 and all(re.fullmatch(r"[a-z0-9]+", str(t)) for t in tags)):
        err(f"tags must be 4 lowercase alphanumeric tags, got {tags!r}")

    mtags = meta.get("medium_tags") or []
    if not (isinstance(mtags, list) and len(mtags) == 5):
        err(f"medium_tags must be 5 tags, got {mtags!r}")

    # Body structure
    if re.search(r"^#\s", body, re.M):
        err("body contains an H1 heading")
    h2 = re.findall(r"^##\s+(.+)$", body, re.M)
    if len(h2) < 4:
        err(f"only {len(h2)} H2 sections")
    if "frequently asked questions" not in " ".join(h2).lower():
        err("missing FAQ H2 section")
    faq_idx = next((i for i, h in enumerate(h2) if "frequently asked questions" in h.lower()), None)
    if faq_idx is not None:
        faq_chunk = body.split(h2[faq_idx], 1)[1]
        nxt = re.search(r"\n##\s", faq_chunk)
        if nxt:
            faq_chunk = faq_chunk[: nxt.start()]
        qs = re.findall(r"^###\s+.+\?[ \t]*$", faq_chunk, re.M)
        if len(qs) < 4:
            err(f"FAQ has {len(qs)} questions (need 4-5)")

    words = word_count(body)
    if not (1000 <= words <= 1700):
        err(f"body word count {words} outside 1000-1700")

    pk = meta.get("primary_keyword", "")
    # keyword check is informational: count exact and loose variants
    pk_lower = pk.lower()
    low = body.lower()
    exact = len(re.findall(re.escape(pk_lower), low))
    if exact == 0:
        # allow natural variants (for example "count objects in a photo on Android"),
        # as long as every content word of the keyword appears in the body.
        content_words = [t for t in re.findall(r"[a-z0-9]+", pk_lower) if len(t) > 2]
        absent = [t for t in content_words if t not in low]
        if absent:
            err(f"primary keyword {pk!r} never appears verbatim in body and words {absent} are missing")
    if exact > 8:
        err(f"primary keyword {pk!r} appears {exact} times (stuffing risk)")

    low = body.lower()
    for phrase in BAD_PHRASES:
        if phrase in low:
            err(f"contains awkward/blocked phrase: {phrase!r}")

    # Intro check: keyword-ish near start
    intro = body[:1200].lower()
    first_words = intro.split()[:100]
    first_100 = " ".join(first_words)
    tokens = [t for t in re.findall(r"[a-z0-9]+", pk_lower) if len(t) > 2]
    # require the main content words of the keyword to appear in the first 100 words
    missing = [t for t in tokens if t not in ("in", "a", "on", "an") and t not in first_100]
    if len(missing) > 1:
        err(f"primary keyword words {missing} missing from first 100 words")

    # Images
    imgs = IMAGE_RE.findall(body)
    if not (2 <= len(imgs) <= 5):
        err(f"has {len(imgs)} images (need 2-4, max 5)")
    for alt, url in imgs:
        if not url.startswith(ALLOWED_IMAGE_BASES):
            err(f"image URL not in allowed bank: {url}")
        if not alt.strip() or len(alt.strip()) < 12:
            err(f"image alt text too short for {url}")
    # captions: each image line followed by italic caption within 2 lines
    lines = body.splitlines()
    for i, line in enumerate(lines):
        if IMAGE_RE.search(line):
            following = "\n".join(lines[i + 1 : i + 3]).strip()
            if not re.match(r"^\*(?!\*).+\*$", following.splitlines()[0].strip() if following else ""):
                err(f"image on body line {i + 1} missing italic caption below it")

    # Links
    if "https://umerwaqas92.github.io/countlens/landing/" not in body:
        err("missing landing page link")
    if "https://umerwaqas92.github.io/countlens/)" not in body and "https://umerwaqas92.github.io/countlens/ " not in body:
        # allow link with trailing slash in markdown
        if "](https://umerwaqas92.github.io/countlens/)" not in body:
            err("missing live web demo link")
    blog_links = re.findall(r"https://umerwaqas92\.github\.io/countlens/blog/([a-z0-9\-]+)/", body)
    blog_links = [s for s in blog_links if s != "assets"]
    if len(set(blog_links)) < 2:
        err(f"needs at least 2 internal blog links, found {sorted(set(blog_links))}")
    for slug in blog_links:
        if slug not in SLUGS:
            err(f"unknown internal blog slug: {slug}")
        if slug == name:
            err("links to itself")

    # Required platform/buyer links
    if meta.get("platform") == "medium" and meta.get("slug") in ("count-objects-in-a-photo-android", "things-you-can-count-with-your-camera", "countlens-flutter-object-counting-app", "count-coins-from-photo", "why-chatgpt-miscounts-objects"):
        if "codecanyon.net/item/countlens" not in body:
            err("missing CodeCanyon link")
    if meta.get("slug") in ("flutter-object-counting-app-source-code", "sell-flutter-app-on-codecanyon", "count-objects-without-tensorflow", "store-gemini-api-key-flutter-secure-storage", "codecanyon-soft-rejection-fixes"):
        if "codecanyon.net/item/countlens" not in body:
            err("missing CodeCanyon link")
    # CodeCanyon / Gumroad link targets
    if "gumroad.com/l/countlens-flutter-object-counting-app" not in body:
        err("missing Gumroad link")

    # Gemini disclosure (accept the exact phrase or a clearly equivalent wording)
    if "gemini" in low:
        disclosure_ok = (
            "additional usage costs" in low
            or ("costs beyond" in low and "purchase price" in low)
            or ("cost extra" in low and "purchase" in low)
        )
        if not disclosure_ok:
            err("mentions Gemini without the cost disclosure sentence")

    # Forbidden price claims (the soft-rejection story legitimately mentions the old 1400x900 size)
    if "1400" in body and name != "codecanyon-soft-rejection-fixes":
        err("mentions 1400 (stale slide size?)")

    return meta, body, words, exact


def main():
    paths = sorted(POSTS.glob("*.md"))
    problems: list[str] = []
    print(f"Found {len(paths)} posts\n")
    for p in paths:
        try:
            meta, body, words, exact = check(p, problems)
            print(f"- {p.stem}: {words} words, keyword x{exact}, {len(IMAGE_RE.findall(body))} images, desc {len(meta['description'])} chars, platform {meta['platform']}")
        except Exception as e:
            problems.append(f"{p.stem}: ERROR {e}")
    missing = [s for s in SLUGS if not (POSTS / f"{s}.md").exists()]
    if missing:
        print("\nNot written yet:", ", ".join(missing))
    if problems:
        print("\nPROBLEMS:")
        for pr in problems:
            print("  -", pr)
        return 1
    print("\nAll checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
