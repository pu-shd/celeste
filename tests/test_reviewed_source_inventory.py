from cartes.sourcebundle import REQUIRED


def test_corresponding_source_requires_the_current_rights_evidence() -> None:
    assert {
        "docs/provenance/rights-review-ledger.json",
        "data/sources/geonames/snapshot.json",
        "tools/doc/navceleste-varobs.html",
    } <= set(REQUIRED["skychart"])
