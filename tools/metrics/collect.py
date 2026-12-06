"""Collecte hebdomadaire des indicateurs de Template Game, en lecture seule.

Chaque source est facultative : si ses accès manquent, elle est notée « non configurée »
et le rapport est quand même produit. Une erreur sur une source n'arrête pas les autres.

Variables d'environnement :
  PLAY_SERVICE_ACCOUNT_JSON  compte de service (Android vitals + avis Google Play)
  GA4_PROPERTY_ID            identifiant numérique de la propriété Google Analytics liée à Firebase
                             (le même compte de service doit y avoir le rôle Lecteur)
  ADMOB_CLIENT_ID, ADMOB_CLIENT_SECRET, ADMOB_REFRESH_TOKEN
                             jeton OAuth en lecture seule (AdMob n'accepte pas les comptes de service)
  ADMOB_PUBLISHER_ID         ex. pub-XXXXXXXXXXXXXXXX

  python3 tools/metrics/collect.py --package com.frankybboy.templategame --out build/metrics

Écrit metrics.json et rapport.md dans le dossier --out.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import sys
from pathlib import Path
from typing import Any
from zoneinfo import ZoneInfo

sys.path.insert(0, str(Path(__file__).resolve().parent))
from report import build_report  # noqa: E402

TORONTO = ZoneInfo("America/Toronto")
REPORTING = "https://playdeveloperreporting.googleapis.com/v1beta1"
PUBLISHER = "https://androidpublisher.googleapis.com/androidpublisher/v3"
GA4 = "https://analyticsdata.googleapis.com/v1beta"
ADMOB = "https://admob.googleapis.com/v1"

SCOPES_PLAY = [
    "https://www.googleapis.com/auth/playdeveloperreporting",
    "https://www.googleapis.com/auth/androidpublisher",
    "https://www.googleapis.com/auth/analytics.readonly",
]

GAME_EVENTS = ["run_started", "level_cleared", "upgrade_chosen", "run_ended", "run_abandoned", "revived", "ad_shown"]


class NotConfigured(Exception):
    pass


def week_bounds(today: dt.date) -> tuple[dt.date, dt.date]:
    """Les 7 derniers jours complets : d'il y a 7 jours à hier."""
    end = today - dt.timedelta(days=1)
    return end - dt.timedelta(days=6), end


def _date_dict(day: dt.date) -> dict[str, int]:
    return {"year": day.year, "month": day.month, "day": day.day}


def _play_session():
    raw = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON", "").strip()
    if not raw:
        raise NotConfigured("secret PLAY_SERVICE_ACCOUNT_JSON absent")
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2 import service_account

    credentials = service_account.Credentials.from_service_account_info(json.loads(raw), scopes=SCOPES_PLAY)
    return AuthorizedSession(credentials)


def _check(response) -> dict[str, Any]:
    if response.status_code >= 400:
        try:
            message = response.json().get("error", {}).get("message", "")
        except ValueError:
            message = response.text[:200]
        raise RuntimeError(f"HTTP {response.status_code} : {message}")
    return response.json()


# ---------- Android vitals (Play Developer Reporting API) ----------

def parse_vitals_rows(rows: list[dict[str, Any]], rate_metric: str) -> list[dict[str, Any]]:
    days = []
    for row in rows:
        start = row["startTime"]
        values = {m["metric"]: m.get("decimalValue", {}).get("value") for m in row.get("metrics", [])}
        days.append({
            "date": f"{start['year']:04d}-{start['month']:02d}-{start['day']:02d}",
            "rate": float(values[rate_metric]) if values.get(rate_metric) is not None else None,
            "rate_28d": float(values[rate_metric + "28dUserWeighted"])
            if values.get(rate_metric + "28dUserWeighted") is not None else None,
            "users": int(float(values["distinctUsers"])) if values.get("distinctUsers") is not None else 0,
        })
    return sorted(days, key=lambda d: d["date"])


def summarize_vitals(days: list[dict[str, Any]]) -> dict[str, Any]:
    if not days:
        return {"rate_28d": None, "rate_week": None, "users_week": 0, "latest_day": None, "daily": []}
    week = days[-7:]
    users = sum(d["users"] for d in week)
    weighted = sum((d["rate"] or 0) * d["users"] for d in week)
    return {
        "rate_28d": days[-1]["rate_28d"],
        "rate_week": weighted / users if users else None,
        "users_week": users,
        "latest_day": days[-1]["date"],
        "daily": week,
    }


