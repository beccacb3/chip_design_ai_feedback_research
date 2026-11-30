`timescale 1ns/1ps

module fpu_addsub_tb;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst = 1;
    reg enable = 0;
    reg fpu_op = 0;
    reg [1:0] rmode = 0;
    reg [63:0] opa = 0;
    reg [63:0] opb = 0;

    wire [63:0] out;
    wire ready;

    integer checks = 0;
    integer i;
    reg [63:0] held_result;

    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task check_result(
        input [63:0] a,
        input [63:0] b,
        input bit operation,
        input [1:0] rounding,
        input [63:0] expected
    );
        begin
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = operation;
            rmode = rounding;

            repeat (40) tick();

            checks = checks + 1;

            if (out !== expected)
                $fatal(1,
                    "FAIL: a=%h b=%h op=%b mode=%b expected=%h actual=%h",
                    a, b, operation, rounding, expected, out);

            if (ready !== 1'b1)
                $fatal(1, "FAIL: result not ready");
        end
    endtask

    initial begin
        repeat (4) tick();

        if (out !== 64'b0)
            $fatal(1, "FAIL: reset output");

        @(negedge clk);
        rst = 0;

        // 1 + 2 = 3
        check_result(
            64'h3ff0000000000000,
            64'h4000000000000000,
            0, 0, 64'h4008000000000000
        );

        // 3 - 1 = 2
        check_result(
            64'h4008000000000000,
            64'h3ff0000000000000,
            1, 0, 64'h4000000000000000
        );

        // 1 - 3 = -2
        check_result(
            64'h3ff0000000000000,
            64'h4008000000000000,
            1, 0, 64'hc000000000000000
        );

        // -2 + -3 = -5
        check_result(
            64'hc000000000000000,
            64'hc008000000000000,
            0, 0, 64'hc014000000000000
        );

        // -2 + 3 = 1
        check_result(
            64'hc000000000000000,
            64'h4008000000000000,
            0, 0, 64'h3ff0000000000000
        );

        // 1.5 + 1.5 = 3
        check_result(
            64'h3ff8000000000000,
            64'h3ff8000000000000,
            0, 0, 64'h4008000000000000
        );

        // 1.5 - 1 = 0.5
        check_result(
            64'h3ff8000000000000,
            64'h3ff0000000000000,
            1, 0, 64'h3fe0000000000000
        );

        // Addition with zero.
        check_result(
            64'h3ff0000000000000,
            64'h0000000000000000,
            0, 0, 64'h3ff0000000000000
        );

        // Cancellation.
        check_result(
            64'h4000000000000000,
            64'h4000000000000000,
            1, 0, 64'h0000000000000000
        );

        // Exact results across all rounding modes.
        for (i = 0; i < 4; i = i + 1) begin
            check_result(
                64'h4000000000000000,
                64'h4000000000000000,
                0, i[1:0], 64'h4010000000000000
            );
        end

        // Disabled pipeline holds its output.
        @(negedge clk);
        held_result = out;
        enable = 0;
        opa = 64'h4020000000000000;
        opb = 64'h4020000000000000;

        repeat (40) begin
            tick();
            checks = checks + 1;
            if (out !== held_result)
                $fatal(1, "FAIL: disabled output changed");
        end

        // Resume with 8 + 8 = 16.
        check_result(
            64'h4020000000000000,
            64'h4020000000000000,
            0, 0, 64'h4030000000000000
        );

        // Reset after arithmetic operations.
        @(negedge clk);
        rst = 1;
        repeat (4) tick();

        checks = checks + 1;

        if (out !== 64'b0)
            $fatal(1, "FAIL: final reset");

        $display(
            "PASS: fpu_addsub reference testbench (%0d checks)",
            checks
        );

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: fpu_addsub");
    end

endmodule
