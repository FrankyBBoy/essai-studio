"""Mise en forme du rapport hebdomadaire de Template Game (logique pure, sans réseau).

Entrée : le dictionnaire produit par collect.py (aussi écrit dans metrics.json).
Sortie : un rapport Markdown en français et la liste des alertes.

Les seuils rouges de plantage et d'ANR sont ceux d'Android vitals (Google) ;
les autres sont les réglages de départ du plan de suivi, à ajuster avec les vraies données.
"""

from __future__ import annotations

from typing import Any

# (orange, rouge) : au-delà d'orange on regarde, au-delà de rouge on agit dans la journée.
CRASH_RATE = (0.005, 0.0109)
ANR_RATE = (0.0025, 0.0047)
RETENTION_D1 = (0.25, 0.15)  # sous ces valeurs
RATING = (4.2, 3.8)  # sous ces valeurs
ADMOB_DROP = 0.30  # baisse des revenus semaine sur semaine

ORANGE = "orange"
RED = "rouge"

SOURCE_LABELS = {
    "vitals": "Android vitals (Play)",
    "reviews": "Avis Google Play",
    "analytics": "Firebase / Google Analytics",
    "admob": "AdMob",
}


def pct(value: float | None, digits: int = 2) -> str:
    if value is None:
        return "n.d."
    return f"{value * 100:.{digits}f} %".replace(".", ",")


def money(value: float | None, currency: str) -> str:
    if value is None:
        return "n.d."
    return f"{value:.2f} {currency}".replace(".", ",")


def change(current: float | None, previous: float | None) -> str:
    if current is None or previous in (None, 0):
        return ""
    delta = (current - previous) / previous
    sign = "+" if delta >= 0 else "−"
    return f" ({sign}{abs(delta) * 100:.0f} % vs semaine précédente)"


def _level_above(value: float | None, limits: tuple[float, float]) -> str | None:
    if value is None:
        return None
    if value >= limits[1]:
        return RED
    if value >= limits[0]:
        return ORANGE
    return None


def _level_below(value: float | None, limits: tuple[float, float]) -> str | None:
    if value is None:
        return None
    if value < limits[1]:
        return RED
    if value < limits[0]:
        return ORANGE
    return None


def average_rating(reviews: list[dict[str, Any]]) -> float | None:
    stars = [r["stars"] for r in reviews if r.get("stars")]
    return sum(stars) / len(stars) if stars else None


def alerts(data: dict[str, Any]) -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []
    vitals = data.get("vitals") or {}
    for key, label, limits in (("crash", "Plantages perçus", CRASH_RATE), ("anr", "ANR perçus", ANR_RATE)):
        rate = (vitals.get(key) or {}).get("rate_28d")
        level = _level_above(rate, limits)
        if level:
            found.append((level, f"{label} sur 28 jours : {pct(rate)} (seuil rouge Google {pct(limits[1])})"))

    retention = (data.get("analytics") or {}).get("retention") or {}
    if (retention.get("cohort_users") or 0) >= 20:
        level = _level_below(retention.get("d1"), RETENTION_D1)
        if level:
            found.append((level, f"Rétention J1 : {pct(retention.get('d1'), 0)}"))

    reviews = data.get("reviews") or []
    rated = [r for r in reviews if r.get("stars")]
    if len(rated) >= 5:
        level = _level_below(average_rating(rated), RATING)
        if level:
            found.append((level, f"Note moyenne des avis de la semaine : {average_rating(rated):.1f}".replace(".", ",")))
    low = [r for r in reviews if (r.get("stars") or 5) <= 2]
    if len(low) >= 3:
        found.append((ORANGE, f"{len(low)} avis à 1 ou 2 étoiles cette semaine"))

    admob = data.get("admob") or {}
    now = (admob.get("week") or {}).get("earnings")
    before = (admob.get("previous_week") or {}).get("earnings")
    if now is not None and before and (before - now) / before >= ADMOB_DROP:
        found.append((ORANGE, f"Revenus AdMob en baisse de {(before - now) / before * 100:.0f} %"))

    found.sort(key=lambda item: 0 if item[0] == RED else 1)
    return found


def _sources_section(data: dict[str, Any]) -> list[str]:
    lines = ["## Sources", "", "| Source | État |", "| --- | --- |"]
    for key, label in SOURCE_LABELS.items():
        source = (data.get("sources") or {}).get(key) or {"status": "absent"}
        status = {"ok": "OK", "absent": "Non configurée", "error": "Erreur"}.get(source["status"], source["status"])
        message = source.get("message", "")
        lines.append(f"| {label} | {status}{' : ' + message if message else ''} |")
    return lines