def collect_vitals(session, package: str) -> dict[str, Any]:
    result = {}
    for key, metric_set, rate in (
        ("crash", "crashRateMetricSet", "userPerceivedCrashRate"),
        ("anr", "anrRateMetricSet", "userPerceivedAnrRate"),
    ):
        base = f"{REPORTING}/apps/{package}/{metric_set}"
        info = _check(session.get(base))
        latest = next(
            f["latestEndTime"] for f in info["freshnessInfo"]["freshnesses"] if f["aggregationPeriod"] == "DAILY"
        )
        end = dt.date(latest["year"], latest["month"], latest["day"])
        timezone = latest.get("timeZone", {"id": "America/Los_Angeles"})
        body = {
            "timelineSpec": {
                "aggregationPeriod": "DAILY",
                "startTime": {**_date_dict(end - dt.timedelta(days=14)), "timeZone": timezone},
                "endTime": {**_date_dict(end), "timeZone": timezone},
            },
            "metrics": [rate, rate + "28dUserWeighted", "distinctUsers"],
        }
        rows = _check(session.post(f"{base}:query", json=body)).get("rows", [])
        result[key] = summarize_vitals(parse_vitals_rows(rows, rate))
    return result


# ---------- Avis (Android Publisher API : seulement ceux de la dernière semaine) ----------

def parse_review(raw: dict[str, Any]) -> dict[str, Any]:
    user = next((c["userComment"] for c in raw.get("comments", []) if "userComment" in c), {})
    reply = next((c["developerComment"] for c in raw.get("comments", []) if "developerComment" in c), None)
    modified = user.get("lastModified", {}).get("seconds")
    return {
        "id": raw.get("reviewId"),
        "stars": user.get("starRating"),
        "text": (user.get("text") or "").strip(),
        "language": user.get("reviewerLanguage"),
        "app_version": user.get("appVersionName"),
        "device": (user.get("deviceMetadata") or {}).get("productName") or user.get("device"),
        "date": dt.datetime.fromtimestamp(int(modified), TORONTO).strftime("%Y-%m-%d") if modified else None,
        "reply": (reply or {}).get("text"),
    }


def collect_reviews(session, package: str) -> list[dict[str, Any]]:
    reviews: list[dict[str, Any]] = []
    params: dict[str, Any] = {"maxResults": 100}
    while True:
        page = _check(session.get(f"{PUBLISHER}/applications/{package}/reviews", params=params))
        reviews += [parse_review(r) for r in page.get("reviews", [])]
        token = (page.get("tokenPagination") or {}).get("nextPageToken")
        if not token:
            return reviews
        params["token"] = token


# ---------- Firebase / Google Analytics 4 (Data API) ----------

def _ga4_report(session, property_id: str, body: dict[str, Any]) -> dict[str, Any]:
    return _check(session.post(f"{GA4}/properties/{property_id}:runReport", json=body))


def _metric_values(report: dict[str, Any]) -> list[dict[str, float]]:
    names = [h["name"] for h in report.get("metricHeaders", [])]
    out = []
    for row in report.get("rows", []):
        out.append({n: float(v["value"]) for n, v in zip(names, row["metricValues"])})
    return out


def parse_retention(report: dict[str, Any]) -> dict[str, float | int | None]:
    total = 0
    active: dict[int, float] = {}
    for row in report.get("rows", []):
        dims = [d["value"] for d in row["dimensionValues"]]
        nth = int(dims[1])
        values = [float(v["value"]) for v in row["metricValues"]]
        active[nth] = active.get(nth, 0) + values[0]
        total = max(total, int(values[1]))
    return {
        "cohort_users": total,
        "d1": active.get(1, 0) / total if total else None,
        "d7": active.get(7, 0) / total if total else None,
    }


def parse_install_sources(report: dict[str, Any]) -> list[dict[str, Any]]:
    """Nouveaux joueurs par source d'acquisition (paramètres UTM transmis par le référent Play)."""
    out = []
    for row in report.get("rows", []):
        source, medium, campaign = (d["value"] for d in row["dimensionValues"])
        out.append({
            "source": source,
            "medium": medium,
            "campaign": campaign,
            "new_users": int(float(row["metricValues"][0]["value"])),
        })
    return out


