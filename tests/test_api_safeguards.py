"""Offline tests: no real OpenRouter requests are made."""
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from framework.llm import call_llm
from framework.models import ModelConfig


class TestAPISafeguards(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.log = Path(self.tmp.name) / 'usage.jsonl'
        env = patch.dict(os.environ, {'OPENROUTER_API_KEY': 'offline-test-key', 'LLM_BUDGET_USD': '0.50', 'LLM_USAGE_LOG': str(self.log)})
        env.start()
        self.addCleanup(env.stop)
        network = patch('framework.llm.urllib.request.urlopen')
        self.urlopen = network.start()
        self.addCleanup(network.stop)
        self.model = ModelConfig(name='gemini_flash_lite', model_id='google/gemini-2.5-flash-lite', max_tokens=8192)

    def response(self, cost=0.001, finish='stop', content='module tb; endmodule'):
        usage = {'prompt_tokens': 100, 'completion_tokens': 50}
        if cost is not None:
            usage['cost'] = cost
        body = {'id': 'offline-generation', 'usage': usage, 'choices': [{'finish_reason': finish, 'message': {'content': content}}]}
        self.urlopen.return_value.__enter__.return_value.read.return_value = json.dumps(body).encode()

    def records(self):
        return [json.loads(line) for line in self.log.read_text().splitlines()]

    def test_success_and_persistent_usage(self):
        self.response()
        for _ in range(2):
            result = call_llm(self.model, 'offline prompt', seed=0)
            self.assertEqual(result.cost_usd, 0.001)
        self.assertEqual(self.urlopen.call_count, 2)
        self.assertEqual(len(self.records()), 2)
        self.assertEqual(self.records()[0]['prompt_tokens'], 100)
        self.assertEqual(self.records()[0]['completion_tokens'], 50)
        self.assertEqual(self.records()[0]['generation_id'], 'offline-generation')

    def test_budget_blocks_before_network(self):
        self.log.write_text(json.dumps({'cost_usd': 0.499}) + '\n')
        with self.assertRaisesRegex(RuntimeError, 'Local budget check'):
            call_llm(self.model, 'offline prompt')
        self.urlopen.assert_not_called()

    def test_missing_cost_blocks_future_requests(self):
        self.response(cost=None)
        with self.assertRaisesRegex(RuntimeError, 'omitted cost'):
            call_llm(self.model, 'offline prompt')
        self.assertIsNone(self.records()[0]['cost_usd'])
        with self.assertRaisesRegex(RuntimeError, 'Unresolved API cost'):
            call_llm(self.model, 'offline prompt')
        self.assertEqual(self.urlopen.call_count, 1)

    def test_truncated_response_still_logged(self):
        self.response(finish='length')
        with self.assertRaisesRegex(RuntimeError, 'Incomplete model response'):
            call_llm(self.model, 'offline prompt')
        self.assertEqual(self.records()[0]['cost_usd'], 0.001)
        self.assertEqual(self.records()[0]['finish_reason'], 'length')

    def test_empty_response_still_logged(self):
        self.response(content='  ')
        with self.assertRaisesRegex(RuntimeError, 'Empty model response'):
            call_llm(self.model, 'offline prompt')
        self.assertEqual(self.records()[0]['cost_usd'], 0.001)

    def test_unsupported_model_blocked(self):
        model = ModelConfig(name='other', model_id='unknown/unpriced-model')
        with self.assertRaisesRegex(RuntimeError, 'Budget estimate not configured'):
            call_llm(model, 'offline prompt')
        self.urlopen.assert_not_called()

    def test_finish_reason_error_retried_and_recovers(self):
        err_body = {
            'id': 'offline-err',
            'usage': {'prompt_tokens': 10, 'completion_tokens': 0, 'cost': 0.0},
            'choices': [{'finish_reason': 'error', 'message': {'content': ''}}],
        }
        ok_body = {
            'id': 'offline-ok',
            'usage': {'prompt_tokens': 100, 'completion_tokens': 50, 'cost': 0.001},
            'choices': [{'finish_reason': 'stop', 'message': {'content': 'module tb; endmodule'}}],
        }
        self.urlopen.return_value.__enter__.return_value.read.side_effect = [
            json.dumps(err_body).encode(),
            json.dumps(ok_body).encode(),
        ]
        result = call_llm(self.model, 'offline prompt', retry_delays=(0.0,))
        self.assertEqual(result.cost_usd, 0.001)
        self.assertEqual(self.urlopen.call_count, 2)


    def test_deepseek_success_and_reasoning(self):
        model = ModelConfig(
            name="deepseek_v4_flash",
            model_id="deepseek/deepseek-v4-flash-0731",
            max_tokens=16384,
        )

        self.response()
        result = call_llm(model, "offline prompt", seed=0)

        self.assertEqual(result.cost_usd, 0.001)

        request = self.urlopen.call_args.args[0]
        payload = json.loads(request.data)

        self.assertEqual(payload["model"], model.model_id)
        self.assertEqual(payload["reasoning"], {"enabled": False})
        self.assertEqual(payload["max_tokens"], 16384)
        self.assertEqual(payload["seed"], 0)

        record = self.records()[0]
        self.assertEqual(record["model"], model.model_id)
        self.assertEqual(
            record["requested_reasoning"], {"enabled": False}
        )

    def test_deepseek_pro_disables_reasoning(self):
        model = ModelConfig(
            name="deepseek_v4_pro",
            model_id="deepseek/deepseek-v4-pro",
            max_tokens=16384,
        )
        self.response()
        call_llm(model, "offline prompt", seed=0)
        payload = json.loads(self.urlopen.call_args.args[0].data)
        self.assertEqual(payload["reasoning"], {"enabled": False})
        self.assertEqual(self.records()[0]["requested_reasoning"], {"enabled": False})

    def test_claude_sonnet_5_5_caps_reasoning_low(self):
        model = ModelConfig(
            name="claude_sonnet_5_5",
            model_id="anthropic/claude-sonnet-5.5",
            max_tokens=16384,
        )
        self.response()
        call_llm(model, "offline prompt", seed=0)
        payload = json.loads(self.urlopen.call_args.args[0].data)
        self.assertEqual(payload["reasoning"], {"effort": "low"})
        self.assertEqual(self.records()[0]["requested_reasoning"], {"effort": "low"})

    def test_deepseek_pricing(self):
        model = ModelConfig(
            name="deepseek_v4_flash",
            model_id="deepseek/deepseek-v4-flash-0731",
            max_tokens=16384,
        )

        self.log.write_text(
            json.dumps({"cost_usd": 0.495}) + "\n"
        )

        self.response()
        call_llm(model, "offline prompt")
        self.urlopen.assert_called_once()

    def test_deepseek_budget_blocks_before_network(self):
        model = ModelConfig(
            name="deepseek_v4_flash",
            model_id="deepseek/deepseek-v4-flash-0731",
            max_tokens=16384,
        )

        self.log.write_text(
            json.dumps({"cost_usd": 0.499}) + "\n"
        )

        with self.assertRaisesRegex(
            RuntimeError, "Local budget check"
        ):
            call_llm(model, "offline prompt")

        self.urlopen.assert_not_called()


if __name__ == '__main__':
    unittest.main(verbosity=2)
