"""Notify via ntfy when products matching a name come back in stock at AstroVials, Serapharma or Symphony Labs."""

import gzip
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

USER_AGENT = "restock-watch (personal restock notifier)"


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=20) as response:
        body = response.read()
    if body[:2] == b"\x1f\x8b":
        body = gzip.decompress(body)
    return body.decode("utf-8")


def matches(name, match):
    return all(word in name.lower() for word in match.lower().split())


def astrovials(match):
    base = "https://astrovials.com"
    shop = fetch(f"{base}/en/shop")
    slugs = sorted(set(re.findall(r'href="/en/shop/([a-z0-9-]+)"', shop)))
    products = []
    for slug in slugs:
        if not matches(slug.replace("-", " "), match):
            continue
        page = fetch(f"{base}/en/shop/{slug}").replace('\\"', '"')
        record = re.search(r'\{"productId":"[^"]+","slug":"' + re.escape(slug) + r'"[^{}]*\}', page)
        if not record:
            raise RuntimeError(f"no product data on the {slug} page")
        data = json.loads(record.group(0))
        products.append({
            "key": f"astrovials:{slug}",
            "name": f"AstroVials {data['name']}",
            "in_stock": data.get("stock", 0) > 0,
            "detail": f"{data['stock']} left, {data['priceCents'] / 100:.2f} {data.get('currency', 'EUR')}",
            "link": f"{base}/en/shop/{slug}",
        })
    if not products:
        raise RuntimeError("no matching products in the shop")
    return products


def serapharma(match):
    query = urllib.parse.quote(match)
    items = json.loads(fetch(f"https://serapharma.net/wp-json/wc/store/v1/products?search={query}&per_page=100"))
    products = [{
        "key": f"serapharma:{item['id']}",
        "name": f"Serapharma {item['name']}",
        "in_stock": bool(item.get("is_in_stock")) and bool(item.get("is_purchasable")),
        "detail": item.get("stock_availability", {}).get("text") or "in stock",
        "link": item["permalink"],
    } for item in items if matches(item["name"], match)]
    if not products:
        raise RuntimeError("no matching products in the store API")
    return products


def symphonylabs(match):
    items = json.loads(fetch("https://symphonylabs.cc/api/products"))["products"]
    products = []
    for item in items:
        if not matches(item["name"], match) or item.get("hidden") or "EU" not in (item.get("allowed_regions") or []):
            continue
        available = (item.get("stock_eu") or 0) + ((item.get("stock") or 0) if item.get("fulfill_eu_from_us") else 0)
        price = item.get("price_eu") or item.get("price")
        products.append({
            "key": f"symphonylabs:{item['id']}",
            "name": f"Symphony Labs {item['name']}",
            "in_stock": available > 0,
            "detail": f"{available} available for the EU, {price} EUR",
            "link": "https://symphonylabs.cc/",
        })
    if not products:
        raise RuntimeError("no matching products offered in the EU")
    return products


def is_outage(error):
    """Whether an error means the shop is down, rather than something we need to fix."""
    if isinstance(error, urllib.error.HTTPError):
        return error.code >= 500 or error.code == 429
    return isinstance(error, (urllib.error.URLError, TimeoutError, ConnectionError))


def merge_state(previous, current, failed_shops):
    """Shops that failed keep their last known state, the rest is replaced by this run."""
    kept = {key: in_stock for key, in_stock in previous.items() if key.split(":")[0] in failed_shops}
    return kept | {key: p["in_stock"] for key, p in current.items()}


def notify(topic_url, restocked):
    request = urllib.request.Request(
        topic_url,
        data="\n".join(f"{p['name']}: {p['detail']}" for p in restocked).encode(),
        headers={
            "Title": "Back in stock",
            "Click": restocked[0]["link"],
            "Tags": "syringe",
            "Priority": "high",
        },
    )
    urllib.request.urlopen(request, timeout=30).close()


def main():
    match = os.environ.get("RESTOCK_MATCH", "estradiol enanthate")
    topic_url = f"{os.environ.get('NTFY_SERVER', 'https://ntfy.sh').rstrip('/')}/{os.environ['NTFY_TOPIC']}"
    state_file = Path(os.environ.get("STATE_DIRECTORY", ".")) / "stock.json"
    previous = json.loads(state_file.read_text()) if state_file.exists() else {}

    shops = (astrovials, serapharma, symphonylabs)
    current, failed, down, failed_shops = {}, False, 0, set()
    for shop in shops:
        try:
            for product in shop(match):
                current[product["key"]] = product
        except Exception as error:
            failed_shops.add(shop.__name__)
            if is_outage(error):
                down += 1
                print(f"{shop.__name__} unreachable: {error}", file=sys.stderr)
            else:
                failed = True
                print(f"{shop.__name__} failed: {error}", file=sys.stderr)
    # A single shop being down is their problem; all of them at once points
    # to our network.
    if down == len(shops):
        failed = True

    restocked = [p for key, p in current.items() if p["in_stock"] and not previous.get(key)]
    for product in current.values():
        print(f"{product['name']}: {'in stock' if product['in_stock'] else 'sold out'}")
    if restocked:
        notify(topic_url, restocked)
    state_file.write_text(json.dumps(merge_state(previous, current, failed_shops), sort_keys=True))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
