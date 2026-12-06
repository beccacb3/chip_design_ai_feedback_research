module tb_REQ_ALU_DIGIT_CARRY_FLAG;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire [7:0]   DO;
    wire         Z_Tst;
    wire         g;
    wire [7:0]   W;
    wire         Z;
    wire         DC;
    wire         C;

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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Expected DC value tracker
    logic expected_DC;

    // =========================================================================
    // Tasks
    // =========================================================================

    // Task to apply reset and initialize
    task automatic apply_reset();
        Rst    <= 1'b1;
        CE     <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst    <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to drive inputs and wait one full clock cycle (sample after posedge)
    task automatic drive_and_wait(
        input logic ce_val,
        input logic [11:0] alu_op_val,
        input logic we_psw_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        @(negedge Clk);  // sample outputs after they settle
    endtask

    // =========================================================================
    // Functions for expected value computation
    // =========================================================================

    // Compute C3: carry out of lower nibble addition A[3:0] + Y[3:0] + C_In
    // Uses actual DUT W value to match DUT internal state.
    function automatic logic compute_c3(
        input logic [7:0] ki,
        input logic [7:0] di,
        input logic [7:0] w,
        input logic [11:0] alu_op
    );
        logic [7:0] A, B, Y;
        logic       B_Inv, C_In;
        logic [3:0] A_low, Y_low;
        logic [4:0] sum_low;

        A     = alu_op[3] ? di : ki;
        B     = alu_op[2] ? w  : 8'h00;
        B_Inv = alu_op[1];
        C_In  = alu_op[0];
        Y     = B_Inv ? ~B : B;

        A_low   = A[3:0];
        Y_low   = Y[3:0];
        sum_low = {1'b0, A_low} + {1'b0, Y_low} + {4'b0, C_In};
        return sum_low[4];
    endfunction

    // Compute expected DC based on specification rules
    function automatic logic compute_expected_DC(
        input logic current_DC,
        input logic ce,
        input logic [11:0] alu_op,
        input logic we_psw,
        input logic [7:0] do_val,
        input logic c3
    );
        logic dc_sel;
        dc_sel = alu_op[5] & alu_op[4];
        if (ce) begin
            if (dc_sel)
                return c3;
            else if (we_psw)
                return do_val[1];
            else
                return current_DC;
        end else begin
            return current_DC;
        end
    endfunction

    // =========================================================================
    // Check DC against expected and report fatal if mismatch
    // =========================================================================
    task automatic check_dc(input string scenario);
        if (DC !== expected_DC) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Scenario '%s': DC=%b, expected=%b at time %t",
                   scenario, DC, expected_DC, $time);
        end
    endtask

    // =========================================================================
    // Helper: write a known value to W register
    // Uses ALU_Op that performs A + 0 with WE_W asserted.
    // ALU_Op[11] is assumed to be WE_W based on typical encoding.
    // A_Sel=0 (KI), B_Sel=0 (0), B_Inv=0, C_In=0 => result = KI.
    // =========================================================================
    task automatic write_W(input logic [7:0] value);
        // ALU_Op = {WE_W=1, others=0} = 12'h800
        // This performs: A=KI, B=0, Y=0, add => result = KI
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, value);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize clock and signals
        Clk      = 1'b0;
        Rst      = 1'b1;
        CE       = 1'b0;
        WE_PSW   = 1'b0;
        ALU_Op   = 12'h000;
        DI       = 8'h00;
        KI       = 8'h00;
        expected_DC = 1'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, DC should be cleared (0).
        // ---------------------------------------------------------------
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] After reset, DC=%b, expected 0 at time %t", DC, $time);
        end
        expected_DC = 1'b0;
        $display("Scenario reset_active passed.");

        // ---------------------------------------------------------------
        // Initialize W to a known value for subsequent tests.
        // We'll set W = 8'h55.
        // ---------------------------------------------------------------
        write_W(8'h55);

        // ---------------------------------------------------------------
        // Scenario 2: digit_carry_selected
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // DC should be set to C3 (carry from lower nibble addition)
        // ---------------------------------------------------------------

        // Test 2a: C3=0
        // A=KI=0x01, B=W=0x55, B_Inv=0, C_In=0
        // Lower nibble: 1 + 5 = 6, no carry => C3=0
        // ALU_Op: DC_Sel=1 (bits 5,4=1), A_Sel=0, B_Sel=1, B_Inv=0, C_In=0
        // ALU_Op = 12'b00_11_0_1_0_0 = 12'h034
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=0");

        // Test 2b: C3=1
        // A=KI=0x0F, B=W=0x55, B_Inv=0, C_In=0
        // Lower nibble: 0xF + 0x5 = 0x14, carry => C3=1
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=1");

        // Test 2c: B_Inv=1, C3=0
        // A=KI=0x01, B=W=0x55, B_Inv=1 => Y=~0x55=0xAA
        // Lower nibble: 1 + 0xA = 0xB, no carry => C3=0
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=1, C_In=0 => 12'h036
        drive_and_wait(1'b1, 12'h036, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h036, 1'b0, DO, compute_c3(KI, DI, W, 12'h036));
        check_dc("digit_carry_selected B_Inv=1 C3=0");

        // Test 2d: B_Inv=1, C3=1
        // A=KI=0x06, B=W=0x55, B_Inv=1 => Y=~0x55=0xAA
        // Lower nibble: 6 + 0xA = 0x10, carry => C3=1
        drive_and_wait(1'b1, 12'h036, 1'b0, 8'h00, 8'h06);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h036, 1'b0, DO, compute_c3(KI, DI, W, 12'h036));
        check_dc("digit_carry_selected B_Inv=1 C3=1");

        // Test 2e: C_In=1, C3=0
        // A=KI=0x00, B=W=0x55, B_Inv=0, C_In=1
        // Lower nibble: 0 + 5 + 1 = 6, no carry => C3=0
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=0, C_In=1 => 12'h035
        drive_and_wait(1'b1, 12'h035, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h035, 1'b0, DO, compute_c3(KI, DI, W, 12'h035));
        check_dc("digit_carry_selected C_In=1 C3=0");

        // Test 2f: C_In=1, C3=1
        // A=KI=0x0E, B=W=0x55, B_Inv=0, C_In=1
        // Lower nibble: 0xE + 0x5 + 1 = 0x14, carry => C3=1
        drive_and_wait(1'b1, 12'h035, 1'b0, 8'h00, 8'h0E);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h035, 1'b0, DO, compute_c3(KI, DI, W, 12'h035));
        check_dc("digit_carry_selected C_In=1 C3=1");

        // Test 2g: A_Sel=1 (A=DI), C3=1
        // DI=0x0F, B=W=0x55, B_Inv=0, C_In=0
        // Lower nibble: 0xF + 0x5 = 0x14, carry => C3=1
        // ALU_Op: DC_Sel=1, A_Sel=1, B_Sel=1, B_Inv=0, C_In=0 => 12'h03C
        drive_and_wait(1'b1, 12'h03C, 1'b0, 8'h0F, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h03C, 1'b0, DO, compute_c3(KI, DI, W, 12'h03C));
        check_dc("digit_carry_selected A_Sel=1 C3=1");

        // Test 2h: B_Sel=0 (B=0), C3=0
        // A=KI=0x01, B=0, B_Inv=0, C_In=0
        // Lower nibble: 1 + 0 = 1, no carry => C3=0
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=0, B_Inv=0, C_In=0 => 12'h030
        drive_and_wait(1'b1, 12'h030, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h030, 1'b0, DO, compute_c3(KI, DI, W, 12'h030));
        check_dc("digit_carry_selected B_Sel=0 C3=0");

        $display("Scenario digit_carry_selected passed.");

        // ---------------------------------------------------------------
        // Scenario 3: psw_write_enabled
        // DC_Sel = 0, WE_PSW = 1, CE = 1
        // DC should be set to DO[1]
        // ---------------------------------------------------------------

        // First, set DC to a known value (0) using digit_carry_selected.
        write_W(8'h55);
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01); // C3=0 => DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("psw_write_enabled setup DC=0");

        // Now set W=0xAA so that AND with KI=0xFF produces DO=0xAA, DO[1]=1.
        write_W(8'hAA);
        // Perform AND operation: ALU_Op with LU_Op=AND (assume bits 9:8=00),
        // DC_Sel=0, A_Sel=0 (KI), B_Sel=1 (W).
        // ALU_Op = 12'h020 (bit 5=1, bit 4=0 => DC_Sel=0, bit 2=1 => B_Sel=1)
        // KI=0xFF, W=0xAA => DO=0xAA, DO[1]=1.
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_enabled DO[1]=1");

        // Now set W=0x55 so that AND with KI=0xFF produces DO=0x55, DO[1]=0.
        write_W(8'h55);
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_enabled DO[1]=0");

        $display("Scenario psw_write_enabled passed.");

        // ---------------------------------------------------------------
        // Scenario 4: psw_write_disabled
        // DC_Sel = 0, WE_PSW = 0, CE = 1
        // DC should retain its value.
        // ---------------------------------------------------------------

        // Set DC=1 using psw_write_enabled with DO[1]=1.
        write_W(8'hAA);
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_disabled setup DC=1");

        // Now perform operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 1 even though DO[1] would be 0.
        // Use AND with KI=0x00 => DO=0x00, DO[1]=0.
        drive_and_wait(1'b1, 12'h020, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b0, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_disabled retain DC=1");

        // Set DC=0 using psw_write_enabled with DO[1]=0.
        write_W(8'h55);
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_disabled setup DC=0");

        // Now perform operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 0.
        drive_and_wait(1'b1, 12'h020, 1'b0, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b0, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("psw_write_disabled retain DC=0");

        $display("Scenario psw_write_disabled passed.");

        // ---------------------------------------------------------------
        // Scenario 5: clock_disabled
        // CE = 0, DC should retain its value regardless of other inputs.
        // ---------------------------------------------------------------

        // Set DC=1 using psw_write_enabled.
        write_W(8'hAA);
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("clock_disabled setup DC=1");

        // CE=0, try to change DC via DC_Sel=1 with C3=1.
        // DC should stay 1.
        drive_and_wait(1'b0, 12'h034, 1'b0, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=1 with DC_Sel=1");

        // CE=0, try to change DC via WE_PSW=1 with DO[1]=0.
        // DC should stay 1.
        write_W(8'h55);  // CE=1 to update W
        drive_and_wait(1'b0, 12'h020, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("clock_disabled retain DC=1 with WE_PSW=1");

        // Set DC=0 using psw_write_enabled.
        write_W(8'h55);
        drive_and_wait(1'b1, 12'h020, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("clock_disabled setup DC=0");

        // CE=0, try to change DC via DC_Sel=1 with C3=1.
        // DC should stay 0.
        drive_and_wait(1'b0, 12'h034, 1'b0, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=0 with DC_Sel=1");

        // CE=0, try to change DC via WE_PSW=1 with DO[1]=1.
        // DC should stay 0.
        write_W(8'hAA);  // CE=1 to update W
        drive_and_wait(1'b0, 12'h020, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h020, 1'b1, DO, compute_c3(KI, DI, W, 12'h020));
        check_dc("clock_disabled retain DC=0 with WE_PSW=1");

        $display("Scenario clock_disabled passed.");

        // ---------------------------------------------------------------
        // Scenario 6: DC_Sel priority over WE_PSW
        // When both DC_Sel=1 and WE_PSW=1, DC should be C3 (not DO[1]).
        // ---------------------------------------------------------------

        // Set W=0x55.
        write_W(8'h55);

        // Test 6a: C3=0, but DO[1] might be 1.
        // A=KI=0x01, B=W=0x55, B_Inv=0, C_In=0 => C3=0.
        // DO = 0x01 + 0x55 = 0x56, DO[1]=1.
        // DC should be 0 (C3), not 1 (DO[1]).
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=0 DO[1]=1");

        // Test 6b: C3=1, but DO[1] might be 0.
        // A=KI=0x0F, B=W=0x55, B_Inv=0, C_In=0 => C3=1.
        // DO = 0x0F + 0x55 = 0x64, DO[1]=0.
        // DC should be 1 (C3), not 0 (DO[1]).
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=1 DO[1]=0");

        $display("Scenario DC_Sel priority over WE_PSW passed.");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
