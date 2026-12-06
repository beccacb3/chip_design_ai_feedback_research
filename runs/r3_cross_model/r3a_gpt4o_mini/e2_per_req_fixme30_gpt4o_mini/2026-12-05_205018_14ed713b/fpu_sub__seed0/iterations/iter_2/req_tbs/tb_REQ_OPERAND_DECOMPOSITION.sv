module tb_REQ_OPERAND_DECOMPOSITION;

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

    // DUT Instance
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
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0; // Release reset
        #(CLK_PERIOD);

        // Test Cases
        test_enabled_operation();
        test_enabled_with_nonzero_operands();
        test_enabled_with_denormal_operand();
        test_enabled_with_zero_operand();
        test_pipeline_disabled();

        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

    // Task to check operand decomposition when enabled
    task test_enabled_operation();
        enable = 1;
        opa = 64'h4120000000000000; // 10.0 in IEEE 754
        opb = 64'h4000000000000000; // 2.0 in IEEE 754
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check decomposition
        if (dut.exponent_a !== 11'b100000001000) // Corrected exponent of 10.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent A mismatch");
        if (dut.mantissa_a !== 52'b1000000000000000000000000000000000000000000000000000) // Mantissa of 10.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa A mismatch");
        if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent B mismatch");
        if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa B mismatch");
    endtask

    // Task to check operand decomposition with non-zero operands
    task test_enabled_with_nonzero_operands();
        enable = 1;
        opa = 64'hC120000000000000; // -10.0 in IEEE 754
        opb = 64'h4000000000000000; // 2.0 in IEEE 754
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check decomposition
        if (dut.exponent_a !== 11'b100000001000) // Corrected exponent of -10.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent A mismatch");
        if (dut.mantissa_a !== 52'b1000000000000000000000000000000000000000000000000000) // Mantissa of -10.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa A mismatch");
        if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent B mismatch");
        if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa B mismatch");
    endtask

    // Task to check operand decomposition with denormal operand
    task test_enabled_with_denormal_operand();
        enable = 1;
        opa = 64'h0000000000000001; // Smallest positive denormal number
        opb = 64'h4000000000000000; // 2.0 in IEEE 754
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check decomposition
        if (dut.exponent_a !== 11'b00000000000) // Exponent of denormal
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent A mismatch for denormal");
        if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000001) // Mantissa of denormal
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa A mismatch for denormal");
        if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent B mismatch");
        if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa B mismatch");
    endtask

    // Task to check operand decomposition with zero operand
    task test_enabled_with_zero_operand();
        enable = 1;
        opa = 64'h0000000000000000; // Zero
        opb = 64'h4000000000000000; // 2.0 in IEEE 754
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check decomposition
        if (dut.exponent_a !== 11'b00000000000) // Exponent of zero
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent A mismatch for zero");
        if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of zero
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa A mismatch for zero");
        if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Exponent B mismatch");
        if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Mantissa B mismatch");
    endtask

    // Task to check pipeline disabled
    task test_pipeline_disabled();
        rst = 1;
        #(CLK_PERIOD);
        rst = 0;
        enable = 0; // Disable operation
        opa = 64'h4120000000000000; // 10.0 in IEEE 754
        opb = 64'h4000000000000000; // 2.0 in IEEE 754
        fpu_op = 3'b000; // Subtraction operation
        #(CLK_PERIOD);

        // Check that outputs are not updated
        if (dut.sign !== 1'bx || dut.diff_2 !== 56'bx || dut.exponent_2 !== 11'bx)
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Outputs should not change when pipeline is disabled");
    endtask

endmodule
