import unittest

from framework.llm import extract_code_block


class TestCodeExtraction(unittest.TestCase):

    def setUp(self):
        self.code = (
            "`timescale 1ns/1ps\n"
            "module tb;\n"
            "endmodule\n"
        )

    def test_standard_fence(self):
        response = "```systemverilog\n" + self.code + "```"
        self.assertEqual(extract_code_block(response), self.code)

    def test_fence_with_code_suffix(self):
        response = "```systemverilog code\n" + self.code + "```"
        self.assertEqual(extract_code_block(response), self.code)

    def test_verilog_fence(self):
        response = "```verilog\n" + self.code + "```"
        self.assertEqual(extract_code_block(response), self.code)

    def test_sv_fence(self):
        response = "```sv\n" + self.code + "```"
        self.assertEqual(extract_code_block(response), self.code)

    def test_unlabelled_fence(self):
        response = "```\n" + self.code + "```"
        self.assertEqual(extract_code_block(response), self.code)

    def test_raw_code(self):
        self.assertEqual(extract_code_block(self.code), self.code)

    def test_surrounding_prose(self):
        response = (
            "Here is the corrected testbench:\n"
            "```systemverilog code\n"
            + self.code +
            "```\nExplanation follows."
        )
        self.assertEqual(extract_code_block(response), self.code)


if __name__ == "__main__":
    unittest.main()
