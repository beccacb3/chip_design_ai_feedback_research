"""Shared classification of explicit functional failures."""

import re


def is_functional_failure(output: str) -> bool:
    """Recognize explicit functional rejection in simulator output."""

    # A timeout is not a confirmed functional rejection.
    if re.search(r"(?im)\b(?:timed out|timeout)\b", output):
        return False

    # Convention 1: $fatal with explicit failure marker (FAIL / FAILED)
    if re.search(r"(?im)^FATAL:[^\n]*\b(?:FAIL|FAILED)\b", output):
        return True

    # Convention 2: $display failure marker (FAIL / ERROR / MISMATCH) followed by $fatal.
    if re.search(r"(?im)^\s*(?:FAIL|ERROR|MISMATCH)\s*[:*]|\bmismatch\s*[:*]?", output):
        if re.search(r"(?im)^FATAL:", output):
            return True

    return False
