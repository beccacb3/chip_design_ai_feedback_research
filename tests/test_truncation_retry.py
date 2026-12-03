import unittest
from unittest.mock import Mock

from framework.control_loop import _call_with_truncation_retry


class TestTruncationRetry(unittest.TestCase):

    def invoke(self, fn):
        return _call_with_truncation_retry(
            fn, "model", [{"role": "user", "content": "test"}],
            seed=0,
        )

    def test_success_without_retry(self):
        fn = Mock(return_value="complete")
        self.assertEqual(self.invoke(fn), "complete")
        self.assertEqual(fn.call_count, 1)

    def test_truncation_then_success(self):
        fn = Mock(side_effect=[
            RuntimeError("Incomplete model response: length"),
            "complete",
        ])

        self.assertEqual(self.invoke(fn), "complete")
        self.assertEqual(fn.call_count, 2)
        self.assertEqual(fn.call_args_list[0], fn.call_args_list[1])

    def test_repeated_truncation_stops(self):
        fn = Mock(side_effect=RuntimeError(
            "Incomplete model response: length"
        ))

        with self.assertRaisesRegex(RuntimeError, "length"):
            self.invoke(fn)

        self.assertEqual(fn.call_count, 2)

    def test_budget_failure_not_retried(self):
        fn = Mock(side_effect=RuntimeError(
            "Local budget check: limit exceeded"
        ))

        with self.assertRaisesRegex(RuntimeError, "budget"):
            self.invoke(fn)

        self.assertEqual(fn.call_count, 1)

    def test_other_incomplete_response_not_retried(self):
        fn = Mock(side_effect=RuntimeError(
            "Incomplete model response: content_filter"
        ))

        with self.assertRaisesRegex(RuntimeError, "content_filter"):
            self.invoke(fn)

        self.assertEqual(fn.call_count, 1)

    def test_budget_failure_during_retry(self):
        fn = Mock(side_effect=[
            RuntimeError("Incomplete model response: length"),
            RuntimeError("Local budget check: limit exceeded"),
        ])

        with self.assertRaisesRegex(RuntimeError, "budget"):
            self.invoke(fn)

        self.assertEqual(fn.call_count, 2)


if __name__ == "__main__":
    unittest.main()
