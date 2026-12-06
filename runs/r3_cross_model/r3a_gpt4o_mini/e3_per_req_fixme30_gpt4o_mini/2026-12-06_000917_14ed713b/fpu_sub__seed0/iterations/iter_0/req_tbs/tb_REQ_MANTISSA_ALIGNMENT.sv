module tb_REQ_MANTISSA_ALIGNMENT;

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

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD) rst = 0;

        // Test cases
        test_both_normalized();
        test_large_denormal();
        test_small_denormal();
        test_shift_makes_subtrahend_zero();
        test_shift_does_not_zero_subtrahend();

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

    // Task to test both normalized numbers
    task test_both_normalized();
        // Example normalized numbers
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 1.0
    endtask

    // Task to test large denormal number
    task test_large_denormal();
        opa = 64'h0000000000000001; // Small denormal number
        opb = 64'h4008000000000000; // 3.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 2.9999999999999998
    endtask

    // Task to test small denormal number
    task test_small_denormal();
        opa = 64'h0000000000000001; // Small denormal number
        opb = 64'h0000000000000002; // Another small denormal number
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b1, 56'h00000000000000, 11'b00000000000); // Expected: -1.0
    endtask

    // Task to test when shift makes subtrahend zero
    task test_shift_makes_subtrahend_zero();
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h0000000000000001; // Small denormal number
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 2.9999999999999998
    endtask

    // Task to test when shift does not zero subtrahend
    task test_shift_does_not_zero_subtrahend();
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction operation
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h00000000000000, 11'b00000000001); // Expected: 1.0
    endtask

    // Function to check results
    task check_results(input logic expected_sign, input logic [55:0] expected_diff, input logic [10:0] expected_exponent);
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Sign mismatch");
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Diff mismatch");
        end
        if (exponent_2 !== expected_exponent) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Exponent mismatch");
        end
    endtask

endmodule
