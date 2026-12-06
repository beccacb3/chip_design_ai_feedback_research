module tb_REQ_SUBTRACTION;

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
        test_subtraction_performed();
        test_subtraction_with_equal_operands();
        test_subtraction_with_positive_result();

        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end

    // Task for subtraction performed
    task test_subtraction_performed();
        // Test case: Subtracting two different numbers
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Operation code for subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (sign !== 0) 
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected sign 0 for positive result");
        if (diff_2 !== 56'h00000000000000) 
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected diff_2 0x00000000000000");
        if (exponent_2 !== 11'b10000000000) // Expected exponent for 1.0
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected exponent_2 0x400");
    endtask

    // Task for subtraction with equal operands
    task test_subtraction_with_equal_operands();
        // Test case: Subtracting two equal numbers
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Operation code for subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (sign !== 0) 
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected sign 0 for zero result");
        if (diff_2 !== 56'h00000000000000) 
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected diff_2 0x00000000000000");
        if (exponent_2 !== 11'b00000000000) // Expected exponent for 0.0
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected exponent_2 0x000");
    endtask

    // Task for subtraction with positive result
    task test_subtraction_with_positive_result();
        // Test case: Subtracting a smaller number from a larger number
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 1.5
        fpu_op = 3'b000; // Operation code for subtraction
        enable = 1;
        #(CLK_PERIOD);
        enable = 0;
        #(CLK_PERIOD);

        // Check results
        if (sign !== 0) 
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected sign 0 for positive result");
        if (diff_2 !== 56'h00000000000000) // Expected diff_2 for 0.5
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected diff_2 0x00000000000000");
        if (exponent_2 !== 11'b01111111111) // Expected exponent for 0.5
            $fatal(1, "FAIL: [REQ_SUBTRACTION] Expected exponent_2 0x3FF");
    endtask

endmodule
