import shutil
import tempfile
import unittest
from pathlib import Path

from evaluation.simulation import (
    compile_verilog,
    run_simulation,
)


@unittest.skipUnless(
    shutil.which("iverilog") and shutil.which("vvp"),
    "Icarus Verilog required",
)
class TestSimulationTimescale(unittest.TestCase):

    def run_case(self, explicit=False, reverse=False):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            rtl = root / "dut.v"
            tb = root / "tb.sv"
            binary = root / "sim.out"

            prefix = (
                "`timescale 1ps/1ps\n"
                if explicit else ""
            )

            rtl.write_text(prefix + """
module dut(output reg q);
    initial begin
        q = 0;
        #1 q = 1;
    end
endmodule
""")

            early_expected = 1 if explicit else 0

            tb.write_text(f"""
`timescale 1ns/1ps
module tb;
    wire q;
    dut instance_dut(q);

    initial begin
        #0.5;
        if (q !== 1'b{early_expected})
            $fatal(1, "FAIL: early timing");

        #1;
        if (q !== 1'b1)
            $fatal(1, "FAIL: delayed assignment");

        $display("PASS: timing");
        $finish;
    end
endmodule
""")

            sources = [tb, rtl] if reverse else [rtl, tb]

            ok, diagnostics = compile_verilog(
                sources,
                binary,
                args=["-s", "tb"],
            )

            self.assertTrue(ok, diagnostics)

            ok, stdout, stderr = run_simulation(binary)

            self.assertTrue(ok, stdout + stderr)
            self.assertIn("PASS: timing", stdout)

    def test_default_rtl_first(self):
        self.run_case()

    def test_default_tb_first(self):
        self.run_case(reverse=True)

    def test_explicit_rtl_timescale(self):
        self.run_case(explicit=True)


if __name__ == "__main__":
    unittest.main()
