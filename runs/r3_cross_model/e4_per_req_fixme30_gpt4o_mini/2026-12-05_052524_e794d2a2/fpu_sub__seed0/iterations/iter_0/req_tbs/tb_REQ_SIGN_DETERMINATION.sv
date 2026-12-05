module tb_REQ_SIGN_DETERMINATION;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // Instantiate the DUT
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            rst = 1;
            #(CLK_PERIOD) rst = 0;
            #(CLK_PERIOD); // Wait for a clock cycle after reset
        end
    endtask

    // Task to perform the subtraction test
    task test_subtraction(input [63:0] a, input [63:0] b, input [2:0] op, input expected_sign);
        begin
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check the sign output
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Expected sign: %b, Got: %b", expected_sign, sign);
            end

            enable = 0; // Disable after the operation
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

    // Test scenarios
    initial begin
        reset_dut;

        // Test case: a >= b
        test_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1'b0); // 2.0 - 1.0 = 1.0 (sign = 0)
        test_subtraction(64'h4000000000000000, 64'h4000000000000000, 3'b000, 1'b0); // 2.0 - 2.0 = 0.0 (sign = 0)
        test_subtraction(64'h4000000000000000, 64'h3FE0000000000000, 3'b000, 1'b0); // 2.0 - 0.5 = 1.5 (sign = 0)
        test_subtraction(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1'b1); // -2.0 - 1.0 = -3.0 (sign = 1)

        // Test case: a < b
        test_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1); // 1.0 - 2.0 = -1.0 (sign = 1)
        test_subtraction(64'h3FE0000000000000, 64'h4000000000000000, 3'b000, 1'b1); // 0.5 - 2.0 = -1.5 (sign = 1)

        // Test case: other operations (not subtraction)
        test_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1'b0); // 1.0 + 2.0 (sign = 0)
        test_subtraction(64'h3FE0000000000000, 64'h4000000000000000, 3'b010, 1'b0); // 0.5 * 2.0 (sign = 0)

        // Final check
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end

endmodule
