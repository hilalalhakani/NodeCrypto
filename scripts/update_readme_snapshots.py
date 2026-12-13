"""Refresh the README gallery from the checked-in iOS snapshot references."""

import argparse
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REFERENCES = Path("Packages/Tests/SnapshotsTests/__Snapshots__")
START = "<!-- SNAPSHOT_GALLERY_START -->"
END = "<!-- SNAPSHOT_GALLERY_END -->"
SCREENS = (
    ("Onboarding", "OnboardingSnapshotsTests", "welcome.en.png"),
    ("Choose a wallet", "ConnectWalletSnapshotsTests", "chooseWallet.en.png"),
    ("Marketplace", "HomeSnapshotsTests", "catalogLoaded.en.png"),
    ("Discover", "SearchSnapshotsTests", "results.en.png"),
    ("Item details", "CreateFeatureSnapshotsTests", "fixedPrice.en.png"),
    ("Profile", "ProfileSnapshotsTests", "onSale.en.png"),
)


def gallery():
    cells = []
    for title, suite, filename in SCREENS:
        path = REFERENCES / suite / filename
        if not (ROOT / path).is_file():
            raise SystemExit(f"Missing screenshot: {path}")
        cells.append((title, f'<img src="{path.as_posix()}" alt="{title}" width="230">'))

    lines = []
    for index in range(0, len(cells), 3):
        row = cells[index:index + 3]
        lines.extend((
            "| " + " | ".join(title for title, _ in row) + " |",
            "| " + " | ".join("---" for _ in row) + " |",
            "| " + " | ".join(image for _, image in row) + " |",
            "",
        ))
    return "\n\n" + "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if the gallery needs updating")
    args = parser.parse_args()

    readme = ROOT / "README.md"
    content = readme.read_text(encoding="utf-8")
    if content.count(START) != 1 or content.count(END) != 1 or content.index(START) >= content.index(END):
        raise SystemExit("Expected one ordered pair of screenshot gallery markers in README.md")
    before, _, section = content.partition(START)
    _, _, after = section.partition(END)
    updated = before + START + gallery() + END + after
    if updated != content:
        if args.check:
            raise SystemExit("The screenshot gallery is stale. Run scripts/update_readme_snapshots.py")
        readme.write_text(updated, encoding="utf-8")


if __name__ == "__main__":
    main()
