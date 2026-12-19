"""Offline fixtures for the tag, main Checks reuse, draft, and Android release gates."""

from contextlib import redirect_stderr, redirect_stdout
from datetime import datetime
from io import StringIO
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import reuse_main_checks

TOOL = Path(__file__).resolve().parent
TAG = "v1.0.1-rc.1+9"
COMMIT = "a" * 40
CERT = "eb90924abe30e5edd7cb230a1887f1dc463cc8b446aca5b909e3dbcffa6e9efd"
APK = f"KGMusic-{TAG}-android-arm64-v8a.apk"
ZIP = f"KGMusic-{TAG}-windows-x64.zip"


class ReleaseGates(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.temp = Path(directory.name)
        self.env = {
            "PATH": f"{self.temp}:{os.defpath}",
            "LC_ALL": "C",
            "GIT_TERMINAL_PROMPT": "0",
            "GH_REPO": "fixture/app",
            "RELEASE_TAG": TAG,
            "TARGET_COMMIT": COMMIT,
            "RELEASE_ID": "42",
            "PRERELEASE": "true",
            "ANDROID_SHA256": "1" * 64,
            "WINDOWS_SHA256": "2" * 64,
        }
        # A regression must not find the real clients or inherit credentials.
        # Tests that expect a call replace the corresponding guard explicitly.
        for client in ("git", "gh", "curl"):
            self.script(client, f'echo "unexpected {client} in release fixture" >&2; exit 125')

    def script(self, name, body):
        path = self.temp / name
        path.write_text(f"#!/bin/sh\nset -eu\n{body}\n")
        path.chmod(0o700)
        return path

    def run_gate(self, name, *arguments):
        return subprocess.run(
            ["bash", TOOL / name, *arguments],
            env=self.env,
            text=True,
            capture_output=True,
            check=False,
            timeout=20,
        )

    def test_versions(self):
        for tag, args, expected in [
            (TAG, ("44",), ("build_number=9", "prerelease=true")),
            ("v1.0.1+10", ("44",), ("build_number=10", "prerelease=false")),
            ("v1.0.1", ("44",), ("build_number=44", "prerelease=false")),
            ("v65535.0.1+65535", (), ("build_number=65535",)),
        ]:
            with self.subTest(tag=tag):
                result = self.run_gate("release_version.sh", tag, *args)
                self.assertEqual(result.returncode, 0, result.stderr)
                for output in expected:
                    self.assertIn(output, result.stdout.splitlines())
        for tag in ("v1.0.1-rc.1", "v1.0.1-rc.0+9", "v01.0.1+9", "v1.0.1+0",
                    "v1.0.1+65536", "v1.0.1-nightly+9", "v1.0.1+9;date"):
            with self.subTest(tag=tag):
                self.assertNotEqual(self.run_gate("release_version.sh", tag, "44").returncode, 0)

    def draft(self, **overrides):
        self.script("git", f"printf '%s\\trefs/tags/%s\\n%s\\trefs/tags/%s^{{}}\\n' "
                    f"{'f' * 40} \"$RELEASE_TAG\" {COMMIT} \"$RELEASE_TAG\"")
        data = {
            "id": 42, "tag_name": TAG, "draft": True, "prerelease": True,
            "assets": [
                {"name": APK, "digest": f"sha256:{'1' * 64}", "state": "uploaded", "size": 8},
                {"name": ZIP, "digest": f"sha256:{'2' * 64}", "state": "uploaded", "size": 16},
            ],
        } | overrides
        path = self.temp / "release.json"
        path.write_text(json.dumps(data))
        self.script("gh", f'case "$2" in --paginate) printf "[\\n"; cat "{path}"; printf "]\\n";; *) cat "{path}";; esac')
        return data

    def test_matching_draft_has_exactly_the_expected_assets(self):
        self.draft()
        self.assertEqual(self.run_gate("release_draft.sh", "find").stdout.strip(), "42")
        result = self.run_gate("release_draft.sh", "complete")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.env["TARGET_COMMIT"] = "0" * 40
        self.assertNotEqual(self.run_gate("release_draft.sh", "complete").returncode, 0)

    def test_uses_new_draft_response_id_without_relisting(self):
        self.draft()
        path = self.temp / "release.json"
        self.script("gh",
                    'if [ "$2" = "--paginate" ]; then echo "[]"; '
                    'elif [ "$2" = "--method" ]; then '
                    '[ "$3" = POST ]; [ "$4" = repos/fixture/app/releases ]; '
                    f'echo 42; else cat "{path}"; fi')
        result = self.run_gate("release_draft.sh", "prepare")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "42")

    def test_refuse_public_wrong_release_or_prerelease_mismatch(self):
        for override in ({"draft": False}, {"id": 43}, {"tag_name": "v2.0.0"}, {"prerelease": False}):
            with self.subTest(override=override):
                self.draft(**override)
                self.assertNotEqual(self.run_gate("release_draft.sh", "check").returncode, 0)

    def test_refuse_incomplete_unknown_or_corrupt_uploads(self):
        first, second = self.draft()["assets"]
        for assets in ([first], [first, second, {**first, "name": "unexpected.zip"}],
                       [first, {**second, "size": 0}], [first, {**second, "state": "starter"}],
                       [first, {**second, "digest": "sha256:wrong"}]):
            with self.subTest(assets=assets):
                self.draft(assets=assets)
                self.assertNotEqual(self.run_gate("release_draft.sh", "complete").returncode, 0)

    def android(self, signer=CERT, code="2009", abi="arm64-v8a", baseline="2008"):
        self.env["APKSIGNER"] = str(self.script(
            "apksigner", f'echo "Signer #1 certificate SHA-256 digest: {signer}"'))
        self.env["AAPT2"] = str(self.script(
            "aapt2", f"case \"$3\" in *old.apk) name=1.0.0; code={baseline};; "
            f"*) name=1.0.1; code={code};; esac\n"
            "echo \"package: name='com.zephyrixel.kgmusic' versionCode='$code' versionName='$name'\""))
        apk = self.temp / "new.apk"
        with ZipFile(apk, "w") as package:
            for lib in ("libapp.so", "libflutter.so", "libkugou_bridge.so"):
                package.writestr(f"lib/{abi}/{lib}", b"fixture")
            for notice in ("LICENSE", "NOTICE", "THIRD_PARTY_NOTICES.md", "THIRD_PARTY_RUST_NOTICES.txt"):
                package.writestr(f"assets/flutter_assets/{notice}", b"fixture")
        return self.run_gate("verify_release_apk.sh", apk, self.temp / "old.apk", "1.0.1")

    def test_certificate_only_gate_uses_pinned_public_fingerprint(self):
        self.env["APKSIGNER"] = str(self.script(
            "apksigner", f'echo "Signer #1 certificate SHA-256 digest: {CERT}"'))
        pin = self.run_gate("verify_release_apk.sh", "--trusted-certificate")
        self.assertEqual(pin.stdout.strip(), CERT)
        result = self.run_gate("verify_release_apk.sh", "--certificate", self.temp / "old.apk")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_build_tools_37_lists_one_certificate_per_scheme(self):
        pairs = [((CERT, CERT), 0), ((CERT, "0" * 64), 1)]
        for (v2, v3), expected in pairs:
            with self.subTest(v2=v2, v3=v3):
                self.env["APKSIGNER"] = str(self.script(
                    "apksigner",
                    f'echo "V2 Signer: certificate SHA-256 digest: {v2}"\n'
                    f'echo "V3.1 Signer: certificate SHA-256 digest: {v3}"'))
                result = self.run_gate("verify_release_apk.sh", "--certificate", self.temp / "old.apk")
                self.assertEqual(result.returncode, expected, result.stderr)

    def test_android_compares_the_existing_preview_manifest(self):
        self.assertEqual(self.android(code="2012", baseline="2011").returncode, 0)
        self.assertNotEqual(self.android(code="2011", baseline="2011").returncode, 0)

    def test_android_signature_abi_and_upgrade_code(self):
        result = self.android()
        self.assertEqual(result.returncode, 0, result.stderr)
        for broken in ({"signer": "0" * 64}, {"code": "2008"}, {"abi": "x86_64"}):
            with self.subTest(broken=broken):
                self.assertNotEqual(self.android(**broken).returncode, 0)