def collect_analytics(session, property_id: str, start: dt.date, end: dt.date) -> dict[str, Any]:
    prev_start, prev_end = start - dt.timedelta(days=7), end - dt.timedelta(days=7)
    def users_of(first: dt.date, last: dt.date) -> dict[str, int]:
        report = _ga4_report(session, property_id, {
            "dateRanges": [{"startDate": first.isoformat(), "endDate": last.isoformat()}],
            "metrics": [{"name": "activeUsers"}, {"name": "newUsers"}],
        })
        values = (_metric_values(report) or [{}])[0]
        return {"active_users": int(values.get("activeUsers", 0)), "new_users": int(values.get("newUsers", 0))}

    events_report = _ga4_report(session, property_id, {
        "dateRanges": [{"startDate": start.isoformat(), "endDate": end.isoformat()}],
        "dimensions": [{"name": "eventName"}],
        "metrics": [{"name": "eventCount"}],
        "dimensionFilter": {"filter": {"fieldName": "eventName", "inListFilter": {"values": GAME_EVENTS}}},
    })
    events = {
        row["dimensionValues"][0]["value"]: int(float(row["metricValues"][0]["value"]))
        for row in events_report.get("rows", [])
    }

    # Cohorte : nouveaux joueurs arrivés il y a 8 à 14 jours, suivis 7 jours.
    cohort_start, cohort_end = end - dt.timedelta(days=13), end - dt.timedelta(days=7)
    retention_report = _ga4_report(session, property_id, {
        "dimensions": [{"name": "cohort"}, {"name": "cohortNthDay"}],
        "metrics": [{"name": "cohortActiveUsers"}, {"name": "cohortTotalUsers"}],
        "cohortSpec": {
            "cohorts": [{
                "name": "arrivants",
                "dimension": "firstSessionDate",
                "dateRange": {"startDate": cohort_start.isoformat(), "endDate": cohort_end.isoformat()},
            }],
            "cohortsRange": {"granularity": "DAILY", "startOffset": 0, "endOffset": 7},
        },
    })
    retention = parse_retention(retention_report)
    retention["cohort"] = f"arrivés du {cohort_start.isoformat()} au {cohort_end.isoformat()}"
    sources_report = _ga4_report(session, property_id, {
        "dateRanges": [{"startDate": start.isoformat(), "endDate": end.isoformat()}],
        "dimensions": [{"name": "firstUserSource"}, {"name": "firstUserMedium"}, {"name": "firstUserCampaignName"}],
        "metrics": [{"name": "newUsers"}],
        "orderBys": [{"metric": {"metricName": "newUsers"}, "desc": True}],
        "limit": 15,
    })
    return {
        "week": users_of(start, end),
        "previous_week": users_of(prev_start, prev_end),
        "events": events,
        "retention": retention,
        "install_sources": parse_install_sources(sources_report),
    }


# ---------- AdMob (API AdMob v1, OAuth) ----------

def _admob_token() -> str:
    client_id = os.environ.get("ADMOB_CLIENT_ID", "").strip()
    secret = os.environ.get("ADMOB_CLIENT_SECRET", "").strip()
    refresh = os.environ.get("ADMOB_REFRESH_TOKEN", "").strip()
    if not (client_id and secret and refresh):
        raise NotConfigured("secrets ADMOB_CLIENT_ID / ADMOB_CLIENT_SECRET / ADMOB_REFRESH_TOKEN absents")
    import requests

    response = requests.post("https://oauth2.googleapis.com/token", data={
        "client_id": client_id, "client_secret": secret, "refresh_token": refresh, "grant_type": "refresh_token",
    }, timeout=30)
    return _check(response)["access_token"]


