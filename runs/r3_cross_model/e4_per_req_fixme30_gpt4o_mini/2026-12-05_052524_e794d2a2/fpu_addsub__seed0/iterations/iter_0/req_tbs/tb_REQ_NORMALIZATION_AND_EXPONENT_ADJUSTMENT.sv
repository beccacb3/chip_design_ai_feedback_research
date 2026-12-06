module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

    // Parameters
    localparam ADD_OP = 1'b0;
    localparam SUB_OP = 1'b1;
    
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Reset and stimulus generation
    initial begin
        rst = 1;
        enable = 0;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h0;
        opb = 64'h0;

        #10 rst = 0; // Release reset
        #10 test_cases();
        #10 $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]"); 
        $finish;
    end

    // Test cases
    task test_cases();
        // Test case 1: Sum with rounding overflow
        test_sum_round_overflow();

        // Test case 2: Sum without rounding overflow
        test_no_sum_round_overflow();

        // Test case 3: Diff with rounding overflow
        test_diff_round_overflow();

        // Test case 4: Diff without rounding overflow
        test_no_diff_round_overflow();

        // Test case 5: Addition result
        test_addition_result();

        // Test case 6: Subtraction result
        test_subtraction_result();
    endtask

    // Test case 1: Sum with rounding overflow
    task test_sum_round_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FEFFFFFFFFFFFFF; // Max double
        opb = 64'h7FEFFFFFFFFFFFFF; // Max double
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for sum round overflow");
        
        if (out !== 64'h7FF0000000000000) // Expected result: Infinity
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for sum round overflow");

        enable = 0;
        #10;
    endtask

    // Test case 2: Sum without rounding overflow
    task test_no_sum_round_overflow();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for no sum round overflow");
        
        if (out !== 64'h4000000000000000) // Expected result: 4.0
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for no sum round overflow");

        enable = 0;
        #10;
    endtask

    // Test case 3: Diff with rounding overflow
    task test_diff_round_overflow();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FEFFFFFFFFFFFFF; // Max double
        opb = 64'h7FEFFFFFFFFFFFFF; // Max double
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for diff round overflow");
        
        if (out !== 64'h0000000000000000) // Expected result: 0.0
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for diff round overflow");

        enable = 0;
        #10;
    endtask

    // Test case 4: Diff without rounding overflow
    task test_no_diff_round_overflow();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for no diff round overflow");
        
        if (out !== 64'h4000000000000000) // Expected result: 1.0
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for no diff round overflow");

        enable = 0;
        #10;
    endtask

    // Test case 5: Addition result
    task test_addition_result();
        enable = 1;
        fpu_op = ADD_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for addition result");
        
        if (out !== 64'h4000000000000000) // Expected result: 4.0
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for addition result");

        enable = 0;
        #10;
    endtask

    // Test case 6: Subtraction result
    task test_subtraction_result();
        enable = 1;
        fpu_op = SUB_OP;
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #10;

        if (ready !== 1) 
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ready signal not asserted for subtraction result");
        
        if (out !== 64'h3FF0000000000000) // Expected result: 1.0
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Incorrect output for subtraction result");

        enable = 0;
        #10;
    endtask

endmodule
