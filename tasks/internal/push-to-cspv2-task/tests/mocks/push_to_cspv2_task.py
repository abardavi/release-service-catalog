"""Mock the internal CSPv2 task."""

from __future__ import annotations

import os
from pathlib import Path


def main() -> int:
    """Write a successful result for the restored release-file check."""
    if os.environ.get("PARAM_ARTIFACT_DIR") != "/var/workdir/release":
        raise SystemExit(f"Unexpected artifact directory: {os.environ.get('PARAM_ARTIFACT_DIR')}")

    Path(os.environ["RESULT_RESULT"]).write_text("Success", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
