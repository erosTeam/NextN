#!/usr/bin/env python3
import json
import subprocess
import tempfile
from pathlib import Path


VALIDATOR = Path(__file__).resolve().parent / "validate_device_protocol_result.py"


def run_case(stdout: str, receive_stdout: str = "[Info]FileTransfer finish", install_args: list[str] | None = None, install_output: str = "", run_id: str | int | None = None, metadata_in_run: bool = True) -> subprocess.CompletedProcess[str]:
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        artifact = root / "received.json"
        artifact.write_text("{}", encoding="utf-8")
        manifest = root / "manifest.json"
        input_manifest = {"artifactDir": str(root)}
        if run_id is not None:
            input_manifest["runId"] = run_id
        manifest.write_text(json.dumps(input_manifest), encoding="utf-8")
        metadata = {
            "status": "completed",
            "commands": [
                {
                    "name": "native-test",
                    "argv": ["hdc", "-t", "device", "shell", "aa", "test"],
                    "stdout": stdout,
                    "stderr": "",
                },
                {
                    "name": "receive",
                    "argv": ["hdc", "-t", "device", "file", "recv", "/remote", str(artifact)],
                    "stdout": receive_stdout,
                    "stderr": "",
                },
            ],
        }
        if install_args is not None:
            metadata["commands"].insert(0, {
                "name": "install", "argv": ["hdc", "-t", "device", *install_args],
                "stdout": install_output, "stderr": "", "returncode": 0,
            })
        metadata_dir = root
        if isinstance(run_id, str) and run_id == "candidate-001" and metadata_in_run:
            metadata_dir = root / run_id
            metadata_dir.mkdir()
        (metadata_dir / "run-metadata.json").write_text(json.dumps(metadata), encoding="utf-8")
        return subprocess.run(["python3", str(VALIDATOR), str(manifest)], capture_output=True, text=True)


passed = run_case("OHOS_REPORT_RESULT: stream=Tests run: 1, Failure: 0, Error: 0, Pass: 1, Ignore: 0")
assert passed.returncode == 0, passed

errored = run_case("OHOS_REPORT_RESULT: stream=Tests run: 1, Failure: 0, Error: 1, Pass: 0, Ignore: 0")
assert errored.returncode != 0 and "error=1" in errored.stderr, errored

missing = run_case(
    "OHOS_REPORT_RESULT: stream=Tests run: 1, Failure: 0, Error: 0, Pass: 1, Ignore: 0",
    "[Fail]Error opening file: no such file or directory",
)
assert missing.returncode != 0 and "HDC receive failure" in missing.stderr, missing

# A transport exit of zero does not prove that the device accepted a package.
for args in (["install", "-r", "/candidate.hap"],
             ["shell", "bm", "install", "-r", "-d", "-p", "/candidate.hap"]):
    for output in ("error: failed to install bundle. code:9568263 error: install version downgrade.", ""):
        rejected = run_case(
            "OHOS_REPORT_RESULT: stream=Tests run: 1, Failure: 0, Error: 0, Pass: 1, Ignore: 0",
            install_args=args, install_output=output,
        )
        assert rejected.returncode != 0 and "installation did not report success" in rejected.stderr, rejected
    installed = run_case(
        "OHOS_REPORT_RESULT: stream=Tests run: 1, Failure: 0, Error: 0, Pass: 1, Ignore: 0",
        install_args=args, install_output="install bundle successfully.",
    )
    assert installed.returncode == 0, installed

# Scoped runs must read their own receipt and retain all failure checks.
summary = "Tests run: 1, Failure: 0, Error: 0, Pass: 1"
scoped = run_case(summary, run_id="candidate-001")
assert scoped.returncode == 0, scoped
scoped_failure = run_case(summary, run_id="candidate-001", install_args=["install", "-r", "/candidate.hap"], install_output="error: failed to install bundle")
assert scoped_failure.returncode != 0 and "installation did not report success" in scoped_failure.stderr, scoped_failure
stale_root = run_case(summary, run_id="candidate-001", metadata_in_run=False)
assert stale_root.returncode != 0 and "missing metadata" in stale_root.stderr, stale_root
for invalid_id in ("../parent", "/absolute", ".", "..", "", 1):
    invalid = run_case(summary, run_id=invalid_id)
    assert invalid.returncode != 0 and "invalid runId" in invalid.stderr, invalid

print("device protocol result validator: pass")
