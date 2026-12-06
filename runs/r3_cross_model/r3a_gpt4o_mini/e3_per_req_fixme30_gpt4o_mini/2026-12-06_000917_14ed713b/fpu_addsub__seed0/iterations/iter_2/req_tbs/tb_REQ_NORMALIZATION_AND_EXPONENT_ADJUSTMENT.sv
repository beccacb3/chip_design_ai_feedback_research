module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op; // 0 for addition, 1 for subtraction
    reg [1:0] rmode; // Rounding mode
    reg [63:0] opa, opb;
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #(CLK_PERIOD) rst = 0;

        // Test cases
        test_sum_round_overflow();
        test_no_sum_round_overflow();
        test_diff_round_overflow();
        test_no_diff_round_overflow();
        test_addition_result();
        test_subtraction_result();

        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

    // Task to test sum round overflow
    task test_sum_round_overflow();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FEFFFFFFFFFFFFF; // Max double
        opb = 64'h7FEFFFFFFFFFFFFF; // Max double
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: ready not asserted");
        if (out !== 64'h7FF0000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: incorrect output");
        enable = 0;
    endtask

    // Task to test no sum round overflow
    task test_no_sum_round_overflow();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: ready not asserted");
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: incorrect output");
        enable = 0;
    endtask

    // Task to test diff round overflow
    task test_diff_round_overflow();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FEFFFFFFFFFFFFF; // Max double
        opb = 64'h7FF0000000000000; // Infinity
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow: ready not asserted");
        if (out !== 64'h7FF0000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow: incorrect output");
        enable = 0;
    endtask

    // Task to test no diff round overflow
    task test_no_diff_round_overflow();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow: ready not asserted");
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow: incorrect output");
        enable = 0;
    endtask

    // Task to test addition result
    task test_addition_result();
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: ready not asserted");
        if (out !== 64'h4020000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: incorrect output");
        enable = 0;
    endtask

    // Task to test subtraction result
    task test_subtraction_result();
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for one clock cycle
        #(CLK_PERIOD * 2); // Additional wait for processing
        if (ready !== 1) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result: ready not asserted");
        if (out !== 64'h3F80000000000000) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result: incorrect output");
        enable = 0;
    endtask

endmodule
