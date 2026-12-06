module tb_REQ_FINAL_RESULT_COMPOSITION;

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
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        rst = 0;

        // Test cases
        normal_output();
        normalized_input_denormal_output();
        shift_equals_55_output();
        shift_not_55_output();

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

    // Task for normal output
    task normal_output();
        // Test case: Normal output
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b10000000000) // Expected exponent for 1.0
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Normal output exponent mismatch");
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for 1.0
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Normal output mantissa mismatch");
    endtask

    // Task for normalized input leading to denormal output
    task normalized_input_denormal_output();
        // Test case: Normalized input leading to denormal output
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b00000000000) // Expected exponent for denormalized output
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Denormal output exponent mismatch");
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for denormalized output
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Denormal output mantissa mismatch");
    endtask

    // Task for shift equals 55 output
    task shift_equals_55_output();
        // Test case: Shift equals 55
        opa = 64'h0000000000000001; // Denormalized number
        opb = 64'h0000000000000001; // Denormalized number
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b00000000000) // Expected exponent for denormalized output
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift equals 55 output exponent mismatch");
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for denormalized output
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift equals 55 output mantissa mismatch");
    endtask

    // Task for shift not equals 55 output
    task shift_not_55_output();
        // Test case: Shift not equals 55
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (exponent_2 !== 11'b10000000000) // Expected exponent for 1.0
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift not equals 55 output exponent mismatch");
        if (diff_2 !== 56'h00000000000000) // Expected mantissa for 1.0
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Shift not equals 55 output mantissa mismatch");
    endtask

endmodule
