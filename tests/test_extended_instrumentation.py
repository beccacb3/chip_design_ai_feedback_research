"""Offline regression tests for extended RTL instrumentation."""

from pathlib import Path
from tempfile import TemporaryDirectory
from dataclasses import replace

from designs.standardize import load_design
from evaluation.testbench import _prepare_probes
from evaluation.simulation import compile_verilog, run_simulation
from framework.config import load_experiment

sim = load_experiment(
    "configs/experiments/r1_single_file/e1_monolithic.yaml"
).simulation

rtl = """
module probe_test(
    input clk,
    input sel,
    input [1:0] idx,
    input [7:0] data,
    output [7:0] out
);
    reg [7:0] mem [0:3];
    reg [3:0] ptr;
    reg [7:0] q;

    wire [7:0] initialized_wire = data;

    assign out =
        q ^ initialized_wire;

    function [7:0] convert;
        input [7:0] x;
        begin
            convert = x + 1;
        end
    endfunction

    always @(posedge clk) begin
        ptr = {2'b00, idx};
        mem[ptr[1:0]] <= data;
        case (sel)
            1'b0: q <= data;
            1'b1: q <= convert(data);
        endcase
    end
endmodule
"""

tb = """
module tb;
    reg clk = 0;
    reg sel = 0;
    reg [1:0] idx = 0;
    reg [7:0] data = 0;
    wire [7:0] out;

    probe_test dut(clk, sel, idx, data, out);

    always #5 clk = ~clk;

    initial begin
        #2 data = 8'h12;
        #10 sel = 1;
        idx = 2;
        data = 8'h34;
        #10 sel = 0;
        data = 8'h56;
        #10 $finish;
    end
endmodule
"""

with TemporaryDirectory(dir=Path.cwd()) as tmp:
    work = Path(tmp)
    rtl_path = work / "probe_test.v"
    tb_path = work / "tb.sv"

    rtl_path.write_text(rtl)
    tb_path.write_text(tb)

    base = load_design(
        Path("designs/fixme/raminfr")
    )

    design = replace(
        base,
        name="probe_test",
        top_module="probe_test",
        golden_rtl=[
            str(rtl_path.relative_to(Path.cwd()))
        ],
        requirements=[],
    )

    probe_dir = work / "instrumented"
    probe_dir.mkdir()

    sources, probes = _prepare_probes(
        design, probe_dir
    )

    binary = work / "sim.out"

    ok, diag = compile_verilog(
        [*sources, tb_path],
        binary,
        args=[*sim.args, "-s", "tb"],
    )

    assert ok, diag

    ok, stdout, stderr = run_simulation(binary)
    assert ok, stdout + stderr

    expected = {
        "initialized wire": "wire [7:0] initialized_wire",
        "multiline assign": "assign out =",
        "blocking assignment": "ptr =",
        "nested indexing": "mem[ptr[1:0]]",
        "case branch zero": "1'b0: q <=",
        "case branch one": "1'b1: q <=",
        "function return": "convert =",
    }

    for label, fragment in expected.items():
        matches = [
            tag for tag, desc in probes.items()
            if fragment in desc
        ]

        assert matches, (
            f"Missing probe: {label}"
        )

        assert any(
            f"__COV__:{tag}" in stdout + stderr
            for tag in matches
        ), f"Probe never hit: {label}"

        print(f"[PASS] {label}")

print("ALL EXTENDED INSTRUMENTATION TESTS PASSED")
