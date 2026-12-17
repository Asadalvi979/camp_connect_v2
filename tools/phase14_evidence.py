"""Assemble Phase 14 owner evidence from the source tree and completed local checks."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "Documentation"
OUT = DOC / "Phase14"
RECEIPTS = OUT / "Receipts"
REPORT = DOC / "CampConnect_Phase_14_Completion_Report.md"
BASELINE = DOC / "Phase13A/Source.sha256"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def source_manifest():
    old = {path: checksum for checksum, path in
           (line.split("  ", 1) for line in BASELINE.read_text().splitlines())}
    roots = {Path(p).parts[0] for p in old} - {"Documentation"}
    files = subprocess.check_output(
        ["git", "ls-files", "-co", "--exclude-standard", "-z"], cwd=ROOT
    ).decode().split("\0")
    generated = {".kotlin", ".gradle", ".dart_tool", "build", "node_modules", "__pycache__"}
    inputs = sorted(set(old) | {p for p in files if p and Path(p).parts[0] in roots
                                and not generated.intersection(Path(p).parts)})
    checksums = {name: digest(ROOT / name) for name in inputs}
    migrations = [p for p in old if p.startswith("supabase/migrations/")]
    assert len(migrations) == 29 and all(checksums[p] == old[p] for p in migrations)
    (OUT / "Source.sha256").write_text("".join(f"{h}  {p}\n" for p, h in checksums.items()))
    artifacts = ["build/app/outputs/flutter-apk/app-debug.apk",
                 "build/linux/x64/debug/bundle/camp_connect_v2",
                 "build/linux/x64/debug/bundle/data/flutter_assets/kernel_blob.bin",
                 "build/phase14-web/main.dart.js"]
    comparison = {"baseline": str(BASELINE.relative_to(ROOT)), "baselineSha256": digest(BASELINE),
                  "baselineInputs": len(old), "currentInputs": len(checksums),
                  "unchangedInheritedMigrations": len(migrations),
                  "migrations": len(list((ROOT / "supabase/migrations").glob("*.sql"))),
                  "changedOrAdded": [p for p in inputs if old.get(p) != checksums[p]],
                  "artifactsSha256": {p: digest(ROOT / p) for p in artifacts if (ROOT / p).is_file()},
                  "manifestSha256": digest(OUT / "Source.sha256")}
    (RECEIPTS / "source-comparison.json").write_text(json.dumps(comparison, indent=2) + "\n")
    return comparison


CAPTURE_ASSERTIONS = {
    "inbox": "The signed-in participant could see Omar Raza in their directory.",
    "private-conversation": "The thread showed the committed research poster. Wide layouts also showed a second participant in the directory.",
    "enlarged-conversation": "The thread showed the poster with enlarged text and no Flutter overflow diagnostic.",
    "multiple-unread-conversations": "The Unread filter contained both Omar Raza and Sana Mir.",
    "conversation-search": "Searching for Sana showed her conversation and excluded Omar Raza.",
    "mentorship-conversation": "The participant opened the thread created from an accepted mentorship.",
    "report-selected-evidence": "The member selected the option to include the displayed message text in a report.",
    "contextual-message-actions": "The selected message offered the participant the Delete for me action.",
    "empty-inbox": "The independently authenticated account saw the empty inbox.",
    "choose-recipient": "New message opened the recipient selector and displayed eligible member choices.",
    "outgoing-pending": "The sender saw the pending introduction and withdrawal action. Ordinary sending was unavailable.",
    "incoming-request": "The recipient saw the introduction and acceptance action.",
    "accepted-request": "Recipient acceptance opened the empty conversation.",
    "rejected-request": "The recipient saw the saved Rejected state.",
    "authenticated-pdf-preview": "The protected viewer displayed page 1 of 1. Its canvas had nonzero dimensions and the text layer contained the fixture title.",
    "live-incoming-message": "A second authenticated client committed the displayed message and the viewer received a personal Broadcast before the fallback interval.",
    "live-conversation-list-update": "A peer send changed the inbox preview and the viewer received a personal Broadcast before fallback.",
    "peer-typing": "A real typing action from the other account showed Typing in the thread.",
    "acknowledged-message": "The peer retrieved the committed message, acknowledged its session-bound token and the sender saw Read.",
    "blocked-history": "A peer block displayed the blocked state in the open thread.",
    "restored-grant": "Removing the block restored the Send control and the original thread content.",
    "invalid-attachment": "The composer displayed its size validation for a 2,000,001-byte PDF.",
    "selected-attachment": "An accepted image appeared in the composer.",
    "protected-image-preview": "The recipient history included the uploaded file and the protected preview displayed the named image.",
    "confirm-delete-for-everyone": "The sender saw the explicit global-removal confirmation.",
    "deleted-for-everyone": "The committed removal appeared as a tombstone.",
    "confirm-delete-for-me": "The participant saw the confirmation describing removal from their own devices.",
    "expired-sender-deletion-window": "The original sender could hide their server-aged message. Global deletion was absent from its menu.",
    "unauthorized-conversation-denial": "The app rejected a stale notification target belonging to a different participant pair.",
    "switched-account-inbox": "The new account displayed its own empty inbox after the original account's held response was released.",
    "original-operation-recovered": "The original operation's receipt was resolved after its successful response was dropped. The peer had one committed copy.",
    "temporary-connectivity-failure": "The disconnected browser showed an unavailable state during a real protected read.",
    "recovered-missed-message": "The reconnected browser displayed the message committed by a peer during the interruption.",
    "original-session-after-restart": "The open browser received an authorized message committed after the controlled service restart.",
    "revoked-open-session": "After revocation and release of a delayed response, the protected thread was unavailable and the withheld text remained absent.",
}


def screenshots(web_hash):
    captures = {}
    for index in sorted((OUT / "screenshots").glob("*/index.json"), key=lambda f: f.stat().st_mtime):
        for item in json.loads(index.read_text()):
            file = index.parent / item["file"]
            assert file.resolve().is_relative_to((OUT / "screenshots").resolve())
            assert file.suffix == ".png" and digest(file) == item["sha256"]
            if (file.parent.name, file.name) == ("p14-files-56HKSc", "selected-attachment-390.png"):
                # Review found an upload-progress label in this early capture.
                continue
            if item["webSha256"] != web_hash:
                continue
            enlarged = index.parent.name.startswith("p14-large")
            identity = (enlarged, item["scenario"], *item["viewport"])
            captures[identity] = (item, file)
    unique = {}
    for item, file in captures.values():
        unique.setdefault(item["sha256"], (item, file))
    lines = ["# Phase 14 · Rendered owner evidence", "",
             "These screenshots use synthetic accounts in the production-entry Flutter Web build. "
             "Each row follows a successful browser assertion. The viewport dimensions are CSS pixels. "
             "Full-device and physical accessibility qualification remain open.", "",
             f"Web application SHA-256 `{web_hash}`. Distinct screenshot contents: {len(unique)}.", "",
             "| Scenario | Role | Viewport | Capture and SHA-256 | Observed assertion |",
             "|---|---|---|---|---|"]
    for item, file in unique.values():
        w, h = item["viewport"]
        link = str(file.relative_to(OUT))
        scale = " · enlarged text" if file.parent.name.startswith("p14-large-") else ""
        assertion = CAPTURE_ASSERTIONS.get(item["scenario"], item["assertion"])
        lines.append(f"| {item['scenario'].replace('-', ' ')} | {item['role']} | {w} × {h}{scale} | "
                     f"[PNG]({link}) · `{item['sha256']}` | {assertion} |")
    lines.extend(["", "The verification ledger records unsuccessful browser attempts and open evidence. "
                  "[Ledger](Verification.md)", ""])
    (OUT / "Screenshot_Index.md").write_text("\n".join(lines))
    return [file for _, file in unique.values()]


def package():
    comparison = source_manifest()
    pngs = screenshots(comparison["artifactsSha256"]["build/phase14-web/main.dart.js"])
    members = [REPORT, *[OUT / name for name in ("Verification.md", "Messaging_Acceptance.md",
               "Message_File_Acceptance.md", "Realtime_Verification.md", "Screenshot_Index.md", "Source.sha256")],
               *sorted(RECEIPTS.glob("*.json")), *pngs, *sorted((ROOT / "supabase/migrations").glob("20261216000[45]*"))]
    archive = OUT / "CampConnect_Phase14_OwnerReview.zip"
    # Pack only enumerated evidence. Terminal receipts omit credentials, actor emails and row bodies.
    for file in members:
        if file.suffix == ".json":
            content = file.read_text()
            json.loads(content)
            assert not re.search(r"sb_(?:secret|publishable)_[A-Za-z0-9_-]+|postgres(?:ql)?://|"
                                 r"eyJ[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]+\.",content)
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as review:
        for file in members:
            review.write(file, str(file.relative_to(ROOT)))
    with zipfile.ZipFile(archive) as review:
        assert review.testzip() is None
        assert len(set(review.namelist())) == len(members)
        for file in members:
            assert hashlib.sha256(review.read(str(file.relative_to(ROOT)))).hexdigest() == digest(file)
    print(f"Verified {len(members)} archive members, {len(pngs)} distinct screenshots, "
          f"{comparison['currentInputs']} source checksums and {comparison['migrations']} migrations.")


if __name__ == "__main__":
    package()
