"""Shared classification of explicit functional failures."""

import re


def is_functional_failure(output: str) -> bool:
    """Recognize explicit functional rejection in simulator output."""

    # A timeout is not a confirmed functional rejection.
    if re.search(r"(?im)\b(?:timed out|timeout)\b", output):
        return False

    # Convention 1: $fatal(1, "FAIL: ...")
    if re.search(r"(?im)^FATAL:[^\n]*\bFAIL\b", output):
        return True

    # Convention 2: $display("FAIL: ...") followed by $fatal.
    if re.search(r"(?im)^\s*FAIL\s*:", output):
        if re.search(r"(?im)^FATAL:", output):
            return True

    return False