def build_report(data: dict[str, Any]) -> str:
    period = data.get("period") or {}
    lines = [
        f"# Rapport hebdo Template Game : {period.get('start', '?')} au {period.get('end', '?')}",
        "",
    ]

    found = alerts(data)
    lines.append("## Alertes")
    lines.append("")
    if found:
        lines += [f"- **{level.upper()}** : {message}" for level, message in found]
    else:
        lines.append("Aucune alerte.")
    lines.append("")

    vitals = data.get("vitals")
    if vitals:
        lines += ["## Stabilité (Android vitals)", ""]
        for key, label in (("crash", "Plantages perçus"), ("anr", "ANR perçus")):
            item = vitals.get(key) or {}
            lines.append(
                f"- {label} : {pct(item.get('rate_28d'))} sur 28 jours, "
                f"{pct(item.get('rate_week'))} sur la semaine, "
                f"{item.get('users_week', 'n.d.')} utilisateurs (dernier jour disponible : {item.get('latest_day', 'n.d.')})"
            )
        lines.append("")

    analytics = data.get("analytics")
    if analytics:
        week = analytics.get("week") or {}
        prev = analytics.get("previous_week") or {}
        events = analytics.get("events") or {}
        retention = analytics.get("retention") or {}
        runs = events.get("run_started")
        users = week.get("active_users")
        lines += [
            "## Joueurs (Firebase, joueurs ayant consenti seulement)",
            "",
            f"- Utilisateurs actifs : {users if users is not None else 'n.d.'}{change(users, prev.get('active_users'))}",
            f"- Nouveaux utilisateurs : {week.get('new_users', 'n.d.')}{change(week.get('new_users'), prev.get('new_users'))}",
            f"- Runs commencées : {runs if runs is not None else 'n.d.'}"
            + (f" ({runs / users:.1f} par utilisateur actif)".replace(".", ",") if runs and users else ""),
            f"- Niveaux réussis : {events.get('level_cleared', 'n.d.')}, runs terminées : {events.get('run_ended', 'n.d.')}, "
            f"abandonnées : {events.get('run_abandoned', 'n.d.')}, relances par pub : {events.get('revived', 'n.d.')}",
            f"- Rétention J1 : {pct(retention.get('d1'), 0)}, J7 : {pct(retention.get('d7'), 0)} "
            f"(cohorte de {retention.get('cohort_users', 'n.d.')} nouveaux joueurs, {retention.get('cohort', '')})",
            "",
        ]
        sources = analytics.get("install_sources") or []
        lines += ["### Installations par source (UTM, Firebase)", ""]
        if sources:
            lines += ["| Source | Support | Campagne | Nouveaux joueurs |", "| --- | --- | --- | --- |"]
            lines += [
                f"| {s.get('source')} | {s.get('medium')} | {s.get('campaign')} | {s.get('new_users')} |" for s in sources
            ]
        else:
            lines.append("Aucune donnée cette semaine.")
        lines += [
            "",
            "Pour la vue Play Console (recherche Play, exploration, référents externes) : "
            "Statistiques > Acquisition de la fiche Play Store (pas d'API, lecture manuelle).",
            "",
        ]

    admob = data.get("admob")
    if admob:
        currency = admob.get("currency", "")
        week = admob.get("week") or {}
        prev = admob.get("previous_week") or {}
        lines += [
            "## Revenus (AdMob)",
            "",
            f"- Revenus estimés : {money(week.get('earnings'), currency)}{change(week.get('earnings'), prev.get('earnings'))}",
            f"- Impressions : {week.get('impressions', 'n.d.')}, eCPM : {money(week.get('ecpm'), currency)}, "
            f"taux de remplissage : {pct(week.get('match_rate'), 0)}",
        ]
        for fmt, values in sorted((admob.get("by_format") or {}).items()):
            lines.append(
                f"- {fmt} : {values.get('impressions', 0)} impressions, {money(values.get('earnings'), currency)}"
            )
        lines.append("")

    reviews = data.get("reviews")
    if reviews is not None:
        unanswered = [r for r in reviews if not r.get("reply")]
        lines += [
            "## Avis de la semaine",
            "",
            f"{len(reviews)} avis, {len(unanswered)} sans réponse."
            + (f" Note moyenne : {average_rating(reviews):.1f}.".replace(".", ",", 1) if average_rating(reviews) else ""),
            "",
        ]
        for review in sorted(reviews, key=lambda r: r.get("stars") or 0):
            stars = "★" * (review.get("stars") or 0)
            text = (review.get("text") or "").replace("\n", " ").strip()
            answered = "répondu" if review.get("reply") else "**à répondre**"
            lines.append(
                f"- {stars} ({review.get('language', '?')}, v{review.get('app_version', '?')}, {answered}) "
                f"`{review.get('id')}` : {text}"
            )
        lines.append("")

    lines += _sources_section(data)
    return "\n".join(lines) + "\n"
