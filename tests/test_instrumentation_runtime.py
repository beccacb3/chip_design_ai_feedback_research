import subprocess
import tempfile
import unittest
from pathlib import Path

from evaluation.testbench import _STMT_RE


class TestInstrumentationRuntime(unittest.TestCase):

    def test_procedural_statements(self):
        statements = [
            "rC <= 1'h0;",
            "{a,b} <= #1 {x,y};",
            "MODE: {a,b} <= {x,y};",
            "ADDR[5:0]: result <= data;",
            "ADDR[5:0],OTHER[5:0]: result <= data;",
            "default: result <= 0;",
            "if (enable) result <= data;",
            "else result <= 0;",
        ]

        for statement in statements:
            with self.subTest(statement=statement):
                match = _STMT_RE.match(statement)
                self.assertIsNotNone(match)
                self.assertEqual(len(match.groups()), 4)

    def test_runtime_branch_instrumentation(self):
        source = """module testbench;
localparam [7:0] ADDR = 8'h01;
localparam [7:0] OTHER = 8'h02;
reg clk = 0;
reg [5:0] sel = 0;
reg a = 0;
reg b = 0;

always @(posedge clk) begin
    case (sel)
        ADDR[5:0]: {a,b} <= 2'b10;
        OTHER[5:0],6'd3: {a,b} <= 2'b01;
        default: {a,b} <= 2'b00;
    endcase
end

initial begin
    #5 sel = 1;
    #5 clk = 1;
    #5;
    if ({a,b} !== 2'b10)
        $fatal(1, "FAIL: first branch");

    clk = 0;
    sel = 3;
    #5 clk = 1;
    #5;
    if ({a,b} !== 2'b01)
        $fatal(1, "FAIL: second branch");

    $display("FUNCTIONAL_PASS");
    $finish;
end
endmodule
"""

        instrumented = []
        tags = []

        for line in source.splitlines():
            match = _STMT_RE.match(line)

            if match and match.group(3).startswith("{a,b}"):
                indent, prefix, statement, comment = match.groups()
                tag = f"RUNTIME_COV_{len(tags)}"
                tags.append(tag)

                instrumented.append(
                    f'{indent}{prefix or ""} begin '
                    f'$display("{tag}"); '
                    f'{statement} end'
                )
            else:
                instrumented.append(line)

        self.assertEqual(len(tags), 3)

        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)

            for name, code in [
                ("original", source),
                ("instrumented", "\n".join(instrumented)),
            ]:
                rtl = tmp / f"{name}.v"
                binary = tmp / f"{name}.out"
                rtl.write_text(code)

                compiled = subprocess.run(
                    ["iverilog", "-g2012", "-o",
                     str(binary), str(rtl)],
                    capture_output=True,
                    text=True,
                    timeout=30,
                )

                self.assertEqual(
                    compiled.returncode, 0, compiled.stderr
                )

                result = subprocess.run(
                    ["vvp", "-N", str(binary)],
                    capture_output=True,
                    text=True,
                    timeout=10,
                )

                self.assertEqual(
                    result.returncode, 0, result.stderr
                )

                self.assertIn("FUNCTIONAL_PASS", result.stdout)

                if name == "instrumented":
                    self.assertIn(tags[0], result.stdout)
                    self.assertIn(tags[1], result.stdout)
                    self.assertNotIn(tags[2], result.stdout)


if __name__ == "__main__":
    unittest.main()
