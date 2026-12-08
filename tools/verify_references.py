"""Verify bibliographic references embedded in Modelica Documentation.

This is a lightweight, no-dependency (stdlib-only) helper intended to:
  - query Crossref for likely canonical metadata (DOI/title/authors/journal)
  - check if referenced URLs resolve

It prints a human-readable summary to stdout.
"""

from __future__ import annotations

import json
import sys
import urllib.parse
import urllib.request
from dataclasses import dataclass
from typing import Any, Iterable


UA = "CryogenicHeatExchange/1.0 (mailto:devnull@example.com)"


def _http_json(url: str) -> dict[str, Any]:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


def crossref_work(doi: str) -> dict[str, Any]:
    return _http_json(f"https://api.crossref.org/works/{urllib.parse.quote(doi)}")["message"]


def crossref_search_biblio(query: str, rows: int = 3) -> list[dict[str, Any]]:
    qs = urllib.parse.urlencode({"query.bibliographic": query, "rows": str(rows)})
    return _http_json(f"https://api.crossref.org/works?{qs}")["message"]["items"]


def crossref_search_title(query: str, rows: int = 3) -> list[dict[str, Any]]:
    qs = urllib.parse.urlencode({"query.title": query, "rows": str(rows)})
    return _http_json(f"https://api.crossref.org/works?{qs}")["message"]["items"]


def http_status(url: str) -> int | None:
    # Some servers dislike HEAD; try HEAD then fall back to GET with small range.
    try:
        req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": UA})
        with urllib.request.urlopen(req, timeout=30) as resp:
            return int(getattr(resp, "status", 200))
    except Exception:
        try:
            req = urllib.request.Request(
                url,
                method="GET",
                headers={"User-Agent": UA, "Range": "bytes=0-0"},
            )
            with urllib.request.urlopen(req, timeout=30) as resp:
                return int(getattr(resp, "status", 200))
        except Exception:
            return None


def _first(items: Iterable[dict[str, Any]]) -> dict[str, Any] | None:
    for i in items:
        return i
    return None


def format_work(work: dict[str, Any]) -> str:
    title = (work.get("title") or [""])[0]
    authors = "; ".join(
        [
            (f"{a.get('given', '').strip()} {a.get('family', '').strip()}").strip()
            for a in (work.get("author") or [])
        ]
    )
    journal = (work.get("container-title") or [""])[0]
    vol = work.get("volume", "")
    issue = work.get("issue", "")
    pages = work.get("page", "")
    year = None
    try:
        year = work.get("issued", {}).get("date-parts", [[None]])[0][0]
    except Exception:
        year = None
    doi = work.get("DOI", "")
    url = work.get("URL", "")
    return (
        f"{authors} | {title} | {journal} {vol}({issue}) {pages} ({year}) | DOI {doi} | {url}"
    )


@dataclass(frozen=True)
class RefCheck:
    label: str
    kind: str  # doi | biblio | title | url
    query: str


CHECKS: list[RefCheck] = [
    RefCheck(
        label="Watson & Robinson (1961) ASME Journal of Heat Transfer",
        kind="doi",
        query="10.1115/1.3683651",
    ),
    RefCheck(
        label="Ho; Powell; Liley (1972) J. Phys. Chem. Ref. Data 1 p279",
        kind="biblio",
        query="C.Y. Ho R.W. Powell P.E. Liley 1972 J. Phys. Chem. Ref. Data 1 279",
    ),
    RefCheck(
        label="Filoni; Rocchini (1987) High Temperatures-High Pressures 19 p381",
        kind="biblio",
        query="Filoni Rocchini 1987 High Temperatures-High Pressures 19 381",
    ),
    RefCheck(
        label="Tye; Hayden; Spinney (1972) High Temperatures-High Pressures 4 p503",
        kind="biblio",
        query="Tye Hayden Spinney 1972 High Temperatures-High Pressures 4 503",
    ),
    RefCheck(
        label="Umezawa; Ishikawa (1992) Cryogenics 32(10) p873",
        kind="biblio",
        query="Umezawa Ishikawa 1992 Cryogenics 32 10 873",
    ),
    RefCheck(
        label="Deem; Wood; Lucks (1958) Trans. Metall. Soc. AIME 212 p520",
        kind="biblio",
        query="Deem Wood Lucks 1958 Trans. Metall. Soc. AIME 212 520",
    ),
    RefCheck(
        label="Roberts; Tainsh; White (1982) Cryogenics p566",
        kind="biblio",
        query="Roberts Tainsh White 1982 Cryogenics 566",
    ),
    RefCheck(
        label="NIST Cryogenics Technologies Group (legacy site)",
        kind="url",
        query="http://cryogenics.nist.gov/",
    ),
]


def main() -> int:
    print(f"User-Agent: {UA}")
    for chk in CHECKS:
        print("\n==", chk.label)
        try:
            if chk.kind == "doi":
                w = crossref_work(chk.query)
                print("Crossref:", format_work(w))
            elif chk.kind == "biblio":
                items = crossref_search_biblio(chk.query, rows=3)
                w = _first(items)
                if not w:
                    print("Crossref: NOT FOUND")
                else:
                    print("Crossref top hit:", format_work(w))
            elif chk.kind == "title":
                items = crossref_search_title(chk.query, rows=3)
                w = _first(items)
                if not w:
                    print("Crossref: NOT FOUND")
                else:
                    print("Crossref top hit:", format_work(w))
            elif chk.kind == "url":
                st = http_status(chk.query)
                print(f"HTTP status: {st}")
            else:
                print(f"Unsupported kind: {chk.kind}")
        except Exception as e:
            print("ERROR:", repr(e))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
