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

    // Task for Reset Tests
    task test_reset();
        // [REQ_RESET] Test reset functionality
        rst = 1; #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) 
            $fatal(1, "FAIL: Reset did not initialize outputs correctly");
        
        rst = 0; enable = 1; #(CLK_PERIOD);
        if (out !== 64'b0 || ready !== 1'b0) 
            $fatal(1, "FAIL: Outputs not initialized after reset");
    endtask

    // Task for Operand Decomposition Tests
    task test_operand_decomposition();
        // [REQ_OPERAND_DECOMPOSITION] Test operand decomposition
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        // Check expected output
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for addition operation");
    endtask

    // Task for Special Case Infinity Tests
    task test_special_case_infinity();
        // [REQ_SPECIAL_CASE_INFINITY] Test infinity handling
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h7FF0000000000000) // Expected result: Infinity
            $fatal(1, "FAIL: Incorrect output for infinity input");

        // Test NaN handling
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h7FF8000000000000) // Expected result: NaN
            $fatal(1, "FAIL: Incorrect output for NaN input");
    endtask

    // Task for Operand Alignment Tests
    task test_operand_alignment();
        // [REQ_OPERAND_ALIGNMENT] Test operand alignment
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
    endtask

    // Task for Addition/Subtraction Tests
    task test_addition_subtraction();
        // [REQ_ADDITION_SUBTRACTION] Test addition and subtraction
        enable = 1; fpu_op = 1; rmode = 2'b00; // Subtraction
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h3FF0000000000000) // Expected result: 1.0
            $fatal(1, "FAIL: Incorrect output for subtraction operation");
    endtask

    // Task for Rounding Modes Tests
    task test_rounding_modes();
        // [REQ_ROUNDING_MODES] Test rounding modes
        enable = 1; fpu_op = 0; rmode = 2'b01; // Round towards zero
        opa = 64'h4000000000000001; // 2.0000000000000001
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h4000000000000000) // Expected result: 2.0
            $fatal(1, "FAIL: Incorrect output for round towards zero");

        // Test round towards positive infinity
        enable = 1; fpu_op = 0; rmode = 2'b10; // Round towards positive infinity
        opa = 64'h4000000000000001; // 2.0000000000000001
        opb = 64'h4000000000000000; // 2.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h4000000000000001) // Expected result: 2.0
            $fatal(1, "FAIL: Incorrect output for round towards positive infinity");
    endtask

    // Task for Normalization and Exponent Adjustment Tests
    task test_normalization_and_exponent_adjustment();
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output after normalization");
    endtask

    // Task for Output Generation Tests
    task test_output_generation();
        // [REQ_OUTPUT_GENERATION] Test output generation
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
        if (out !== 64'h4020000000000000) // Expected result: 5.0
            $fatal(1, "FAIL: Incorrect output for output generation");
    endtask

    // Task for Pipeline Control Tests
    task test_pipeline_control();
        // [REQ_PIPELINE_CONTROL] Test pipeline control
        enable = 1; fpu_op = 0; rmode = 2'b00; // Addition
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4008000000000000; // 3.0
        #(CLK_PERIOD); // Wait for one clock cycle for processing
        wait(ready); // Wait until ready is asserted
    endtask

endmodule
