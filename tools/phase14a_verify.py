"""Checkpoint each independently selected local Phase 14A verification command."""
from datetime import datetime, timezone
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / "Documentation/Phase14A/Receipts"
STACK = "campconnect-p03-c967016c8592db46"
PROFILE = f"--dart-define-from-file=.phase03/{STACK}/test.json"
COMMANDS = {
    "analysis": ["flutter", "analyze", "--no-pub"],
    "flutter": ["flutter", "test", "--no-pub", "--reporter", "expanded", "--concurrency=1"],
    "focused": ["flutter","test","--no-pub","--reporter","expanded","--concurrency=1","test/phase14a_messaging_test.dart","test/message_components_test.dart","test/direct_messaging_test.dart"],
    "architecture": ["node", "supabase/integration/architecture-gates.mjs"],
    "sqlite": ["node", "tools/phase05_browser.mjs"],
    "web": ["flutter", "build", "web", "--no-wasm-dry-run", "--no-web-resources-cdn",
            "--output=build/phase14a-web", "--debug", "--no-pub", PROFILE],
    "android": ["flutter", "build", "apk", "--debug", "--no-pub", PROFILE],
    "linux": ["flutter", "build", "linux", "--debug", "--no-pub", PROFILE],
}
for action in ("start-review", "stage-functions", "stop", "health-review", "check", "messaging", "messaging-review",
               "messaging-file-review", "messaging-visibility", "messaging-concurrency", "mentorship",
               "projects", "shared-fixtures", "academic-documents", "messaging-staging", "academic-replacement-final"):
    COMMANDS[action] = [sys.executable, "tools/phase03.py", action, STACK]

COMMANDS["start-review-retained"] = COMMANDS["start-review"].copy()
COMMANDS["start-review"].append("--single-request-workers")


def run(label, command):
    EVIDENCE.mkdir(exist_ok=True, parents=True)
    base = EVIDENCE / label
    attempt = 1
    while base.with_suffix(".json").exists():
        attempt += 1
        base = EVIDENCE / f"{label}-{attempt}"
    now = lambda: datetime.now(timezone.utc).isoformat()
    started = now()
    observations = []
    # The project name, statuses, fixed test names and test totals are public.
    # Browser diagnostics and service bodies can contain private data.
    safe = re.compile(r"^(PASSED |FAILED groups:|ok \d+ - |not ok \d+ - |# (tests |pass |fail |skipped |todo |cancelled )|No issues found|(?:API_URL|DB_URL|MAILPIT_URL|STUDIO_URL) 127\.0\.0\.1 \d+$|Started campconnect|Stopped campconnect|✓ Built |\d+:\d+ \+\d+(?: -\d+)?: |(?:error|warning|info) • )")
    # Retain only test-stage labels already declared in the checked-in integration scripts.
    stages = set()
    for source in (ROOT / "supabase/integration").glob("phase*.mjs"):
        stages.update(re.findall(r"""(?:step\s*=\s*|stage\s*=\s*|done\(|check\()['"]([^'"]{3,150})['"]""", source.read_text()))
    with open(base.with_suffix(".json"), "x") as receipt:
        receipt.write(json.dumps({"command":command,"started":started,"exit":None}))
    env = dict(os.environ)
    env.setdefault("PLAYWRIGHT_MODULE", "/usr/lib/chatgpt/resources/cua_node/lib/node_modules/playwright")
    with subprocess.Popen(command,cwd=ROOT,env=env,text=True,stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT,errors="replace") as proc:
        for line in proc.stdout:
            value = line.strip()
            if safe.match(value):
                observations.append(value)
            elif "FAILED" in value:
                # Preserve result codes and public test stages without copying arbitrary response content.
                details = re.findall(r"(?:expected|received|HTTP|status) [1-5]\d\d|(?:TimeoutError|AssertionError|AbortError|TypeError|unauthenticated|permission-denied|worker)",value)
                details += re.findall(r"phase(?:03|11|12|13|14)\.mjs:\d+|Expired upload still present|expired stage should be reclaimed|\b(?:23503|23505|23514)\b",value)
                stage = next((s for s in stages if value.startswith("FAILED " + s + " ")), "")
                observations.append(("Failed checkpoint " + stage).strip() + (" · " + " · ".join(details) if details else ""))
            elif value.startswith(("RuntimeError: Local CLI ", "ValueError:", "Staged local campus functions")):
                observations.append(value[:180])
            elif "HTTP " in value:
                observations.extend(re.findall(r"HTTP [45]\d\d",value))
            elif "Error:" in value or "Exception:" in value:
                observations.append(re.sub(r"(https?://|Bearer |eyJ).*", "[redacted]",value)[:260])
        status = proc.wait()
    data = {"command":command,"started":started,"ended":now(),"exit":status,"observations":observations}
    if label in ("web","android","linux") and status == 0 and not any("Built " in v for v in observations):
        data["qualified"] = False
        status = 1
    if label=="web" and status == 0:
        data["buildSha256"]=hashlib.sha256((ROOT/"build/phase14a-web/main.dart.js").read_bytes()).hexdigest()
    base.with_suffix(".json").write_text(json.dumps(data,indent=2)+"\n")
    print(f"{base.name}: exit {status}",flush=True)
    return status

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checks",nargs="+")
    checks = parser.parse_args().checks
    status=0
    for name in checks:
        if name.startswith("p14a-") and re.fullmatch(r"p14a-[a-z-]+",name):
            cmd=["node","tools/phase07_ui.cjs",STACK,name]
        else:
            cmd=COMMANDS[name]
        status = run(name,cmd) or status
    sys.exit(status)
