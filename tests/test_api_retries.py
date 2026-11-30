import io
import urllib.error
import unittest
from unittest.mock import patch, call

from test_api_safeguards import TestAPISafeguards
from framework.llm import call_llm


class TestAPIRetries(TestAPISafeguards):

    def rate_limit(self):
        return urllib.error.HTTPError(
            url="https://openrouter.ai/api/v1/chat/completions",
            code=429,
            msg="Too Many Requests",
            hdrs={},
            fp=io.BytesIO(b'{"error":"rate limited"}'),
        )

    @patch("framework.llm.time.sleep")
    def test_recovers_after_rate_limit(self, sleep):
        self.response()
        response = self.urlopen.return_value

        self.urlopen.side_effect = [
            self.rate_limit(),
            self.rate_limit(),
            response,
        ]

        result = call_llm(self.model, "offline prompt")

        self.assertEqual(result.cost_usd, 0.001)
        self.assertEqual(self.urlopen.call_count, 3)
        self.assertEqual(sleep.call_args_list, [call(15), call(30)])
        self.assertEqual(len(self.records()), 1)

    @patch("framework.llm.time.sleep")
    def test_retry_limit(self, sleep):
        self.urlopen.side_effect = [
            self.rate_limit() for _ in range(6)
        ]

        with self.assertRaisesRegex(RuntimeError, "HTTP 429"):
            call_llm(self.model, "offline prompt")

        self.assertEqual(self.urlopen.call_count, 6)
        self.assertEqual(
            sleep.call_args_list,
            [call(15), call(30), call(60), call(120), call(120)],
        )

    @patch("framework.llm.time.sleep")
    def test_non_retryable_error(self, sleep):
        self.urlopen.side_effect = urllib.error.HTTPError(
            url="https://openrouter.ai/api/v1/chat/completions",
            code=401,
            msg="Unauthorized",
            hdrs={},
            fp=io.BytesIO(b'{"error":"unauthorized"}'),
        )

        with self.assertRaisesRegex(RuntimeError, "HTTP 401"):
            call_llm(self.model, "offline prompt")

        self.assertEqual(self.urlopen.call_count, 1)
        sleep.assert_not_called()


if __name__ == "__main__":
    unittest.main(verbosity=2)
