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

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD) rst = 0;

        // Test cases
        test_sign_determination();
        
        // End simulation
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end

    // Task to run all sign determination tests
    task test_sign_determination();
        // Test case: a_greater_than_b
        perform_test(64'h4120000000000000, 64'h40e0000000000000, 3'b000, 1'b0); // 10.0 - 7.0 = 3.0
        // Test case: a_less_than_b_subtraction
        perform_test(64'h40e0000000000000, 64'h4120000000000000, 3'b000, 1'b1); // 7.0 - 10.0 = -3.0
        // Test case: a_less_than_b_other_op
        perform_test(64'h40e0000000000000, 64'h4120000000000000, 3'b001, 1'b0); // 7.0 op 10.0 (not subtraction)
        // Test case: a_greater_than_b_positive_opa
        perform_test(64'h4120000000000000, 64'h40e0000000000000, 3'b000, 1'b0); // 10.0 - 7.0 = 3.0
        // Test case: a_greater_than_b_negative_opa
        perform_test(64'hC120000000000000, 64'h40e0000000000000, 3'b000, 1'b1); // -10.0 - 7.0 = -17.0
        // Test case: b_selected_positive_sign_bit
        perform_test(64'h4120000000000000, 64'h40e0000000000000, 3'b000, 1'b0); // 10.0 - 7.0 = 3.0
        // Test case: b_selected_negative_sign_bit
        perform_test(64'h40e0000000000000, 64'hC120000000000000, 3'b000, 1'b1); // 7.0 - (-10.0) = 17.0
    endtask

    // Task to perform a single test case
    task perform_test(input [63:0] a, input [63:0] b, input [2:0] op, input expected_sign);
        begin
            // Initialize inputs
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check the sign output
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Expected sign: %b, got: %b for opa: %h, opb: %h, fpu_op: %b", expected_sign, sign, opa, opb, fpu_op);
            end

            // Disable for next test
            enable = 0;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

endmodule
