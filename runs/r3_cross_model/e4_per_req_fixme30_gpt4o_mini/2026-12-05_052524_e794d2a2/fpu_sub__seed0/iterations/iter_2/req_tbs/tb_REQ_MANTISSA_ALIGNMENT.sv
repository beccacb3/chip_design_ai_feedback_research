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
        enable = 0;
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_both_normalized();
        test_large_denormal();
        test_small_denormal();
        test_shift_makes_subtrahend_zero();
        test_shift_does_not_zero_subtrahend();

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

    // Test case for both normalized numbers
    task test_both_normalized();
        // 1.0 - 0.5
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FE0000000000000; // 0.5
        fpu_op = 3'b000;
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h0000000000000, 11'b01111111100); // Expected: 0.5
    endtask

    // Test case for large denormal number
    task test_large_denormal();
        // 1.0 - 0.0000000000000001
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // Denormalized small number
        fpu_op = 3'b000;
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h0000000000000, 11'b01111111100); // Expected: 0.9999999999999999
    endtask

    // Test case for small denormal number
    task test_small_denormal();
        // 0.0000000000000001 - 0.0000000000000001
        opa = 64'h0000000000000001; // Denormalized small number
        opb = 64'h0000000000000001; // Denormalized small number
        fpu_op = 3'b000;
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h0000000000000, 11'b00000000000); // Expected: 0.0
    endtask

    // Test case for shift makes subtrahend zero
    task test_shift_makes_subtrahend_zero();
        // 1.0 - 1.0
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000;
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h0000000000000, 11'b00000000000); // Expected: 0.0
    endtask

    // Test case for shift does not zero subtrahend
    task test_shift_does_not_zero_subtrahend();
        // 1.0 - 0.25
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3F80000000000000; // 0.25
        fpu_op = 3'b000;
        enable = 1;
        #(CLK_PERIOD);
        check_results(1'b0, 56'h0000000000000, 11'b01111111101); // Expected: 0.75
    endtask

    // Check results against expected values
    task check_results(input logic expected_sign, input logic [55:0] expected_diff, input logic [10:0] expected_exponent);
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Unexpected sign");
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Unexpected diff_2");
        end
        if (exponent_2 !== expected_exponent) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Unexpected exponent_2");
        end
    endtask

endmodule