def parse_admob(stream: list[dict[str, Any]]) -> dict[str, Any]:
    currency = ""
    totals = {"earnings": 0.0, "impressions": 0, "requests": 0, "matched": 0}
    by_format: dict[str, dict[str, float]] = {}
    for item in stream:
        if "header" in item:
            currency = item["header"].get("localizationSettings", {}).get("currencyCode", "")
        row = item.get("row")
        if not row:
            continue
        metrics = row.get("metricValues", {})
        earnings = int(metrics.get("ESTIMATED_EARNINGS", {}).get("microsValue", 0)) / 1_000_000
        impressions = int(metrics.get("IMPRESSIONS", {}).get("integerValue", 0))
        totals["earnings"] += earnings
        totals["impressions"] += impressions
        totals["requests"] += int(metrics.get("AD_REQUESTS", {}).get("integerValue", 0))
        totals["matched"] += int(metrics.get("MATCHED_REQUESTS", {}).get("integerValue", 0))
        fmt = row.get("dimensionValues", {}).get("FORMAT", {}).get("value", "?")
        entry = by_format.setdefault(fmt, {"earnings": 0.0, "impressions": 0})
        entry["earnings"] += earnings
        entry["impressions"] += impressions
    week = {
        "earnings": round(totals["earnings"], 4),
        "impressions": totals["impressions"],
        "ecpm": totals["earnings"] / totals["impressions"] * 1000 if totals["impressions"] else None,
        "match_rate": totals["matched"] / totals["requests"] if totals["requests"] else None,
    }
    return {"currency": currency, "week": week, "by_format": by_format}


def collect_admob(start: dt.date, end: dt.date) -> dict[str, Any]:
    publisher = os.environ.get("ADMOB_PUBLISHER_ID", "").strip()
    if not publisher:
        raise NotConfigured("ADMOB_PUBLISHER_ID absent")
    import requests

    headers = {"Authorization": f"Bearer {_admob_token()}"}

    def report(first: dt.date, last: dt.date) -> dict[str, Any]:
        body = {"reportSpec": {
            "dateRange": {"startDate": _date_dict(first), "endDate": _date_dict(last)},
            "dimensions": ["FORMAT"],
            "metrics": ["ESTIMATED_EARNINGS", "IMPRESSIONS", "AD_REQUESTS", "MATCHED_REQUESTS"],
        }}
        url = f"{ADMOB}/accounts/{publisher}/networkReport:generate"
        response = requests.post(url, json=body, headers=headers, timeout=60)
        return parse_admob(_check_list(response))

    current = report(start, end)
    previous = report(start - dt.timedelta(days=7), end - dt.timedelta(days=7))
    current["previous_week"] = previous["week"]
    return current


def _check_list(response) -> list[dict[str, Any]]:
    if response.status_code >= 400:
        _check(response)
    data = response.json()
    return data if isinstance(data, list) else [data]


# ---------- Assemblage ----------

def collect(package: str, today: dt.date) -> dict[str, Any]:
    start, end = week_bounds(today)
    data: dict[str, Any] = {
        "generated_at": dt.datetime.now(TORONTO).isoformat(timespec="minutes"),
        "package": package,
        "period": {"start": start.isoformat(), "end": end.isoformat()},
        "sources": {},
    }

    def run(name: str, fn) -> None:
        try:
            data[name] = fn()
            data["sources"][name] = {"status": "ok"}
        except NotConfigured as error:
            data["sources"][name] = {"status": "absent", "message": str(error)}
        except Exception as error:  # une source en panne ne doit pas bloquer le rapport
            data["sources"][name] = {"status": "error", "message": str(error)[:300]}

    session = None
    try:
        session = _play_session()
    except NotConfigured as error:
        for name in ("vitals", "reviews", "analytics"):
            data["sources"][name] = {"status": "absent", "message": str(error)}

    if session is not None:
        run("vitals", lambda: collect_vitals(session, package))
        run("reviews", lambda: collect_reviews(session, package))
        property_id = os.environ.get("GA4_PROPERTY_ID", "").strip()
        if property_id:
            run("analytics", lambda: collect_analytics(session, property_id, start, end))
        else:
            data["sources"]["analytics"] = {"status": "absent", "message": "variable GA4_PROPERTY_ID absente"}
    run("admob", lambda: collect_admob(start, end))
    return data


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--package", required=True)
    parser.add_argument("--out", default="build/metrics")
    parser.add_argument("--today", help="AAAA-MM-JJ (par défaut : aujourd'hui à Toronto)")
    args = parser.parse_args()

    today = dt.date.fromisoformat(args.today) if args.today else dt.datetime.now(TORONTO).date()
    data = collect(args.package, today)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / "metrics.json").write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    (out / "rapport.md").write_text(build_report(data), encoding="utf-8")
    for name, source in data["sources"].items():
        print(f"{name}: {source['status']} {source.get('message', '')}")


if __name__ == "__main__":
    main()
