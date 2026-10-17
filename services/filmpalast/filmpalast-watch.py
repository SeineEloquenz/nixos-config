"""Notify via ntfy when new bookable English showings of a film appear at Filmpalast am ZKM."""

import gzip
import json
import os
import re
import sys
import time
import urllib.request
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

SITE = "https://filmpalast.net/"
ENGLISH_ATTRIBUTES = {"englisch", "ov", "omu", "ome"}
WEEKDAYS = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
BERLIN = ZoneInfo("Europe/Berlin")


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "filmpalast-watch (personal showtime notifier)"})
    with urllib.request.urlopen(request, timeout=60) as response:
        body = response.read()
    # The site sends gzip even when the request does not accept it.
    if body[:2] == b"\x1f\x8b":
        body = gzip.decompress(body)
    return body.decode("utf-8")


def program(html):
    script = re.search(r'<script id="pmkino-frontpage-script-js-extra"[^>]*>(.*?)</script>', html, re.S)
    if not script:
        raise RuntimeError("program data not found on the page")
    text = script.group(1)
    data, _ = json.JSONDecoder().raw_decode(text[text.index("{"):])
    return data


def is_english(movie):
    attributes = {a["id"].lower() for a in movie.get("technologyAttributes") or []}
    title = movie.get("titleDisplay") or movie.get("title") or ""
    return bool(attributes & ENGLISH_ATTRIBUTES) or re.search(r"\b(OV|OmU|OmeU)\b", title) is not None


def has_attribute(performance, movie, attribute):
    attributes = performance.get("attributes") or movie.get("technologyAttributes") or []
    return attribute in {a["id"].lower() for a in attributes}


def bookable(data, match, attribute=None):
    api = data["apiData"]
    movies = {**api["movies"]["items"], **api.get("extraMovies", {}).get("items", {})}
    times = api.get("movieTimes", {}).get("items", {})
    performances = api.get("performances", {}).get("items", {})
    routes = data.get("routesData", {}).get("movies", {}).get("items", {})
    now = time.time() * 1000
    found = {}
    for pk, movie in movies.items():
        titles = f"{movie.get('title')} {movie.get('origTitle')}".lower()
        if match.lower() not in titles or not is_english(movie):
            continue
        if not times.get(pk, {}).get("purchasablePerformances"):
            continue
        link = routes.get(pk, {}).get("uri_list", {}).get("de", SITE)
        for ref in movie.get("performances", []):
            performance = performances.get(ref)
            if not performance or not performance.get("timeUtc"):
                continue
            if attribute and not has_attribute(performance, movie, attribute):
                continue
            limits = performance.get("limitations") or {}
            if limits.get("purchaseFrom") and limits["purchaseFrom"] > now:
                continue
            if limits.get("purchaseUntil") and limits["purchaseUntil"] < now:
                continue
            found.setdefault(ref, {
                "title": movie.get("titleDisplay") or movie.get("title"),
                "time": performance["timeUtc"] / 1000,
                "theatre": performance.get("theatreName") or "",
                "link": link,
            })
    return found


def describe(show):
    start = datetime.fromtimestamp(show["time"], BERLIN)
    return f"{WEEKDAYS[start.weekday()]} {start:%d.%m. %H:%M}, {show['theatre']}"


def notify(topic_url, shows):
    lines = [f"{show['title']}: {describe(show)}" for show in sorted(shows, key=lambda s: s["time"])]
    request = urllib.request.Request(
        topic_url,
        data="\n".join(lines).encode(),
        headers={
            "Title": "Tickets bookable at Filmpalast",
            "Click": shows[0]["link"],
            "Tags": "movie_camera",
        },
    )
    urllib.request.urlopen(request, timeout=30).close()


def main():
    match = os.environ.get("FILMPALAST_MATCH", "Dune: Part Three")
    attribute = os.environ.get("FILMPALAST_ATTRIBUTE", "").lower() or None
    topic_url = f"{os.environ.get('NTFY_SERVER', 'https://ntfy.sh').rstrip('/')}/{os.environ['NTFY_TOPIC']}"
    state_file = Path(os.environ.get("STATE_DIRECTORY", ".")) / "notified.json"

    notified = set(json.loads(state_file.read_text())) if state_file.exists() else set()
    shows = bookable(program(fetch(SITE)), match, attribute)
    new = [show for ref, show in shows.items() if ref not in notified]
    kind = f"English {attribute}" if attribute else "English"
    print(f"{len(shows)} bookable {kind} showings of {match}, {len(new)} new")
    if new:
        notify(topic_url, new)
        state_file.write_text(json.dumps(sorted(notified | shows.keys())))


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"filmpalast-watch failed: {error}", file=sys.stderr)
        sys.exit(1)
