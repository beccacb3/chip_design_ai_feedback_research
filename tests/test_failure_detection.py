import unittest

from evaluation.failure_detection import is_functional_failure


class TestFailureDetection(unittest.TestCase):

    def test_inline_failure(self):
        self.assertTrue(is_functional_failure(
            "FATAL: testbench.sv:20: FAIL: mismatch"
        ))

    def test_separate_failure_and_fatal(self):
        self.assertTrue(is_functional_failure(
            "FAIL: expected=0 q=1 so=1\n"
            "FATAL: testbench.sv:31: Output mismatch"
        ))

    def test_second_reference_mutant(self):
        self.assertTrue(is_functional_failure(
            "FAIL: expected=1 q=0 so=0\n"
            "FATAL: testbench.sv:31: Output mismatch"
        ))

    def test_timeout(self):
        self.assertFalse(is_functional_failure(
            "Simulation timed out"
        ))

    def test_timeout_after_failure_message(self):
        self.assertFalse(is_functional_failure(
            "FAIL: mismatch\nSimulation timed out"
        ))

    def test_unrelated_fatal(self):
        self.assertFalse(is_functional_failure(
            "FATAL: runtime initialization error"
        ))

    def test_failure_without_fatal(self):
        self.assertFalse(is_functional_failure(
            "FAIL: mismatch"
        ))

    def test_success(self):
        self.assertFalse(is_functional_failure(
            "ALL TESTS PASSED"
        ))


if __name__ == "__main__":
    unittest.main()
