import plistlib
from pathlib import Path


def write_source(root: Path) -> Path:
    unit = root / "skychart/cu_branding.pas"
    unit.parent.mkdir(parents=True, exist_ok=True)
    unit.write_text("""unit cu_branding;
{$mode objfpc}{$H+}
interface
const
 ProductName = 'Example Observatory';
 ProductSlug = 'observatory';
 VarObsName = ProductName + ' VarObs';
 CatGenName = ProductName + ' CatGen';
 MainBundleName = ProductName + '.app';
 VarObsBundleName = VarObsName + '.app';
 CatGenBundleName = CatGenName + '.app';
 MainExecutable = ProductSlug;
 VarObsExecutable = ProductSlug + '-varobs';
 CatGenExecutable = ProductSlug + '-catgen';
 ProductBundleID = 'org.example.observatory';
 VarObsBundleID = 'org.example.observatory.varobs';
 CatGenBundleID = 'org.example.observatory.catgen';
 ProductHomeURL = 'https://example.invalid/project';
 ProductSupportURL = 'https://example.invalid/project/issues';
 ProductHelpURL = 'https://example.invalid/project#readme';
 ProductReleasesURL = 'https://example.invalid/project/releases';
 ProductDataDirectoryName = ProductName;
 LegacyDataDirectoryName = 'skychart';
 AboutContributors = ProductName + ' contributors';
 AboutAttribution = 'Based on an upstream application.';
 AboutDisclaimer = 'Independent; not endorsed by upstream.';
function ProductUserAgent(const Version: String): String;
implementation
end.
""")
    return root


def upstream_distribution(tmp_path: Path) -> Path:
    dist = tmp_path / "candidate"
    for stem in ("skychart", "varobs"):
        contents = dist / (stem + ".app") / "Contents"
        (contents / "MacOS").mkdir(parents=True)
        binary = contents / "MacOS" / stem
        binary.write_bytes(b"recorded native bytes with compile timestamp")
        binary.chmod(0o755)
        (contents / "Info.plist").write_bytes(
            plistlib.dumps(
                {
                    "CFBundleExecutable": stem,
                    "CFBundleIdentifier": "org.upstream." + stem,
                    "CFBundleName": stem,
                    "CFBundlePackageType": "APPL",
                }
            )
        )
    (dist / "catgen").write_bytes(b"recorded native catgen bytes")
    (dist / "catgen").chmod(0o755)
    (dist / "data").mkdir()
    (dist / "data/facts.txt").write_text("unchanged scientific data")
    return dist
