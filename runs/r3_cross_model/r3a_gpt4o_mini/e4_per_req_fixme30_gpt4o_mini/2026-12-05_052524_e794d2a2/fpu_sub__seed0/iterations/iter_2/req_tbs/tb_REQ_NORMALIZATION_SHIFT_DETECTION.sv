module tb_REQ_NORMALIZATION_SHIFT_DETECTION;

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
        #(CLK_PERIOD);

        // Test cases
        test_diff_msb_set();
        test_diff_second_bit_set();
        test_diff_zero();
        test_diff_shift_2();
        test_large_normalization_shift();

        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

    // Test case for diff_msb_set
    task test_diff_msb_set();
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        #(CLK_PERIOD); // Allow time for the DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle
        if (diff_2[55] !== 1'b1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_msb_set failed");
    endtask

    // Test case for diff_second_bit_set
    task test_diff_second_bit_set();
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 1.5
        enable = 1;
        #(CLK_PERIOD); // Allow time for the DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle
        if (diff_2[54] !== 1'b1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_second_bit_set failed");
    endtask

    // Test case for diff_zero
    task test_diff_zero();
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        #(CLK_PERIOD); // Allow time for the DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle
        if (diff_2 !== 56'h0) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero failed");
    endtask

    // Test case for diff_shift_2
    task test_diff_shift_2();
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        enable = 1;
        #(CLK_PERIOD); // Allow time for the DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle
        if (diff_2[53:0] !== 54'h0) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_shift_2 failed");
    endtask

    // Test case for large_normalization_shift
    task test_large_normalization_shift();
        opa = 64'h0000000000000001; // Denormalized number
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        #(CLK_PERIOD); // Allow time for the DUT to process
        enable = 0;
        #(CLK_PERIOD); // Wait for output to settle
        if (diff_2 !== 56'h0) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift failed");
    endtask

endmodule
