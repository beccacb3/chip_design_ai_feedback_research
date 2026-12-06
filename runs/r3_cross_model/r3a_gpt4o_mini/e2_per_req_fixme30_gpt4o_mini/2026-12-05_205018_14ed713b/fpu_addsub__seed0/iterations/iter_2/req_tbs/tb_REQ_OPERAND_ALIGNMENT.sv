module tb_REQ_OPERAND_ALIGNMENT;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO = 2'b01;
    localparam ROUND_POS_INF = 2'b10;
    localparam ROUND_NEG_INF = 2'b11;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test cases
        test_operand_alignment(64'h4000000000000000, 64'h3FF0000000000000); // Normal case
        test_operand_alignment(64'h0000000000000000, 64'h3FF0000000000000); // Zero case
        test_operand_alignment(64'h4000000000000000, 64'h0000000000000000); // Zero operand case
        test_operand_alignment(64'h3FF0000000000000, 64'h3FF0000000000000); // Same value case
        test_operand_alignment(64'h4000000000000000, 64'h4000000000000000); // Same normalized case
        test_operand_alignment(64'h0000000000000000, 64'h0000000000000000); // Both zero case
        test_operand_alignment(64'h4008000000000000, 64'h3FF0000000000000); // Edge case with shifted bits

        // End simulation
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end

    // Task to test operand alignment
    task test_operand_alignment(input [63:0] a, input [63:0] b);
        reg [63:0] expected_out;
        reg [11:0] exp_a, exp_b;
        reg [51:0] mant_a, mant_b;
        reg [10:0] exp_diff;
        reg [51:0] shifted_mant;
        reg bits_shifted_out;

        // Prepare inputs
        opa = a;
        opb = b;
        fpu_op = ADD_OP; // Test addition
        rmode = ROUND_NEAREST;
        enable = 1;

        // Wait for ready signal
        @(posedge clk);
        while (!ready) begin
            @(posedge clk);
        end

        // Calculate expected output based on IEEE 754 rules
        expected_out = calculate_expected_output(a, b);

        // Check output
        if (out !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Output mismatch for inputs %h and %h. Expected: %h, Got: %h", a, b, expected_out, out);
        end

        // Extract exponent and mantissa
        exp_a = a[62:52]; // Extract exponent
        exp_b = b[62:52]; // Extract exponent
        mant_a = {1'b1, a[51:0]}; // Include hidden bit
        mant_b = {1'b1, b[51:0]}; // Include hidden bit

        // Determine alignment
        if (exp_a > exp_b) begin
            exp_diff = exp_a - exp_b;
            shifted_mant = mant_b >> exp_diff;
            bits_shifted_out = (shifted_mant[51:0] != mant_b[51:0]); // Check if bits were shifted out
        end else if (exp_b > exp_a) begin
            exp_diff = exp_b - exp_a;
            shifted_mant = mant_a >> exp_diff;
            bits_shifted_out = (shifted_mant[51:0] != mant_a[51:0]); // Check if bits were shifted out
        end else begin
            bits_shifted_out = 0; // No shift needed
        end

        // Check if bits shifted out is as expected
        if (bits_shifted_out !== (expected_out[51:0] != out[51:0])) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Bits shifted out mismatch for inputs %h and %h", a, b);
        end

        // Reset enable for next test
        enable = 0;
        @(posedge clk);
    endtask

    // Function to calculate expected output
    function [63:0] calculate_expected_output(input [63:0] a, input [63:0] b);
        // Simplified expected output calculation for testing purposes
        // This should be replaced with actual floating-point addition logic
        calculate_expected_output = a + b; // Placeholder for actual expected output
    endfunction

endmodule
