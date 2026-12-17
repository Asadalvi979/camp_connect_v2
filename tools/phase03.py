"""Manage a disposable, unlinked Supabase native stack. Never print CLI keys."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shlex
import shutil
import subprocess
import sys
import tomllib
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
LOCAL = ROOT / ".phase03"
CLI = ROOT / "supabase/node_modules/.bin/supabase"
NAME = re.compile(r"campconnect-p03-[0-9a-f]{16}")


REVIEW_WORKERS = '\n[edge_runtime]\npolicy = "oneshot"\n'


# Exact hook section added in 12D; older owned workspaces lack it.
REGISTRATION_HOOK = ('\n[auth.hook.before_user_created]\nenabled = true\n'
                     'uri = "pg-functions://postgres/public/campus_registration_guard"\n')


def stack_config(template, name, offset):
    if not isinstance(offset, int) or offset < 0 or offset > 10000 or offset % 20:
        raise ValueError("Invalid local port allocation.")
    return (template.replace('project_id = "campconnect"', f'project_id = "{name}"')
            .replace("port = 54321", f"port = {54321 + offset}")
            .replace("port = 54322", f"port = {54322 + offset}"))


def prepare(legacy=False, registration_baseline=False):
    LOCAL.mkdir(mode=0o700, exist_ok=True)
    name = "campconnect-p03-" + secrets.token_hex(8)
    work = LOCAL / name
    work.mkdir(mode=0o700)
    source = ROOT / "supabase"
    target = work / "supabase"
    target.mkdir()
    config = (source / "config.toml").read_text()
    # Deliberately permit only the reviewed sections in the legacy config.
    parsed = tomllib.loads(config)
    if set(parsed) != {"project_id", "api", "db", "auth", "functions"}:
        raise ValueError("Review changed local configuration before starting.")
    if set(parsed["auth"]["email"]) != {"enable_confirmations", "otp_length", "otp_expiry", "max_frequency", "template"}:
        raise ValueError("Local Auth requires captured mail only.")
    if "env(" in config or "https://" in config or parsed["db"]["seed"]["enabled"]:
        raise ValueError("External configuration or automatic seeding denied.")
    used = {json.loads(p.read_text()).get("port_offset", 0) for p in LOCAL.glob("campconnect-p03-*/owner.json")}
    offset = next(n for n in range(0, 10001, 20) if n not in used)
    if legacy or registration_baseline:
        config = config.removesuffix(REGISTRATION_HOOK)
    (target / "config.toml").write_text(stack_config(config, name, offset))
    for pattern in ("migrations/*.sql", "templates/*.html", "functions/campus/*.ts", "functions/campus/*.mjs"):
        for file in source.glob(pattern):
            if registration_baseline and file.parent.name == "migrations" and file.name >= "202612160003_registration_guard.sql":
                continue
            if legacy and file.parent.name == "migrations" and file.name >= "202612110001_identity.sql":
                continue
            destination = target / file.relative_to(source)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(file, destination)
    (work / "owner.json").write_text(json.dumps({"name": name, "purpose": "disposable-synthetic", "port_offset": offset}))
    return name


def workspace(name):
    if not NAME.fullmatch(name):
        raise ValueError("Expected the generated disposable stack name.")
    work = LOCAL / name
    marker = json.loads((work / "owner.json").read_text())
    if work.resolve() != work or marker.get("name") != name or marker.get("purpose") != "disposable-synthetic":
        raise ValueError("Disposable stack ownership check failed.")
    config = (work / "supabase/config.toml").read_text()
    expected = stack_config((ROOT / "supabase/config.toml").read_text(), name, marker.get("port_offset", 0))
    prior = expected.removesuffix(REGISTRATION_HOOK)
    if config.removesuffix(REVIEW_WORKERS) not in (expected, prior, prior.replace('max_frequency = "60s"\n', "")) or "env(" in config or "https://" in config:
        raise ValueError("Unexpected local configuration; prepare a fresh workspace.")
    for entry in [work / ".env", *work.glob("supabase/**/.env*"),
                  work / "supabase/.temp/linked-project.json", work / "supabase/.temp/pooler-url"]:
        if entry.exists() or entry.is_symlink():
            raise ValueError("Local workspace contains an unexpected environment or link file.")
    actual = tomllib.loads(config)
    if actual["project_id"] != name or (work / "supabase/.temp/project-ref").exists():
        raise ValueError("Unexpected stack identity or linked metadata.")
    return work


def cli(work, *args):
    env = {k: os.environ[k] for k in ("PATH", "HOME", "USER", "LANG", "SSL_CERT_FILE") if k in os.environ}
    env.update(SUPABASE_HOME=str(LOCAL / "cli"), SUPABASE_EXPERIMENTAL_STACK_ENABLED="1",
               SUPABASE_TELEMETRY_DISABLED="1", SUPABASE_STACK=work.name, NO_COLOR="1")
    result = subprocess.run([CLI, *args, "--workdir", str(work)], cwd=work,
                            env=env, capture_output=True, text=True)
    if result.returncode:
        # CLI output and status may contain keys or DB URLs. Surface only safe categories.
        combined = (result.stderr + result.stdout).lower()
        markers = [word for word in ("checksum", "permission denied", "eacces", "eperm", "timeout",
                   "connection refused", "not found", "failed to download", "unhealthy", "migration",
                   "network", "unknown", "config", "unsupported", "403", "404", "502", "postgres",
                   "already in use", "pg_cron", "storage", "edge", "dns", "enotfound") if word in combined]
        for line in result.stderr.splitlines():
            if re.search(r"fail|error|download|timeout|timed out|tar:|exit code|socket|ECONN|ENOTFOUND", line, re.I):
                if re.search(r"password|token|secret|authorization|publishable|postgres(?:ql)?://|api.?key|bearer", line, re.I):
                    continue
                safe = re.sub(r"https?://[^\s]+", "[artifact or service]", line)
                safe = re.sub(r"[A-Za-z0-9_+/=.-]{30,}", "[identifier]", safe)
                print(safe[:280], file=sys.stderr)
        raise RuntimeError(f"Local CLI {args[0]} exited {result.returncode}: " + ", ".join(markers))
    return result.stdout


def local_url(raw, schemes):
    url = urlsplit(raw)
    if url.scheme not in schemes or url.hostname not in {"127.0.0.1", "localhost", "::1"} or not url.port:
        raise ValueError("The CLI returned a non-loopback service.")
    if url.query or url.fragment:
        raise ValueError("Service URL options are not accepted.")
    if url.scheme == "http" and (url.username or url.password or url.path not in ("", "/")):
        raise ValueError("Unexpected local HTTP origin.")
    if url.scheme in ("postgres", "postgresql") and url.path != "/postgres":
        raise ValueError("Unexpected local database.")
    return url


def settings(work):
    states = [json.loads(path.read_text()) for path in (LOCAL / "cli/stacks").glob("*/state.json")]
    owned = [s for s in states if s["identity"]["projectRoot"] == str(work)
             and s["identity"]["stackName"] == work.name and s["runtime"] == "native"]
    if len(owned) != 1:
        raise ValueError("No unique native stack belongs to this working directory.")
    raw = {}
    for line in cli(work, "status", "--stack", work.name, "--env").splitlines():
        match = re.fullmatch(r"(?:export )?([A-Z][A-Z0-9_]*)=(.*)", line.strip())
        if match:
            values = shlex.split(match[2])
            if len(values) == 1:
                raw[match[1]] = values[0]
    if raw.get("PUBLISHABLE_KEY") != owned[0]["credentials"]["publishableKey"]:
        raise ValueError("Published API settings belong to a different instance.")
    for k in ("API_URL", "DB_URL", "MAILPIT_URL"):
        if k not in raw and k == "MAILPIT_URL":
            raw[k] = raw.get("INBUCKET_URL", "")
        local_url(raw[k], {"postgresql", "postgres"} if k == "DB_URL" else {"http"})
    return raw


def manifest(work, profile, emulator):
    vals = settings(work)
    host = "10.0.2.2" if emulator else "127.0.0.1"
    url = f"http://{host}:{local_url(vals['API_URL'], {'http'}).port}"
    key = vals["PUBLISHABLE_KEY"]
    if not re.fullmatch(r"sb_publishable_[A-Za-z0-9_-]{12,}", key):
        raise ValueError("Expected a public publishable key from this stack.")
    digest = hashlib.sha256(f"{profile}\n{url}\n{key}".encode()).hexdigest()
    dest = work / (profile + ("-android" if emulator else "") + ".json")
    dest.write_text(json.dumps(dict(CAMPUS_ENV=profile, SUPABASE_URL=url,
                                    SUPABASE_PUBLISHABLE_KEY=key, CAMPUS_CONFIG_SHA256=digest)))
    print(dest)


FOCUSED_ACCEPTANCE = {
    "registration-baseline": "integration/phase12d.mjs",
    "registration-cutover": "integration/phase12d.mjs",
    "registration-conflicts": "integration/phase12d.mjs",
    "health-review": "integration/health.mjs",
    "messaging-staging": "integration/phase14.mjs",
    "messaging-policy-review": "integration/phase14.mjs",
    "messaging-file-review": "integration/phase14.mjs",
    "messaging-review": "integration/phase14.mjs",
    "messaging": "integration/phase14.mjs",
    "messaging-visibility": "integration/phase14.mjs",
    "messaging-concurrency": "integration/phase14.mjs",
    "projects": "integration/phase13.mjs",
    "shared-fixtures": "integration/phase03.mjs",
    "mentorship-inventory": "integration/mentorship-inventory.mjs",
    "mentorship": "integration/phase12.mjs",
    "profiles-graduation": "integration/phase07.mjs",
    "community-author": "integration/phase09.mjs",
    "academic-range-access": "integration/phase11.mjs",
    "academic-delivery-contract": "integration/phase11.mjs",
    "academic-replacement-final": "integration/phase11.mjs",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["prepare", "prepare-legacy", "prepare-registration-baseline", "enable-registration-hook", "rehearse", "rehearse-projects", "rehearse-messaging", "stage-migrations", "stage-functions", "start", "start-review", "stop", "manifest", "check", "health", "migrate", "integration", "acceptance", "expiry", "identity", "profiles", *FOCUSED_ACCEPTANCE, "catalog", "cms", "cms-legacy-profile", "academic-outcomes", "academic-recovery-start", "academic-recovery-resume", "academic-formats", "academic-documents", "academic-r2", "academic-size", "academic-access-final", "academic-files", "feed-search", "community-fixture", "community", "community-events", "community-recovery", "community-realtime", "review-mail", "password-policy", "drafts", "demo", "backup", "restore"])
    parser.add_argument("name", nargs="?")
    parser.add_argument("--profile", choices=["test", "development"], default="test")
    parser.add_argument("--emulator", action="store_true")
    parser.add_argument("--source", help="Separate owned stack for restore verification")
    parser.add_argument("--single-request-workers", action="store_true", help="Dispose each local review worker after its request")
    args = parser.parse_args()
    if args.single_request_workers and args.action != "start-review":
        parser.error("--single-request-workers requires start-review")
    if args.action in ("prepare", "prepare-legacy", "prepare-registration-baseline"):
        print(prepare(legacy=args.action == "prepare-legacy", registration_baseline=args.action == "prepare-registration-baseline"))
        return
    work = workspace(args.name or "")
    if args.action == "enable-registration-hook":
        # The guarded operator runs this after migrating the database, then restarts Auth.
        expected = stack_config((ROOT / "supabase/config.toml").read_text(), work.name,
                                json.loads((work / "owner.json").read_text())["port_offset"])
        target = work / "supabase/config.toml"
        if target.read_text() not in (expected, expected.removesuffix(REGISTRATION_HOOK)):
            raise ValueError("Expected the reviewed pre-hook or current test configuration.")
        target.write_text(expected)
        print("Staged reviewed local registration hook")
    elif args.action in ("start", "start-review"):
        extra = []
        if args.action == "start-review":
            # Headless local acceptance uses the normal runtime with fewer optional services.
            if hasattr(os, "sched_getaffinity"):
                os.sched_setaffinity(0, set(sorted(os.sched_getaffinity(0))[:2]))
            extra = ["--exclude", "studio,analytics,pooler"]
        target = work / "supabase/config.toml"
        previous = target.read_text()
        config = previous.removesuffix(REVIEW_WORKERS) + (REVIEW_WORKERS if args.single_request_workers else "")
        if previous != config:
            target.write_text(config)
        try:
            cli(work, "stack", "start", "--stack", work.name, "--runtime", "native", "--preparation", "on-demand", *extra)
        except BaseException:
            if previous != config:
                target.write_text(previous)
            raise
        print("Started", work.name)
    elif args.action == "stop":
        cli(work, "stack", "stop", "--stack", work.name)
        target = work / "supabase/config.toml"
        config = target.read_text()
        if config.endswith(REVIEW_WORKERS):
            target.write_text(config.removesuffix(REVIEW_WORKERS))
        print("Stopped", work.name)
    elif args.action == "manifest":
        manifest(work, args.profile, args.emulator)
    else:
        cfg = settings(work)
        if args.action in ("rehearse-projects", "rehearse-messaging"):
            # This qualification may populate only a newly prepared synthetic legacy stack.
            target = work / "supabase/migrations"
            paths = sorted((ROOT / "supabase/migrations").glob("*.sql"))
            existing = sorted(target.glob("*.sql"))
            baseline = [p for p in paths if p.name < "202612110001_identity.sql"]
            if [(p.name, p.read_bytes()) for p in existing] != [(p.name, p.read_bytes()) for p in baseline]:
                raise ValueError("Prepare a fresh legacy workspace for historical reconciliation.")
            messaging = args.action == "rehearse-messaging"
            cutover = "202612160004_private_messaging.sql" if messaging else "202612150002_project_collaboration.sql"
            before = [p for p in paths if p.name < cutover]
            for path in before[len(baseline):]:
                shutil.copyfile(path, target / path.name)
            cli(work, "migration", "up")
            payload = json.dumps({"name": work.name, "settings": cfg})
            runner = "direct-history.mjs" if messaging else "project-history.mjs"
            def verify_history(mode):
                subprocess.run(["node", str(ROOT / "supabase/integration" / runner), mode],
                               cwd=work, input=payload, text=True, env={"PATH": os.environ["PATH"]}, check=True)
            verify_history("seed")
            for path in paths[len(before):]:
                shutil.copyfile(path, target / path.name)
            cli(work, "migration", "up")
            verify_history("verify")
        elif args.action == "rehearse":
            target = work / "supabase/migrations"
            source = ROOT / "supabase/migrations"
            migration = "202612110001_identity.sql"
            historical = sorted(p.name for p in source.glob("*.sql") if p.name < migration)
            if sorted(p.name for p in target.glob("*.sql")) != historical or any(
                    (target / n).read_bytes() != (source / n).read_bytes() for n in historical):
                raise ValueError("Rehearsal requires a newly prepared historical workspace.")
            cli(work, "migration", "up")
            payload = json.dumps({"name":work.name,"settings":cfg})
            def rehearsal(mode):
                subprocess.run(["node", str(ROOT / "supabase/integration/rehearse.mjs"), mode],
                               cwd=work, input=payload, text=True, env={"PATH":os.environ["PATH"]}, check=True)
            rehearsal("baseline")
            community_start = "202612120010_community_authority.sql"
            for path in sorted(source.glob("*.sql")):
                if migration <= path.name < community_start:
                    shutil.copyfile(path, target / path.name)
            cli(work, "migration", "up")
            rehearsal("community-rollback")
            for path in sorted(source.glob("*.sql")):
                if path.name >= community_start:
                    shutil.copyfile(path, target / path.name)
            cli(work, "migration", "up")
            rehearsal("verify")
        elif args.action == "stage-functions":
            for source in (ROOT / "supabase/functions/campus").iterdir():
                if source.is_file() and source.suffix in (".ts", ".mjs"):
                    shutil.copyfile(source, work / "supabase/functions/campus" / source.name)
            print("Staged local campus functions", work.name)
        elif args.action == "stage-migrations":
            target = work / "supabase/migrations"
            source = ROOT / "supabase/migrations"
            installed = sorted(target.glob("*.sql"))
            available = sorted(source.glob("*.sql"))
            if not installed or [(p.name,p.read_bytes()) for p in installed] != [
                    (p.name,p.read_bytes()) for p in available[:len(installed)]]:
                raise ValueError("Existing disposable migration history differs.")
            for path in available[len(installed):]:
                shutil.copyfile(path, target / path.name)
                print("Staged local migration", path.name)
        elif args.action == "migrate":
            current = sorted((ROOT / "supabase/migrations").glob("*.sql"))
            copies = sorted((work / "supabase/migrations").glob("*.sql"))
            if [(p.name, p.read_bytes()) for p in current] != [(p.name, p.read_bytes()) for p in copies]:
                raise ValueError("Disposable migrations differ from the repository.")
            # v3 targets local by default. The stack and workdir are explicit, with no remote flags.
            cli(work, "migration", "up")
            print("Verified local migration command:", ", ".join(p.name for p in copies))
        elif args.action == "check":
            for k in ("API_URL", "DB_URL", "MAILPIT_URL", "STUDIO_URL"):
                if k == "STUDIO_URL" and k not in cfg:
                    continue
                url = local_url(cfg[k], {"http", "postgresql", "postgres"})
                print(k, url.hostname, url.port)
        else:
            payload = {"name": work.name, "settings": cfg}
            if args.action == "restore":
                source = workspace(args.source or "")
                if source == work:
                    raise ValueError("Restore requires a different disposable stack.")
                payload["snapshot"] = str(source / "backup.json")
            scripts = {"academic-recovery-start":"integration/phase11.mjs","academic-recovery-resume":"integration/phase11.mjs","academic-outcomes":"integration/academic-outcomes.mjs","academic-access-final":"integration/phase11.mjs","academic-size":"integration/phase11.mjs","academic-r2":"integration/phase11.mjs","academic-documents":"integration/phase11.mjs","academic-formats":"integration/phase11.mjs","academic-files":"integration/phase11.mjs","feed-search":"integration/phase10.mjs","community-recovery":"integration/phase09-events.mjs","community-events":"integration/phase09-events.mjs","community":"integration/phase09.mjs","community-realtime":"integration/phase09.mjs","community-fixture":"integration/phase09-reviewed-fixture.mjs","cms-legacy-profile":"integration/phase08a.mjs","cms":"integration/phase08a.mjs","catalog":"integration/phase08.mjs","review-mail":"integration/review-mail.mjs", "password-policy":"integration/password-policy.mjs", "profiles": "integration/phase07.mjs", "drafts": "integration/phase05.mjs", "identity": "integration/phase04.mjs", "health": "integration/health.mjs", "demo": "local-demo.mjs", "backup": "integration/recovery.mjs",
                       "restore": "integration/recovery.mjs"}
            scripts.update(FOCUSED_ACCEPTANCE)
            script = scripts.get(args.action, "integration/phase03.mjs")
            result = subprocess.run(["node", str(ROOT / "supabase" / script), "--" + args.action], cwd=work,
                                    input=json.dumps(payload), text=True, env={"PATH": os.environ["PATH"]})
            sys.exit(result.returncode)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        main()
    except (OSError, ValueError, KeyError, RuntimeError) as err:
        sys.exit(str(err))
