`timescale 1ns/1ps
module fpu_sub_tb;

    reg clk = 0;
    reg rst = 1;
    reg enable = 0;
    reg [63:0] opa = 0, opb = 0;
    reg [2:0] fpu_op = 3'b001;

    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    integer checks = 0;
    integer i;

    reg saved_sign;
    reg [55:0] saved_diff;
    reg [10:0] saved_exp;

    fpu_sub dut (.*);

    always #5 clk = ~clk;

    task check_result(
        input [63:0] a,
        input [63:0] b,
        input [63:0] expected
    );
        reg [55:0] expected_diff;
        reg [10:0] expected_exp;

        begin
            @(negedge clk);
            rst = 0;
            enable = 1;
            opa = a;
            opb = b;

            // Hold operands stable through the complete pipeline.
            repeat (32) @(posedge clk);
            #2;

            expected_exp = expected[62:52];

            expected_diff = {
                1'b0,
                (expected_exp != 0),
                expected[51:0],
                2'b00
            };

            if (diff_2 !== expected_diff)
                $fatal(1,
                    "FAIL: mantissa a=%h b=%h expected=%h actual=%h",
                    a,b,expected_diff,diff_2);

            if (exponent_2 !== expected_exp)
                $fatal(1,
                    "FAIL: exponent a=%h b=%h expected=%h actual=%h",
                    a,b,expected_exp,exponent_2);

            // Zero-result sign is not constrained here.
            if (expected[62:0] != 0 &&
                sign !== expected[63])
                $fatal(1,
                    "FAIL: sign a=%h b=%h expected=%b actual=%b",
                    a,b,expected[63],sign);

            checks = checks + 1;
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        #2;

        if ({sign,diff_2,exponent_2} !== 68'b0)
            $fatal(1, "FAIL: reset");

        // Exactly representable normal subtraction results.

        // 3 - 1 = 2
        check_result(
            64'h4008000000000000,
            64'h3ff0000000000000,
            64'h4000000000000000
        );

        // 1 - 3 = -2
        check_result(
            64'h3ff0000000000000,
            64'h4008000000000000,
            64'hc000000000000000
        );

        // 1.5 - 1 = 0.5
        check_result(
            64'h3ff8000000000000,
            64'h3ff0000000000000,
            64'h3fe0000000000000
        );

        // 8 - 2 = 6
        check_result(
            64'h4020000000000000,
            64'h4000000000000000,
            64'h4018000000000000
        );

        // 1 - 0 = 1
        check_result(
            64'h3ff0000000000000,
            64'h0000000000000000,
            64'h3ff0000000000000
        );

        // 2 - 2 = 0
        check_result(
            64'h4000000000000000,
            64'h4000000000000000,
            64'h0000000000000000
        );

        // Smallest positive normal minus zero.
        check_result(
            64'h0010000000000000,
            64'h0000000000000000,
            64'h0010000000000000
        );

        // Exact subnormal subtraction.
        check_result(
            64'h0000000000000002,
            64'h0000000000000001,
            64'h0000000000000001
        );

        // Adjacent normal numbers: difference is 2^-52.
        check_result(
            64'h3ff0000000000001,
            64'h3ff0000000000000,
            64'h3cb0000000000000
        );

        // Pipeline output must hold when disabled.
        @(negedge clk);
        enable = 0;

        saved_sign = sign;
        saved_diff = diff_2;
        saved_exp = exponent_2;

        for (i = 0; i < 16; i = i + 1) begin
            opa = 64'h4000000000000000 + i;
            opb = 64'h3ff0000000000000 + i;

            @(posedge clk);
            #2;

            if ({sign,diff_2,exponent_2} !==
                {saved_sign,saved_diff,saved_exp})
                $fatal(1, "FAIL: disabled pipeline changed");

            @(negedge clk);
        end

        // Resume operation.
        check_result(
            64'h4010000000000000,
            64'h3ff0000000000000,
            64'h4008000000000000
        );

        @(negedge clk);
        rst = 1;

        @(posedge clk);
        #2;

        if ({sign,diff_2,exponent_2} !== 68'b0)
            $fatal(1, "FAIL: reset after activity");

        $display(
            "PASS: fpu_sub reference testbench (%0d vectors)",
            checks
        );

        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: fpu_sub");
    end

endmodule
