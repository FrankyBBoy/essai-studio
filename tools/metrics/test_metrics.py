"""Tests de la collecte hebdo (sans réseau) : python3 -m unittest discover -s tools/metrics"""

from __future__ import annotations

import datetime as dt
import unittest

from collect import parse_admob, parse_install_sources, parse_retention, parse_review, parse_vitals_rows, summarize_vitals, week_bounds
from reply_reviews import parse_replies
from report import ORANGE, RED, alerts, build_report


def vitals_row(day: int, rate: str, rate28: str, users: str) -> dict:
    return {
        "startTime": {"year": 2026, "month": 12, "day": day},
        "metrics": [
            {"metric": "userPerceivedCrashRate", "decimalValue": {"value": rate}},
            {"metric": "userPerceivedCrashRate28dUserWeighted", "decimalValue": {"value": rate28}},
            {"metric": "distinctUsers", "decimalValue": {"value": users}},
        ],
    }


class WeekTest(unittest.TestCase):
    def test_week_is_last_seven_full_days(self) -> None:
        self.assertEqual(week_bounds(dt.date(2026, 12, 14)), (dt.date(2026, 12, 7), dt.date(2026, 12, 13)))


class VitalsTest(unittest.TestCase):
    def test_week_rate_is_weighted_by_users(self) -> None:
        rows = [vitals_row(2, "0.02", "0.012", "100"), vitals_row(1, "0.00", "0.010", "300")]
        days = parse_vitals_rows(rows, "userPerceivedCrashRate")
        self.assertEqual(days[0]["date"], "2026-12-01")
        summary = summarize_vitals(days)
        self.assertAlmostEqual(summary["rate_week"], 0.005)
        self.assertEqual(summary["rate_28d"], 0.012)
        self.assertEqual(summary["users_week"], 400)

    def test_no_rows(self) -> None:
        self.assertIsNone(summarize_vitals([])["rate_28d"])


class ReviewTest(unittest.TestCase):
    def test_parse_review_with_reply(self) -> None:
        review = parse_review({
            "reviewId": "gp:1",
            "comments": [
                {"userComment": {"text": " Super jeu ", "starRating": 5, "reviewerLanguage": "fr",
                                 "appVersionName": "0.1.1", "lastModified": {"seconds": "1796000000"}}},
                {"developerComment": {"text": "Merci !"}},
            ],
        })
        self.assertEqual(review["text"], "Super jeu")
        self.assertEqual(review["stars"], 5)
        self.assertEqual(review["reply"], "Merci !")


class AnalyticsTest(unittest.TestCase):
    def test_retention(self) -> None:
        report = {"rows": [
            {"dimensionValues": [{"value": "arrivants"}, {"value": "0000"}], "metricValues": [{"value": "50"}, {"value": "50"}]},
            {"dimensionValues": [{"value": "arrivants"}, {"value": "0001"}], "metricValues": [{"value": "15"}, {"value": "50"}]},
            {"dimensionValues": [{"value": "arrivants"}, {"value": "0007"}], "metricValues": [{"value": "5"}, {"value": "50"}]},
        ]}
        retention = parse_retention(report)
        self.assertEqual(retention["cohort_users"], 50)
        self.assertAlmostEqual(retention["d1"], 0.30)
        self.assertAlmostEqual(retention["d7"], 0.10)


class InstallSourcesTest(unittest.TestCase):
    def test_sources_in_report(self) -> None:
        report = {"rows": [{
            "dimensionValues": [{"value": "reddit"}, {"value": "social"}, {"value": "lancement"}],
            "metricValues": [{"value": "12"}],
        }]}
        sources = parse_install_sources(report)
        self.assertEqual(sources[0], {"source": "reddit", "medium": "social", "campaign": "lancement", "new_users": 12})
        text = build_report({"analytics": {"install_sources": sources}})
        self.assertIn("| reddit | social | lancement | 12 |", text)