class VerifiedMainChecks(unittest.TestCase):
    repo = "fixture/app"
    now = datetime.fromisoformat("2026-12-19T08:00:00+00:00")
    checks_url = (
        "repos/fixture/app/actions/workflows/checks.yml/runs"
        f"?event=push&branch=main&head_sha={COMMIT}&per_page=100"
    )

    @staticmethod
    def run_row(**overrides):
        return {
            "id": 42, "run_number": 13, "run_attempt": 1,
            "event": "push", "path": ".github/workflows/checks.yml",
            "head_branch": "main", "head_sha": COMMIT,
            "repository": {"full_name": "fixture/app"},
            "head_repository": {"full_name": "fixture/app"},
            "status": "completed", "conclusion": "success",
            "updated_at": "2026-12-19T07:00:00Z",
        } | overrides

    @staticmethod
    def job_rows():
        return [
            {"name": name, "run_id": 42, "head_sha": COMMIT,
             "status": "completed", "conclusion": "success"}
            for name in ("Flutter and Rust", "Android ARM64", "verify")
        ]

    def lookup(self, runs, jobs=None, latest=None, attempt=1):
        expected = [(self.checks_url, {"workflow_runs": runs, "total_count": len(runs)})]
        if jobs is not None:
            expected += [
                (f"repos/{self.repo}/actions/runs/42/attempts/{attempt}/jobs?per_page=100",
                 {"jobs": jobs, "total_count": len(jobs)}),
                (self.checks_url, {"workflow_runs": latest if latest is not None else runs,
                                  "total_count": len(latest if latest is not None else runs)}),
            ]
        responses = iter(expected)

        def get(url):
            requested, response = next(responses)
            self.assertEqual(url, requested)
            return response

        return reuse_main_checks.verified_attempt(self.repo, COMMIT, get, now=self.now)

    def test_reuses_required_jobs_of_exact_main_attempt(self):
        run = self.run_row(run_attempt=2)
        older = self.run_row(id=40, run_number=12, conclusion="failure")
        self.assertEqual(self.lookup([older, run], self.job_rows(), attempt=2), (42, 2))

    def test_latest_pending_or_unsuccessful_run_does_not_use_older_green_run(self):
        older = self.run_row(id=40, run_number=12)
        for status, conclusion in (
            ("in_progress", None), ("queued", None), ("completed", "failure"),
            ("completed", "cancelled"), ("completed", "skipped"),
        ):
            with self.subTest(status=status, conclusion=conclusion):
                current = self.run_row(run_attempt=2, status=status, conclusion=conclusion)
                with self.assertRaisesRegex(ValueError, "latest main Checks"):
                    self.lookup([older, current])

    def test_old_or_future_main_result_is_not_reused(self):
        for updated_at in ("2026-12-18T07:59:59Z", "2026-12-19T08:00:01Z"):
            with self.subTest(updated_at=updated_at):
                with self.assertRaisesRegex(ValueError, "not current"):
                    self.lookup([self.run_row(updated_at=updated_at)])

    def test_rejects_non_main_or_untrusted_workflow_origin(self):
        for changed in (
            {"head_sha": "0" * 40}, {"event": "pull_request"}, {"event": "workflow_dispatch"},
            {"head_branch": "feature"}, {"path": ".github/workflows/desktop.yml"},
            {"repository": {"full_name": "other/app"}}, {"head_repository": None},
            {"head_repository": {"full_name": "fork/app"}}, {"run_attempt": "1"},
        ):
            with self.subTest(changed=changed):
                with self.assertRaisesRegex(ValueError, "workflow origin"):
                    self.lookup([self.run_row(**changed)])

    def test_rejects_missing_duplicate_failed_or_mismatched_jobs(self):
        one, two, three = self.job_rows()
        for jobs in (
            [one, two], [one, two, two], [one, two, three | {"name": "other"}],
            [one, two, three | {"conclusion": "failure"}],
            [one, two, three | {"status": "in_progress"}],
            [one, two, three | {"head_sha": "0" * 40}],
            [one, two, three | {"run_id": 41}],
        ):
            with self.subTest(jobs=jobs):
                with self.assertRaisesRegex(ValueError, "expected Checks jobs|not all required jobs"):
                    self.lookup([self.run_row()], jobs)

    def test_rejects_rerun_or_new_push_that_starts_during_read(self):
        run = self.run_row()
        for latest in (run | {"run_attempt": 2}, run | {"id": 43, "run_number": 14}):
            with self.subTest(latest=latest):
                with self.assertRaisesRegex(ValueError, "changed"):
                    self.lookup([run], self.job_rows(), [latest])

    def test_rejects_partial_api_page_and_ambiguous_run_order(self):
        run = self.run_row()
        with self.assertRaisesRegex(ValueError, "empty or incomplete"):
            reuse_main_checks.verified_attempt(
                self.repo, COMMIT, lambda _: {"workflow_runs": [run], "total_count": 2},
            )
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            self.lookup([run, run | {"id": 43}])

    def test_cli_fails_closed_when_api_is_unavailable_or_malformed(self):
        for error in (
            subprocess.CalledProcessError(1, ["gh"]), subprocess.TimeoutExpired(["gh"], 20),
            json.JSONDecodeError("invalid", "", 0),
        ):
            with self.subTest(error=error), patch.object(
                reuse_main_checks, "verified_attempt", side_effect=error,
            ), redirect_stdout(StringIO()) as out, redirect_stderr(StringIO()) as err:
                reuse_main_checks.main(self.repo, COMMIT)
                self.assertEqual(out.getvalue(), "false\n")
                self.assertIn("Running fresh Checks:", err.getvalue())


if __name__ == "__main__":
    unittest.main()
