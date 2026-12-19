"""Return true only for a complete, verified Checks run on the exact main SHA."""

from datetime import datetime, timedelta, timezone
import json
import re
import subprocess
import sys
from urllib.parse import urlencode


MAX_AGE = timedelta(hours=24)
EXPECTED_JOBS = {"Flutter and Rust", "Android ARM64", "verify"}


def gh_get(endpoint):
    return json.loads(subprocess.check_output(
        ["gh", "api", "-H", "X-GitHub-Api-Version: 2022-11-28", endpoint],
        stderr=subprocess.DEVNULL, timeout=40,
    ))


def page(payload, key):
    rows = payload.get(key) if isinstance(payload, dict) else None
    if (
        not isinstance(rows, list) or not rows
        or not positive_integer(payload.get("total_count"))
        or payload["total_count"] != len(rows)
    ):
        raise ValueError(f"empty or incomplete {key} page")
    if not all(isinstance(row, dict) for row in rows):
        raise ValueError(f"malformed {key} page")
    return rows


def positive_integer(value):
    return type(value) is int and value > 0


def succeeded(row):
    return row.get("status") == "completed" and row.get("conclusion") == "success"


def verified_attempt(repo, sha, get=gh_get, *, now=None):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        raise ValueError("invalid repository")
    if not re.fullmatch("[0-9a-f]{40}", sha):
        raise ValueError("a full commit SHA is required")
    now = now or datetime.now(timezone.utc)
    base = f"repos/{repo}/actions"
    query = urlencode(dict(event="push", branch="main", head_sha=sha, per_page=100))
    runs_url = f"{base}/workflows/checks.yml/runs?{query}"

    def latest_success():
        runs = page(get(runs_url), "workflow_runs")
        for run in runs:
            if not all((
                run.get("event") == "push",
                run.get("path") == ".github/workflows/checks.yml",
                run.get("head_branch") == "main",
                run.get("head_sha") == sha,
                all(
                    isinstance(run.get(key), dict) and run[key].get("full_name") == repo
                    for key in ("repository", "head_repository")
                ),
                all(positive_integer(run.get(key)) for key in ("id", "run_number", "run_attempt")),
            )):
                raise ValueError("unverified workflow origin")
        if len({run["run_number"] for run in runs}) != len(runs):
            raise ValueError("ambiguous run order")
        run = max(runs, key=lambda row: row["run_number"])
        if not succeeded(run):
            raise ValueError("latest main Checks run is not successful")
        updated = datetime.fromisoformat(run.get("updated_at") or "")
        if updated.tzinfo is None or not timedelta(0) <= now - updated <= MAX_AGE:
            raise ValueError("latest main Checks result is not current")
        return run["id"], run["run_attempt"]

    run_id, attempt = latest_success()
    jobs_url = f"{base}/runs/{run_id}/attempts/{attempt}/jobs?per_page=100"
    jobs = page(get(jobs_url), "jobs")
    if len(jobs) != len(EXPECTED_JOBS) or {job.get("name") for job in jobs} != EXPECTED_JOBS:
        raise ValueError("expected Checks jobs are missing, duplicated or changed")
    if not all(
        job.get("run_id") == run_id and job.get("head_sha") == sha and succeeded(job)
        for job in jobs
    ):
        raise ValueError("not all required jobs succeeded on the exact commit and run")
    # A rerun or newer push may have started while we fetched the jobs.
    if latest_success() != (run_id, attempt):
        raise ValueError("latest workflow run or attempt changed")
    return run_id, attempt


def main(repo, sha):
    try:
        run_id, attempt = verified_attempt(repo, sha)
    except (OSError, subprocess.SubprocessError, TypeError, ValueError) as exc:
        print(f"Running fresh Checks: {exc}", file=sys.stderr)
        print("false")
    else:
        print(f"Reusing main Checks run {run_id} attempt {attempt} for {sha}", file=sys.stderr)
        print("true")


if __name__ == "__main__":
    main(*sys.argv[1:])
