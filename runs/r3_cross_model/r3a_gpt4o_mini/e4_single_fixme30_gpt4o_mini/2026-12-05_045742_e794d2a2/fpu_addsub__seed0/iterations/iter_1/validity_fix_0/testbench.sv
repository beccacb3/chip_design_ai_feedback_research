module tb_fpu_addsub;

    // Parameters
    localparam CLK_PERIOD = 10;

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

    // Clock Generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test Procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        #(CLK_PERIOD);
        rst = 0;
        #(CLK_PERIOD);

        // Test Cases
        test_reset();
        test_operand_decomposition();
        test_special_case_infinity();
        test_operand_alignment();
        test_addition_subtraction();
        test_rounding_modes();
        test_normalization_and_exponent_adjustment();
        test_output_generation();
        test_pipeline_control();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_reset();
        // [REQ_RESET] Test reset functionality
        rst = 1; #(CLK_PERIOD);
        rst = 0; #(CLK_PERIOD);
        enable = 1; #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) 
            $fatal(1, "FAIL: Reset did not initialize outputs correctly");
    endtask

    task test_operand_decomposition();
        // [REQ_OPERAND_DECOMPOSITION] Test operand decomposition
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (ready !== 1'b1) 
            $fatal(1, "FAIL: Ready signal not asserted after addition");
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for addition");
    endtask

    task test_special_case_infinity();
        // [REQ_SPECIAL_CASE_INFINITY] Test infinity handling
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h7FF0000000000000) // Expected result: Infinity
            $fatal(1, "FAIL: Incorrect output for infinity addition");
    endtask

    task test_operand_alignment();
        // [REQ_OPERAND_ALIGNMENT] Test operand alignment
        enable = 1;
        fpu_op = 1; // Subtraction
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h3FF0000000000000) // Expected result: 1.0
            $fatal(1, "FAIL: Incorrect output for operand alignment");
    endtask

    task test_addition_subtraction();
        // [REQ_ADDITION_SUBTRACTION] Test addition and subtraction
        enable = 1;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for addition");
        
        fpu_op = 1; // Subtraction
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h3FF0000000000000) // Expected result: 1.0
            $fatal(1, "FAIL: Incorrect output for subtraction");
    endtask

    task test_rounding_modes();
        // [REQ_ROUNDING_MODES] Test rounding modes
        enable = 1;
        fpu_op = 0; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        rmode = 2'b01; // Round towards zero
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for round towards zero");

        rmode = 2'b10; // Round towards positive infinity
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for round towards positive infinity");
    endtask

    task test_normalization_and_exponent_adjustment();
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
        enable = 1;
        fpu_op = 0; // Addition
        opa = 64'h7FEFFFFFFFFFFFFF; // Max normal
        opb = 64'h0000000000000001; // Smallest positive
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (out !== 64'h7FF0000000000000) // Expected result: Infinity
            $fatal(1, "FAIL: Incorrect output for normalization and exponent adjustment");
    endtask

    task test_output_generation();
        // [REQ_OUTPUT_GENERATION] Test output generation
        enable = 1;
        fpu_op = 0; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (ready !== 1'b1 || out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output generation");
    endtask

    task test_pipeline_control();
        // [REQ_PIPELINE_CONTROL] Test pipeline control
        enable = 1;
        fpu_op = 0; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Allow processing time
        if (ready !== 1'b1) 
            $fatal(1, "FAIL: Pipeline not ready after operation");
    endtask

endmodule
