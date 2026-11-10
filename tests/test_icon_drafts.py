from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class SVGTags(HTMLParser):
    """Read shape metadata without an XML entity-expanding parser."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=False)
        self.tags: list[tuple[str, dict[str, str | None]]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self.tags.append((tag, dict(attrs)))

    def handle_decl(self, decl: str) -> None:
        raise AssertionError("DTD declarations are not permitted in icon drafts")

    def handle_entityref(self, name: str) -> None:
        raise AssertionError("Entity references are not permitted in icon drafts")


def test_three_review_drafts_fill_the_full_canvas_without_external_content() -> None:
    folder = ROOT / "assets/icon-drafts"
    files = sorted(folder.glob("*.svg"))
    assert {p.stem for p in files} == {"main", "varobs", "catgen"}
    palettes = []
    for path in files:
        parser = SVGTags()
        parser.feed(path.read_text())
        svg = [attrs for tag, attrs in parser.tags if tag == "svg"]
        assert len(svg) == 1 and svg[0].get("viewbox") == "0 0 1024 1024"
        backgrounds = [
            attrs
            for tag, attrs in parser.tags
            if tag == "rect" and attrs.get("data-role") == "background"
        ]
        assert len(backgrounds) == 1
        background = backgrounds[0]
        assert [background.get(k) for k in ("x", "y", "width", "height")] == [
            "0",
            "0",
            "1024",
            "1024",
        ]
        assert background.get("opacity", "1") == "1"
        assert any(tag == "title" for tag, attrs in parser.tags)
        stops = [attrs for tag, attrs in parser.tags if tag == "stop"]
        assert len(stops) >= 2 and all(stop.get("stop-opacity", "1") == "1" for stop in stops)
        palettes.append(tuple(stop.get("stop-color") for stop in stops))
        for tag, attrs in parser.tags:
            assert tag in {
                "svg",
                "title",
                "defs",
                "lineargradient",
                "stop",
                "rect",
                "g",
                "circle",
                "ellipse",
                "path",
            }
            assert not any(key.lower().startswith("on") for key in attrs)
            assert not any("href" in key for key in attrs)
            assert not any(
                value and "url(" in value and not value.startswith("url(#")
                for value in attrs.values()
            )
    assert len(set(palettes)) == 3
