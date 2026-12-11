import unittest
from pathlib import Path
from unittest.mock import patch

import phase03


class IsolationTests(unittest.TestCase):
    def test_remote_or_unnamed_service_is_rejected(self):
        for url in ("https://example.supabase.co:443", "http://127.0.0.1.evil.invalid:54321",
                    "http://127.0.0.1", "http://user@127.0.0.1:54321", "http://127.0.0.1:54321/path", "http://127.0.0.1@other.invalid:54321"):
            with self.subTest(url=url), self.assertRaises(ValueError):
                phase03.local_url(url, {"http"})

    def test_no_hosted_or_parent_workdir(self):
        for name in ("production", "../outside", "campconnect", ""):
            with self.subTest(name=name), self.assertRaises(ValueError):
                phase03.workspace(name)

    def test_cli_does_not_inherit_service_or_database_overrides(self):
        with patch.dict("os.environ", {"CAMPUS_DATABASE_URL": "invalid",
                "SUPABASE_ACCESS_TOKEN": "invalid", "PGHOST": "invalid", "DOCKER_HOST":"invalid"}):
            with patch("subprocess.run") as run:
                run.return_value.returncode = 0
                phase03.cli(Path("/tmp"), "status")
                env = run.call_args.kwargs["env"]
                for key in ("CAMPUS_DATABASE_URL", "SUPABASE_ACCESS_TOKEN", "PGHOST", "DOCKER_HOST"):
                    self.assertNotIn(key, env)
