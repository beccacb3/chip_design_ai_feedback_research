`timescale 1ns / 1ps

module tb_REQ_OPERAND_DECOMPOSITION;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg         fpu_op;
    reg  [1:0]  rmode;
    reg  [63:0] opa;
    reg  [63:0] opb;
    wire [63:0] out;
    wire        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Internal DUT signal access via hierarchical paths
    wire        dut_fpu_op_1;
    wire        dut_fpu_op_2;
    wire        dut_fpu_op_3;
    wire        dut_fpu_op_final;
    wire [1:0]  dut_rm_1;
    wire [1:0]  dut_rm_2;
    wire [1:0]  dut_rm_3;
    wire [1:0]  dut_rm_4;
    wire [1:0]  dut_rm_5;
    wire [1:0]  dut_rm_6;
    wire [1:0]  dut_rm_7;
    wire [1:0]  dut_rm_8;
    wire [1:0]  dut_rm_9;
    wire [1:0]  dut_rm_10;
    wire [1:0]  dut_rm_11;
    wire [1:0]  dut_rm_12;
    wire [1:0]  dut_rm_13;
    wire [1:0]  dut_rm_14;
    wire [1:0]  dut_rm_15;
    wire [1:0]  dut_rm_16;
    wire        dut_sign_a;
    wire        dut_sign_b;
    wire [10:0] dut_exponent_a;
    wire [10:0] dut_exponent_b;
    wire [51:0] dut_mantissa_a;
    wire [51:0] dut_mantissa_b;

    // Hierarchical assignments
    assign dut_fpu_op_1     = dut.fpu_op_1;
    assign dut_fpu_op_2     = dut.fpu_op_2;
    assign dut_fpu_op_3     = dut.fpu_op_3;
    assign dut_fpu_op_final = dut.fpu_op_final;
    assign dut_rm_1         = dut.rm_1;
    assign dut_rm_2         = dut.rm_2;
    assign dut_rm_3         = dut.rm_3;
    assign dut_rm_4         = dut.rm_4;
    assign dut_rm_5         = dut.rm_5;
    assign dut_rm_6         = dut.rm_6;
    assign dut_rm_7         = dut.rm_7;
    assign dut_rm_8         = dut.rm_8;
    assign dut_rm_9         = dut.rm_9;
    assign dut_rm_10        = dut.rm_10;
    assign dut_rm_11        = dut.rm_11;
    assign dut_rm_12        = dut.rm_12;
    assign dut_rm_13        = dut.rm_13;
    assign dut_rm_14        = dut.rm_14;
    assign dut_rm_15        = dut.rm_15;
    assign dut_rm_16        = dut.rm_16;
    assign dut_sign_a       = dut.sign_a;
    assign dut_sign_b       = dut.sign_b;
    assign dut_exponent_a   = dut.exponent_a;
    assign dut_exponent_b   = dut.exponent_b;
    assign dut_mantissa_a   = dut.mantissa_a;
    assign dut_mantissa_b   = dut.mantissa_b;

    // Helper function to build a double-precision value
    function [63:0] make_double(input sign, input [10:0] exp, input [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction

    // Task to apply reset
    task apply_reset();
        rst    = 1;
        enable = 0;
        fpu_op = 0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        @(posedge clk);
        rst    = 0;
        @(posedge clk);
    endtask

    // Task to run a single test vector and check decomposition
    // Arguments are positional to ensure Icarus Verilog compatibility
    task test_decomposition(
        input        test_fpu_op,
        input [1:0]  test_rmode,
        input [63:0] test_opa,
        input [63:0] test_opb,
        input        exp_sign_a,
        input [10:0] exp_exponent_a,
        input [51:0] exp_mantissa_a,
        input        exp_sign_b,
        input [10:0] exp_exponent_b,
        input [51:0] exp_mantissa_b,
        input        exp_fpu_op_1,
        input [1:0]  exp_rm_1,
        input string scenario
    );
        // Apply stimulus
        @(negedge clk);
        fpu_op = test_fpu_op;
        rmode  = test_rmode;
        opa    = test_opa;
        opb    = test_opb;
        enable = 1;
        @(negedge clk);
        enable = 0;

        // Wait one cycle for the first pipeline stage to latch
        @(negedge clk);

        // Check sign_a
        if (dut_sign_a !== exp_sign_a) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: sign_a mismatch. Expected %b, got %b",
                   scenario, exp_sign_a, dut_sign_a);
        end

        // Check exponent_a
        if (dut_exponent_a !== exp_exponent_a) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: exponent_a mismatch. Expected %h, got %h",
                   scenario, exp_exponent_a, dut_exponent_a);
        end

        // Check mantissa_a
        if (dut_mantissa_a !== exp_mantissa_a) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: mantissa_a mismatch. Expected %h, got %h",
                   scenario, exp_mantissa_a, dut_mantissa_a);
        end

        // Check sign_b
        if (dut_sign_b !== exp_sign_b) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: sign_b mismatch. Expected %b, got %b",
                   scenario, exp_sign_b, dut_sign_b);
        end

        // Check exponent_b
        if (dut_exponent_b !== exp_exponent_b) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: exponent_b mismatch. Expected %h, got %h",
                   scenario, exp_exponent_b, dut_exponent_b);
        end

        // Check mantissa_b
        if (dut_mantissa_b !== exp_mantissa_b) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: mantissa_b mismatch. Expected %h, got %h",
                   scenario, exp_mantissa_b, dut_mantissa_b);
        end

        // Check fpu_op_1 propagation
        if (dut_fpu_op_1 !== exp_fpu_op_1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: fpu_op_1 mismatch. Expected %b, got %b",
                   scenario, exp_fpu_op_1, dut_fpu_op_1);
        end

        // Check rm_1 propagation
        if (dut_rm_1 !== exp_rm_1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Scenario %s: rm_1 mismatch. Expected %b, got %b",
                   scenario, exp_rm_1, dut_rm_1);
        end

        $display("PASS: [REQ_OPERAND_DECOMPOSITION] Scenario %s", scenario);
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: addition_mode
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b00,                                         // test_rmode
            make_double(1'b0, 11'h400, 52'h00000_00000000), // test_opa (2.0)
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opb (1.0)
            1'b0,                                          // exp_sign_a
            11'h400,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h3FF,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b00,                                         // exp_rm_1
            "addition_mode"                                // scenario
        );

        // ------------------------------------------------------------
        // Scenario: subtraction_mode
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b01,                                         // test_rmode
            make_double(1'b0, 11'h401, 52'h80000_00000000), // test_opa (3.0)
            make_double(1'b1, 11'h400, 52'h00000_00000000), // test_opb (-2.0)
            1'b0,                                          // exp_sign_a
            11'h401,                                       // exp_exponent_a
            52'h80000_00000000,                            // exp_mantissa_a
            1'b1,                                          // exp_sign_b
            11'h400,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b01,                                         // exp_rm_1
            "subtraction_mode"                             // scenario
        );

        // ------------------------------------------------------------
        // Scenario: equal_exponents
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b10,                                         // test_rmode
            make_double(1'b0, 11'h402, 52'h40000_00000000), // test_opa (5.0)
            make_double(1'b1, 11'h402, 52'h20000_00000000), // test_opb (-4.5)
            1'b0,                                          // exp_sign_a
            11'h402,                                       // exp_exponent_a
            52'h40000_00000000,                            // exp_mantissa_a
            1'b1,                                          // exp_sign_b
            11'h402,                                       // exp_exponent_b
            52'h20000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b10,                                         // exp_rm_1
            "equal_exponents"                              // scenario
        );

        // ------------------------------------------------------------
        // Scenario: different_exponents
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b11,                                         // test_rmode
            make_double(1'b1, 11'h405, 52'h10000_00000000), // test_opa (-34.0)
            make_double(1'b0, 11'h3FE, 52'h80000_00000000), // test_opb (0.75)
            1'b1,                                          // exp_sign_a
            11'h405,                                       // exp_exponent_a
            52'h10000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h3FE,                                       // exp_exponent_b
            52'h80000_00000000,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b11,                                         // exp_rm_1
            "different_exponents"                          // scenario
        );

        // ------------------------------------------------------------
        // Scenario: zero_exponent_a (opa is zero or subnormal with exp=0)
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b00,                                         // test_rmode
            make_double(1'b0, 11'h000, 52'h00000_00000000), // test_opa (+0)
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opb (1.0)
            1'b0,                                          // exp_sign_a
            11'h000,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h3FF,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b00,                                         // exp_rm_1
            "zero_exponent_a"                              // scenario
        );

        // ------------------------------------------------------------
        // Scenario: zero_exponent_b (opb is zero or subnormal with exp=0)
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b01,                                         // test_rmode
            make_double(1'b1, 11'h400, 52'h00000_00000000), // test_opa (-2.0)
            make_double(1'b0, 11'h000, 52'h00000_00000000), // test_opb (+0)
            1'b1,                                          // exp_sign_a
            11'h400,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h000,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b01,                                         // exp_rm_1
            "zero_exponent_b"                              // scenario
        );

        // ------------------------------------------------------------
        // Scenario: max_exponent_a (opa has max exponent, not infinity)
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b10,                                         // test_rmode
            make_double(1'b0, 11'h7FE, 52'hFFFFF_FFFFFFFF), // test_opa (Max normal)
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opb (1.0)
            1'b0,                                          // exp_sign_a
            11'h7FE,                                       // exp_exponent_a
            52'hFFFFF_FFFFFFFF,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h3FF,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b10,                                         // exp_rm_1
            "max_exponent_a"                               // scenario
        );

        // ------------------------------------------------------------
        // Scenario: max_exponent_b (opb has max exponent, not infinity)
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b11,                                         // test_rmode
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opa (1.0)
            make_double(1'b1, 11'h7FE, 52'hAAAAA_AAAAAAAA), // test_opb (Large negative)
            1'b0,                                          // exp_sign_a
            11'h3FF,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b1,                                          // exp_sign_b
            11'h7FE,                                       // exp_exponent_b
            52'hAAAAA_AAAAAAAA,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b11,                                         // exp_rm_1
            "max_exponent_b"                               // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opa_zero
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b00,                                         // test_rmode
            64'h0000_0000_0000_0000,                       // test_opa (+0)
            make_double(1'b0, 11'h402, 52'h80000_00000000), // test_opb (6.0)
            1'b0,                                          // exp_sign_a
            11'h000,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h402,                                       // exp_exponent_b
            52'h80000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b00,                                         // exp_rm_1
            "opa_zero"                                     // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opa_subnormal
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b01,                                         // test_rmode
            make_double(1'b0, 11'h000, 52'h00000_00000001), // test_opa (Smallest subnormal)
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opb (1.0)
            1'b0,                                          // exp_sign_a
            11'h000,                                       // exp_exponent_a
            52'h00000_00000001,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h3FF,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b01,                                         // exp_rm_1
            "opa_subnormal"                                // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opa_normal
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b10,                                         // test_rmode
            make_double(1'b1, 11'h403, 52'h20000_00000000), // test_opa (-9.0)
            make_double(1'b0, 11'h400, 52'h00000_00000000), // test_opb (2.0)
            1'b1,                                          // exp_sign_a
            11'h403,                                       // exp_exponent_a
            52'h20000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h400,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b10,                                         // exp_rm_1
            "opa_normal"                                   // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opb_zero
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b11,                                         // test_rmode
            make_double(1'b0, 11'h401, 52'h40000_00000000), // test_opa (5.0)
            64'h8000_0000_0000_0000,                       // test_opb (-0)
            1'b0,                                          // exp_sign_a
            11'h401,                                       // exp_exponent_a
            52'h40000_00000000,                            // exp_mantissa_a
            1'b1,                                          // exp_sign_b
            11'h000,                                       // exp_exponent_b
            52'h00000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b11,                                         // exp_rm_1
            "opb_zero"                                     // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opb_subnormal
        // ------------------------------------------------------------
        test_decomposition(
            1'b1,                                          // test_fpu_op
            2'b00,                                         // test_rmode
            make_double(1'b0, 11'h3FF, 52'h00000_00000000), // test_opa (1.0)
            make_double(1'b1, 11'h000, 52'h00000_00000002), // test_opb (Negative subnormal)
            1'b0,                                          // exp_sign_a
            11'h3FF,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b1,                                          // exp_sign_b
            11'h000,                                       // exp_exponent_b
            52'h00000_00000002,                            // exp_mantissa_b
            1'b1,                                          // exp_fpu_op_1
            2'b00,                                         // exp_rm_1
            "opb_subnormal"                                // scenario
        );

        // ------------------------------------------------------------
        // Scenario: opb_normal
        // ------------------------------------------------------------
        test_decomposition(
            1'b0,                                          // test_fpu_op
            2'b01,                                         // test_rmode
            make_double(1'b1, 11'h3FE, 52'h00000_00000000), // test_opa (-0.5)
            make_double(1'b0, 11'h404, 52'hC0000_00000000), // test_opb (28.0)
            1'b1,                                          // exp_sign_a
            11'h3FE,                                       // exp_exponent_a
            52'h00000_00000000,                            // exp_mantissa_a
            1'b0,                                          // exp_sign_b
            11'h404,                                       // exp_exponent_b
            52'hC0000_00000000,                            // exp_mantissa_b
            1'b0,                                          // exp_fpu_op_1
            2'b01,                                         // exp_rm_1
            "opb_normal"                                   // scenario
        );

        // All scenarios passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