class AdmobTest(unittest.TestCase):
    def test_parse_stream(self) -> None:
        stream = [
            {"header": {"localizationSettings": {"currencyCode": "CAD"}}},
            {"row": {"dimensionValues": {"FORMAT": {"value": "REWARDED"}},
                     "metricValues": {"ESTIMATED_EARNINGS": {"microsValue": "3000000"},
                                      "IMPRESSIONS": {"integerValue": "200"},
                                      "AD_REQUESTS": {"integerValue": "220"},
                                      "MATCHED_REQUESTS": {"integerValue": "210"}}}},
            {"row": {"dimensionValues": {"FORMAT": {"value": "INTERSTITIAL"}},
                     "metricValues": {"ESTIMATED_EARNINGS": {"microsValue": "1000000"},
                                      "IMPRESSIONS": {"integerValue": "200"},
                                      "AD_REQUESTS": {"integerValue": "180"},
                                      "MATCHED_REQUESTS": {"integerValue": "170"}}}},
            {"footer": {"matchingRowCount": "2"}},
        ]
        result = parse_admob(stream)
        self.assertEqual(result["currency"], "CAD")
        self.assertAlmostEqual(result["week"]["earnings"], 4.0)
        self.assertAlmostEqual(result["week"]["ecpm"], 10.0)
        self.assertAlmostEqual(result["week"]["match_rate"], 0.95)
        self.assertEqual(result["by_format"]["REWARDED"]["impressions"], 200)


class ReportTest(unittest.TestCase):
    def sample(self) -> dict:
        return {
            "period": {"start": "2026-12-07", "end": "2026-12-13"},
            "sources": {"vitals": {"status": "ok"}, "reviews": {"status": "ok"},
                        "analytics": {"status": "absent", "message": "variable GA4_PROPERTY_ID absente"},
                        "admob": {"status": "error", "message": "HTTP 403 : refusé"}},
            "vitals": {"crash": {"rate_28d": 0.012, "rate_week": 0.01, "users_week": 500, "latest_day": "2026-12-12"},
                       "anr": {"rate_28d": 0.003, "rate_week": 0.002, "users_week": 500, "latest_day": "2026-12-12"}},
            "reviews": [
                {"id": "gp:1", "stars": 1, "text": "Plante au lancement", "language": "fr", "app_version": "0.1.1"},
                {"id": "gp:2", "stars": 5, "text": "Génial", "language": "en", "app_version": "0.1.1", "reply": "Thanks!"},
            ],
        }

    def test_alerts_red_before_orange(self) -> None:
        found = alerts(self.sample())
        self.assertEqual(found[0][0], RED)
        self.assertIn(ORANGE, [level for level, _ in found])

    def test_report_mentions_everything(self) -> None:
        text = build_report(self.sample())
        self.assertIn("**ROUGE**", text)
        self.assertIn("1,20 %", text)
        self.assertIn("1 sans réponse", text)
        self.assertIn("`gp:1`", text)
        self.assertIn("Non configurée : variable GA4_PROPERTY_ID absente", text)
        self.assertIn("Erreur : HTTP 403", text)

    def test_empty_data_still_renders(self) -> None:
        self.assertIn("Aucune alerte.", build_report({}))


class ReplyTest(unittest.TestCase):
    def test_parse_block(self) -> None:
        comment = 'Réponses :\n```reponses-avis\n[{"id": "gp:1", "text": "Merci !"}]\n```\n---\n_footer_'
        self.assertEqual(parse_replies(comment), [{"id": "gp:1", "text": "Merci !"}])

    def test_rejects_long_reply(self) -> None:
        comment = '```reponses-avis\n[{"id": "gp:1", "text": "' + "a" * 351 + '"}]\n```'
        with self.assertRaises(ValueError):
            parse_replies(comment)

    def test_rejects_missing_block(self) -> None:
        with self.assertRaises(ValueError):
            parse_replies("rien ici")


if __name__ == "__main__":
    unittest.main()
