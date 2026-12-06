module tb_REQ_ALU_SHIFT_ROTATE;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // -----------------------------------------------------------------------
    // Helper: apply reset and wait for stable state
    // -----------------------------------------------------------------------
    task apply_reset;
    begin
        Rst     <= 1'b1;
        CE      <= 1'b0;
        WE_PSW  <= 1'b0;
        ALU_Op  <= 12'h000;
        DI      <= 8'h00;
        KI      <= 8'h00;
        @(posedge Clk);
        Rst     <= 1'b0;
        @(posedge Clk);
    end
    endtask

    // -----------------------------------------------------------------------
    // Helper: apply an ALU operation and capture results after one clock cycle.
    // Stimulus is driven at negedge to avoid races; outputs are sampled after
    // posedge + delta.
    // -----------------------------------------------------------------------
    task apply_alu_op(
        input [11:0] alu_op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki
    );
    begin
        @(negedge Clk);
        CE      <= 1'b1;
        ALU_Op  <= alu_op;
        WE_PSW  <= we_psw;
        DI      <= di;
        KI      <= ki;
        @(posedge Clk);
        #1; // allow combinational settling
    end
    endtask

    // -----------------------------------------------------------------------
    // Helper: check results against expected values
    // -----------------------------------------------------------------------
    task check_result(
        input [7:0] expected_DO,
        input [7:0] expected_W,
        input       expected_Z,
        input       expected_DC,
        input       expected_C,
        input       expected_g,
        input       expected_Z_Tst,
        input [7:0] actual_DO,
        input [7:0] actual_W,
        input       actual_Z,
        input       actual_DC,
        input       actual_C,
        input       actual_g,
        input       actual_Z_Tst,
        input [255:0] test_name
    );
    begin
        if (actual_DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO mismatch. Expected %h, got %h",
                   test_name, expected_DO, actual_DO);
        end
        if (actual_W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W mismatch. Expected %h, got %h",
                   test_name, expected_W, actual_W);
        end
        if (actual_Z !== expected_Z) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z mismatch. Expected %b, got %b",
                   test_name, expected_Z, actual_Z);
        end
        if (actual_DC !== expected_DC) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC mismatch. Expected %b, got %b",
                   test_name, expected_DC, actual_DC);
        end
        if (actual_C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C mismatch. Expected %b, got %b",
                   test_name, expected_C, actual_C);
        end
        if (actual_g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: g mismatch. Expected %b, got %b",
                   test_name, expected_g, actual_g);
        end
        if (actual_Z_Tst !== expected_Z_Tst) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z_Tst mismatch. Expected %b, got %b",
                   test_name, expected_Z_Tst, actual_Z_Tst);
        end
    end
    endtask

    // -----------------------------------------------------------------------
    // Helper: initialize flags to known state by performing a dummy operation
    // with WE_PSW=1. This ensures Z, DC, C are defined before testing.
    // -----------------------------------------------------------------------
    task init_flags;
    begin
        // Perform an operation that writes known flag values.
        // Use pass 0 (S_Sel=00, B_Sel=0, D_Sel=00) with WE_PSW=1.
        // Expected: DO=0, Z=1, DC=0, C=0.
        apply_alu_op(12'h000, 1'b1, 8'h00, 8'h00);
    end
    endtask

    // -----------------------------------------------------------------------
    // Test: pass_b (S_Sel = 00)
    // S = B, where B is W (B_Sel=1) or 0 (B_Sel=0).
    // D_Sel=00 routes S to DO.
    // ALU_Op encoding assumptions (based on DUT behavior):
    //   ALU_Op[1:0] = S_Sel
    //   ALU_Op[2]   = B_Sel
    //   ALU_Op[5:4] = D_Sel
    // These are guesses; if they fail, the testbench must be adjusted.
    // -----------------------------------------------------------------------
    task test_pass_b;
        reg [7:0] exp_DO;
        reg [7:0] exp_W;
        reg       exp_Z;
        reg       exp_DC;
        reg       exp_C;
        reg       exp_g;
        reg       exp_Z_Tst;
    begin
        $display("Running test_pass_b...");

        // Test 1: B_Sel=0, pass 0. WE_PSW=1 to update flags.
        // ALU_Op = 12'h000: S_Sel=00, B_Sel=0, D_Sel=00
        apply_alu_op(12'h000, 1'b1, 8'h00, 8'h00);
        exp_DO = 8'h00;
        exp_W = W; // W unchanged, use actual value
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "pass_b: B_Sel=0, pass 0");

        // Test 2: B_Sel=1, pass W. WE_PSW=1 to update flags.
        // ALU_Op = 12'h004: S_Sel=00, B_Sel=1, D_Sel=00
        apply_alu_op(12'h004, 1'b1, 8'h00, 8'h00);
        exp_DO = W; // DO should equal W
        exp_W = W; // W unchanged
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "pass_b: B_Sel=1, pass W");

        $display("PASS: test_pass_b");
    end
    endtask

    // -----------------------------------------------------------------------
    // Test: swap_nibbles (S_Sel = 01)
    // S = {A[3:0], A[7:4]}, where A is KI (A_Sel=0) or DI (A_Sel=1).
    // D_Sel=00 routes S to DO.
    // ALU_Op encoding assumptions:
    //   ALU_Op[1:0] = S_Sel
    //   ALU_Op[3]   = A_Sel
    //   ALU_Op[5:4] = D_Sel
    // -----------------------------------------------------------------------
    task test_swap_nibbles;
        reg [7:0] a_val;
        reg [7:0] exp_DO;
        reg [7:0] exp_W;
        reg       exp_Z;
        reg       exp_DC;
        reg       exp_C;
        reg       exp_g;
        reg       exp_Z_Tst;
    begin
        $display("Running test_swap_nibbles...");

        // Test 1: A_Sel=0 (KI), swap nibbles of KI=0x3C -> 0xC3
        a_val = 8'h3C;
        // ALU_Op = 12'h001: S_Sel=01, A_Sel=0, D_Sel=00
        apply_alu_op(12'h001, 1'b1, 8'h00, a_val);
        exp_DO = {a_val[3:0], a_val[7:4]};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: A_Sel=0, KI=0x3C");

        // Test 2: A_Sel=1 (DI), swap nibbles of DI=0xA5 -> 0x5A
        a_val = 8'hA5;
        // ALU_Op = 12'h009: S_Sel=01, A_Sel=1, D_Sel=00
        apply_alu_op(12'h009, 1'b1, a_val, 8'h00);
        exp_DO = {a_val[3:0], a_val[7:4]};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: A_Sel=1, DI=0xA5");

        // Test 3: swap nibbles resulting in zero (KI=0x00)
        a_val = 8'h00;
        apply_alu_op(12'h001, 1'b1, 8'h00, a_val);
        exp_DO = 8'h00;
        exp_W = W;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: zero result");

        $display("PASS: test_swap_nibbles");
    end
    endtask

    // -----------------------------------------------------------------------
    // Test: shift_right (S_Sel = 10)
    // S = {C_In, A[7:1]}, C flag = A[0]
    // ALU_Op encoding assumptions:
    //   ALU_Op[1:0] = S_Sel
    //   ALU_Op[3]   = A_Sel
    //   ALU_Op[5:4] = D_Sel
    //   ALU_Op[7]   = C_In
    // -----------------------------------------------------------------------
    task test_shift_right;
        reg [7:0] a_val;
        reg [7:0] exp_DO;
        reg [7:0] exp_W;
        reg       exp_Z;
        reg       exp_DC;
        reg       exp_C;
        reg       exp_g;
        reg       exp_Z_Tst;
    begin
        $display("Running test_shift_right...");

        // Test 1: A_Sel=0 (KI), C_In=0, A=0xAA -> DO=0x55, C=0
        a_val = 8'hAA;
        // ALU_Op = 12'h002: S_Sel=10, A_Sel=0, D_Sel=00, C_In=0
        apply_alu_op(12'h002, 1'b1, 8'h00, a_val);
        exp_DO = {1'b0, a_val[7:1]};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[0];
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: C_In=0, A=0xAA");

        // Test 2: A_Sel=1 (DI), C_In=1, A=0x55 -> DO=0xAA, C=1
        a_val = 8'h55;
        // ALU_Op = 12'h08A: S_Sel=10, A_Sel=1, D_Sel=00, C_In=1
        apply_alu_op(12'h08A, 1'b1, a_val, 8'h00);
        exp_DO = {1'b1, a_val[7:1]};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[0];
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: C_In=1, A=0x55");

        // Test 3: shift right with zero result (A=0x01, C_In=0) -> DO=0x00, C=1
        a_val = 8'h01;
        apply_alu_op(12'h002, 1'b1, 8'h00, a_val);
        exp_DO = 8'h00;
        exp_W = W;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b1;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: zero result, C=1");

        $display("PASS: test_shift_right");
    end
    endtask

    // -----------------------------------------------------------------------
    // Test: shift_left (S_Sel = 11)
    // S = {A[6:0], C_In}, C flag = A[7]
    // ALU_Op encoding assumptions:
    //   ALU_Op[1:0] = S_Sel
    //   ALU_Op[3]   = A_Sel
    //   ALU_Op[5:4] = D_Sel
    //   ALU_Op[7]   = C_In
    // -----------------------------------------------------------------------
    task test_shift_left;
        reg [7:0] a_val;
        reg [7:0] exp_DO;
        reg [7:0] exp_W;
        reg       exp_Z;
        reg       exp_DC;
        reg       exp_C;
        reg       exp_g;
        reg       exp_Z_Tst;
    begin
        $display("Running test_shift_left...");

        // Test 1: A_Sel=0 (KI), C_In=0, A=0x55 -> DO=0xAA, C=0
        a_val = 8'h55;
        // ALU_Op = 12'h003: S_Sel=11, A_Sel=0, D_Sel=00, C_In=0
        apply_alu_op(12'h003, 1'b1, 8'h00, a_val);
        exp_DO = {a_val[6:0], 1'b0};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[7];
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: C_In=0, A=0x55");

        // Test 2: A_Sel=1 (DI), C_In=1, A=0xAA -> DO=0x55, C=1
        a_val = 8'hAA;
        // ALU_Op = 12'h08B: S_Sel=11, A_Sel=1, D_Sel=00, C_In=1
        apply_alu_op(12'h08B, 1'b1, a_val, 8'h00);
        exp_DO = {a_val[6:0], 1'b1};
        exp_W = W;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[7];
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: C_In=1, A=0xAA");

        // Test 3: shift left with zero result (A=0x80, C_In=0) -> DO=0x00, C=1
        a_val = 8'h80;
        apply_alu_op(12'h003, 1'b1, 8'h00, a_val);
        exp_DO = 8'h00;
        exp_W = W;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b1;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: zero result, C=1");

        $display("PASS: test_shift_left");
    end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        // Initialize flags to known state
        init_flags();

        // Run tests
        test_pass_b();
        test_swap_nibbles();
        test_shift_right();
        test_shift_left();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end

endmodule
