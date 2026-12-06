// Self-checking testbench for P16C5x_ALU
// Covers all requirement groups from the specification

`timescale 1ns / 1ps

module tb_P16C5x_ALU;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    logic [7:0]  DO;
    logic        Z_Tst;
    logic        g;
    logic [7:0]  W;
    logic        Z;
    logic        DC;
    logic        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst   (Rst),
        .Clk   (Clk),
        .CE    (CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI    (DI),
        .KI    (KI),
        .DO    (DO),
        .Z_Tst (Z_Tst),
        .g     (g),
        .W     (W),
        .Z     (Z),
        .DC    (DC),
        .C     (C)
    );

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

    // Expected state tracking (combinational predictions for current inputs)
    logic [7:0] exp_DO_comb;
    logic [7:0] exp_W_comb;
    logic       exp_Z_comb;
    logic       exp_DC_comb;
    logic       exp_C_comb;
    logic       exp_g_comb;
    logic       exp_Z_Tst_comb;

    // Pipeline registers for expected registered outputs (delayed by one cycle)
    logic [7:0] exp_DO_d1;
    logic [7:0] exp_W_d1;
    logic       exp_Z_d1;
    logic       exp_DC_d1;
    logic       exp_C_d1;

    // Internal signal reconstruction for expected value calculation
    logic [7:0] A, B, Y;
    logic [7:0] X, V, S, U;
    logic       C3, C7;
    logic [1:0] LU_Op;
    logic [1:0] S_Sel;
    logic [1:0] D_Sel;
    logic [2:0] Bit;
    logic       Set;
    logic       Tst;
    logic [7:0] Msk;
    logic       T;
    logic       A_Sel, B_Sel, B_Inv, C_In;
    logic       WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, C_Drv;

    // Decode ALU_Op fields
    always_comb begin
        A_Sel  = ALU_Op[11];
        B_Sel  = ALU_Op[10];
        B_Inv  = ALU_Op[9];
        C_In   = ALU_Op[8];
        LU_Op  = ALU_Op[1:0];
        S_Sel  = ALU_Op[1:0];
        D_Sel  = ALU_Op[7:6];
        Bit    = ALU_Op[2:0];
        Set    = ALU_Op[3];
        Tst    = ALU_Op[8];
        WE_W   = ALU_Op[9];
        Z_Sel  = ALU_Op[5];
        DC_Sel = ALU_Op[5] & ALU_Op[4];
        C_Sel  = ALU_Op[5];
        S_Dir  = ALU_Op[4];
        C_Drv  = ALU_Op[4];
    end

    // Reconstruct internal signals for expected value calculation
    always_comb begin
        // Operand selection
        A = A_Sel ? KI : DI;
        B = B_Sel ? W : 8'h00;
        Y = B_Inv ? ~B : B;

        // Addition: lower nibble first to produce C3, then upper nibble uses C3
        {C3, X[3:0]} = A[3:0] + Y[3:0] + C_In;
        {C7, X[7:4]} = A[7:4] + Y[7:4] + C3;

        // Logical operations
        case (LU_Op)
            2'b00: V = ~A;
            2'b01: V = A | B;
            2'b10: V = A & B;
            2'b11: V = A ^ B;
        endcase

        // Shift/Rotate operations
        case (S_Sel)
            2'b00: S = B;
            2'b01: S = {A[3:0], A[7:4]};
            2'b10: S = {C, B[7:1]};
            2'b11: S = {B[6:0], C};
        endcase

        // Bit manipulation
        Msk = 8'h01 << Bit;
        T   = |(DI & Msk);
        U   = Set ? (DI | Msk) : (DI & ~Msk);

        // Output selection (combinational prediction)
        case (D_Sel)
            2'b00: exp_DO_comb = X;
            2'b01: exp_DO_comb = V;
            2'b10: exp_DO_comb = S;
            2'b11: exp_DO_comb = U;
        endcase

        // g output (combinational)
        if (Tst) begin
            if (Set)
                exp_g_comb = T;
            else
                exp_g_comb = ~T;
        end else begin
            exp_g_comb = 1'b0;
        end

        // Z_Tst is derived from the current DO output (registered)
        // We compute it from exp_DO_d1 because DO is registered and delayed
        exp_Z_Tst_comb = (exp_DO_d1 == 8'h00);
    end

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(negedge Clk);
        // Clear pipeline after reset
        exp_DO_d1 = 8'h00;
        exp_W_d1  = 8'h00;
        exp_Z_d1  = 1'b0;
        exp_DC_d1 = 1'b0;
        exp_C_d1  = 1'b0;
    endtask

    // Task to check combinational outputs (g, Z_Tst)
    // Called after negedge Clk when registered outputs are stable
    task automatic check_combinational(
        input string check_name,
        input string req_id
    );
        if (Z_Tst !== exp_Z_Tst_comb) begin
            $fatal(1, "FAIL [%s] %s: Z_Tst mismatch. Expected %b, got %b", req_id, check_name, exp_Z_Tst_comb, Z_Tst);
        end
        if (g !== exp_g_comb) begin
            $fatal(1, "FAIL [%s] %s: g mismatch. Expected %b, got %b", req_id, check_name, exp_g_comb, g);
        end
    endtask

    // Task to check registered outputs (DO, W, Z, DC, C)
    task automatic check_registered(
        input string check_name,
        input string req_id
    );
        if (DO !== exp_DO_d1) begin
            $fatal(1, "FAIL [%s] %s: DO mismatch. Expected 0x%02h, got 0x%02h", req_id, check_name, exp_DO_d1, DO);
        end
        if (W !== exp_W_d1) begin
            $fatal(1, "FAIL [%s] %s: W mismatch. Expected 0x%02h, got 0x%02h", req_id, check_name, exp_W_d1, W);
        end
        if (Z !== exp_Z_d1) begin
            $fatal(1, "FAIL [%s] %s: Z mismatch. Expected %b, got %b", req_id, check_name, exp_Z_d1, Z);
        end
        if (DC !== exp_DC_d1) begin
            $fatal(1, "FAIL [%s] %s: DC mismatch. Expected %b, got %b", req_id, check_name, exp_DC_d1, DC);
        end
        if (C !== exp_C_d1) begin
            $fatal(1, "FAIL [%s] %s: C mismatch. Expected %b, got %b", req_id, check_name, exp_C_d1, C);
        end
    endtask

    // Task to apply a clock cycle with given inputs and update expected state
    // The expected values computed from current inputs will be checked on the NEXT cycle
    task automatic apply_cycle(
        input string check_name,
        input string req_id,
        input logic [11:0] alu_op,
        input logic        we_psw,
        input logic        ce,
        input logic [7:0]  di,
        input logic [7:0]  ki,
        input logic        update_expected
    );
        // Drive inputs
        ALU_Op <= alu_op;
        WE_PSW <= we_psw;
        CE     <= ce;
        DI     <= di;
        KI     <= ki;

        // Wait for rising edge (DUT samples inputs here)
        @(posedge Clk);

        // Update expected registered state based on current inputs
        // These will become the expected values for the NEXT cycle's check
        if (update_expected) begin
            // Update expected W
            if (Rst) begin
                exp_W_comb = 8'h00;
            end else if (ce && WE_W) begin
                exp_W_comb = exp_DO_comb;
            end else begin
                exp_W_comb = exp_W_d1; // Retain previous value
            end

            // Update expected Z
            if (Rst) begin
                exp_Z_comb = 1'b0;
            end else if (ce) begin
                if (Z_Sel) begin
                    exp_Z_comb = (exp_DO_comb == 8'h00);  // Z_Tst based on new DO
                end else if (we_psw) begin
                    exp_Z_comb = exp_DO_comb[2];
                end else begin
                    exp_Z_comb = exp_Z_d1; // Retain
                end
            end else begin
                exp_Z_comb = exp_Z_d1; // Retain
            end

            // Update expected DC
            if (Rst) begin
                exp_DC_comb = 1'b0;
            end else if (ce) begin
                if (DC_Sel) begin
                    exp_DC_comb = C3;
                end else if (we_psw) begin
                    exp_DC_comb = exp_DO_comb[1];
                end else begin
                    exp_DC_comb = exp_DC_d1; // Retain
                end
            end else begin
                exp_DC_comb = exp_DC_d1; // Retain
            end

            // Update expected C
            if (Rst) begin
                exp_C_comb = 1'b0;
            end else if (ce) begin
                if (C_Sel) begin
                    if (D_Sel == 2'b00) begin
                        exp_C_comb = C7;
                    end else if (D_Sel == 2'b10) begin
                        // Shift operations
                        if (S_Dir) begin
                            exp_C_comb = A[7]; // Left shift
                        end else begin
                            exp_C_comb = A[0]; // Right shift
                        end
                    end else begin
                        exp_C_comb = 1'b0; // Other modes
                    end
                end else if (we_psw) begin
                    exp_C_comb = exp_DO_comb[0];
                end else begin
                    exp_C_comb = exp_C_d1; // Retain
                end
            end else begin
                exp_C_comb = exp_C_d1; // Retain
            end
        end

        // Wait for falling edge to check all outputs (registered and combinational)
        @(negedge Clk);

        // Check registered outputs against the PREVIOUS cycle's expected values
        check_registered(check_name, req_id);
        check_combinational(check_name, req_id);

        // Pipeline the expected values for the NEXT cycle's check
        exp_DO_d1 = exp_DO_comb;
        exp_W_d1  = exp_W_comb;
        exp_Z_d1  = exp_Z_comb;
        exp_DC_d1 = exp_DC_comb;
        exp_C_d1  = exp_C_comb;
    endtask

    // Initialize
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        exp_W_comb = 8'h00;
        exp_Z_comb = 1'b0;
        exp_DC_comb = 1'b0;
        exp_C_comb = 1'b0;
        exp_DO_d1 = 8'h00;
        exp_W_d1  = 8'h00;
        exp_Z_d1  = 1'b0;
        exp_DC_d1 = 1'b0;
        exp_C_d1  = 1'b0;

        @(posedge Clk);
        @(negedge Clk);
        Rst = 1'b0;
        @(negedge Clk);

        // Check reset values
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION] Reset: DO not cleared");
        if (W  !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE] Reset: W not cleared");
        if (Z  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG] Reset: Z not cleared");
        if (DC !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG] Reset: DC not cleared");
        if (C  !== 1'b0)  $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG] Reset: C not cleared");

        $display("Reset checks passed");

        // ============================================
        // REQ_ALU_OPERAND_SELECTION tests
        // ============================================
        $display("Testing REQ_ALU_OPERAND_SELECTION...");

        // a_sel_immediate: A_Sel=1 selects KI
        // Use addition mode (D_Sel=00) to observe A selection
        // ALU_Op: A_Sel=1, B_Sel=0 (B=0), B_Inv=0, C_In=0, D_Sel=00
        // KI=0x55, DI=0xAA, W=0x00
        // Expected: A=KI=0x55, Y=0, X=0x55
        apply_cycle("a_sel_immediate", "REQ_ALU_OPERAND_SELECTION",
            12'b100_0_0_00_00_000, 1'b0, 1'b1, 8'hAA, 8'h55, 1'b1);

        // a_sel_data_input: A_Sel=0 selects DI
        // ALU_Op: A_Sel=0, B_Sel=0, B_Inv=0, C_In=0, D_Sel=00
        // KI=0x55, DI=0xAA
        // Expected: A=DI=0xAA, Y=0, X=0xAA
        apply_cycle("a_sel_data_input", "REQ_ALU_OPERAND_SELECTION",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'hAA, 8'h55, 1'b1);

        // b_sel_w_register: B_Sel=1 selects W
        // First set W to 0x33 via WE_W
        // ALU_Op: A_Sel=0, B_Sel=0, B_Inv=0, C_In=0, D_Sel=00, WE_W=1
        // DI=0x33, KI=0x00
        apply_cycle("b_sel_w_register_setup", "REQ_ALU_OPERAND_SELECTION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h33, 8'h00, 1'b1);

        // Now test B_Sel=1: A=DI=0x00, B=W=0x33, Y=0x33, X=0x33
        // ALU_Op: A_Sel=0, B_Sel=1, B_Inv=0, C_In=0, D_Sel=00
        apply_cycle("b_sel_w_register", "REQ_ALU_OPERAND_SELECTION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // b_sel_zero: B_Sel=0 selects 0
        // ALU_Op: A_Sel=0, B_Sel=0, B_Inv=0, C_In=0, D_Sel=00
        // DI=0x77, KI=0x00
        // Expected: A=0x77, B=0, Y=0, X=0x77
        apply_cycle("b_sel_zero", "REQ_ALU_OPERAND_SELECTION",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h77, 8'h00, 1'b1);

        // b_inverted: B_Inv=1 inverts B
        // Set W=0x0F first
        apply_cycle("b_inverted_setup", "REQ_ALU_OPERAND_SELECTION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h0F, 8'h00, 1'b1);

        // Now test B_Inv=1: A=DI=0x00, B=W=0x0F, Y=~B=0xF0, X=0xF0
        // ALU_Op: A_Sel=0, B_Sel=1, B_Inv=1, C_In=0, D_Sel=00
        apply_cycle("b_inverted", "REQ_ALU_OPERAND_SELECTION",
            12'b011_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // b_not_inverted: B_Inv=0 does not invert
        // ALU_Op: A_Sel=0, B_Sel=1, B_Inv=0, C_In=0, D_Sel=00
        // Expected: A=0x00, B=W=0x0F, Y=0x0F, X=0x0F
        apply_cycle("b_not_inverted", "REQ_ALU_OPERAND_SELECTION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_ADDITION tests
        // ============================================
        $display("Testing REQ_ALU_ADDITION...");

        // lower_nibble_add: 0x03 + 0x04 = 0x07, no carry
        // ALU_Op: A_Sel=0, B_Sel=1, B_Inv=0, C_In=0, D_Sel=00
        // Set W=0x04 first
        apply_cycle("lower_nibble_add_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h04, 8'h00, 1'b1);
        // DI=0x03, W=0x04, A=0x03, B=0x04, Y=0x04, X=0x07, C3=0, C7=0
        apply_cycle("lower_nibble_add", "REQ_ALU_ADDITION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h03, 8'h00, 1'b1);

        // lower_nibble_carry: 0x08 + 0x09 = 0x11, C3=1
        // Set W=0x09
        apply_cycle("lower_nibble_carry_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h09, 8'h00, 1'b1);
        // DI=0x08, W=0x09, A=0x08, B=0x09, Y=0x09, X=0x11, C3=1, C7=0
        apply_cycle("lower_nibble_carry", "REQ_ALU_ADDITION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h08, 8'h00, 1'b1);

        // upper_nibble_add: 0x30 + 0x40 = 0x70, no carry
        // Set W=0x40
        apply_cycle("upper_nibble_add_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h40, 8'h00, 1'b1);
        // DI=0x30, W=0x40, A=0x30, B=0x40, Y=0x40, X=0x70, C3=0, C7=0
        apply_cycle("upper_nibble_add", "REQ_ALU_ADDITION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h30, 8'h00, 1'b1);

        // upper_nibble_carry: 0x80 + 0x90 = 0x10, C7=1
        // Set W=0x90
        apply_cycle("upper_nibble_carry_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h90, 8'h00, 1'b1);
        // DI=0x80, W=0x90, A=0x80, B=0x90, Y=0x90, X=0x10, C3=0, C7=1
        apply_cycle("upper_nibble_carry", "REQ_ALU_ADDITION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h80, 8'h00, 1'b1);

        // carry_in_set: C_In=1, 0x01 + 0x01 + 1 = 0x03
        // Set W=0x01
        apply_cycle("carry_in_set_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);
        // ALU_Op: A_Sel=0, B_Sel=1, B_Inv=0, C_In=1, D_Sel=00
        // DI=0x01, W=0x01, A=0x01, B=0x01, Y=0x01, X=0x03
        apply_cycle("carry_in_set", "REQ_ALU_ADDITION",
            12'b010_1_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_LOGICAL_OPERATIONS tests
        // ============================================
        $display("Testing REQ_ALU_LOGICAL_OPERATIONS...");

        // not_operation: LU_Op=00, V = ~A
        // ALU_Op: A_Sel=0, D_Sel=01 (logical), LU_Op=00
        // DI=0xA5, A=0xA5, V=~0xA5=0x5A
        apply_cycle("not_operation", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b000_0_0_01_00_000, 1'b0, 1'b1, 8'hA5, 8'h00, 1'b1);

        // or_operation: LU_Op=01, V = A | B
        // Set W=0x0F
        apply_cycle("or_operation_setup", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h0F, 8'h00, 1'b1);
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=01, LU_Op=01
        // DI=0xF0, W=0x0F, A=0xF0, B=0x0F, V=0xF0|0x0F=0xFF
        apply_cycle("or_operation", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_01_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);

        // and_operation: LU_Op=10, V = A & B
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=01, LU_Op=10
        // DI=0xF0, W=0x0F, A=0xF0, B=0x0F, V=0xF0&0x0F=0x00
        apply_cycle("and_operation", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_10_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);

        // xor_operation: LU_Op=11, V = A ^ B
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=01, LU_Op=11
        // DI=0xF0, W=0x0F, A=0xF0, B=0x0F, V=0xF0^0x0F=0xFF
        apply_cycle("xor_operation", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_11_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_SHIFT_ROTATE tests
        // ============================================
        $display("Testing REQ_ALU_SHIFT_ROTATE...");

        // pass_b: S_Sel=00, S = B
        // Set W=0x5A
        apply_cycle("pass_b_setup", "REQ_ALU_SHIFT_ROTATE",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h5A, 8'h00, 1'b1);
        // ALU_Op: B_Sel=1, D_Sel=10 (shift), S_Sel=00
        // B=W=0x5A, S=0x5A
        apply_cycle("pass_b", "REQ_ALU_SHIFT_ROTATE",
            12'b010_0_0_10_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // swap_nibbles: S_Sel=01, S = {A[3:0], A[7:4]}
        // ALU_Op: A_Sel=0, D_Sel=10, S_Sel=01
        // DI=0x3C, A=0x3C, S=0xC3
        apply_cycle("swap_nibbles", "REQ_ALU_SHIFT_ROTATE",
            12'b000_0_0_10_01_000, 1'b0, 1'b1, 8'h3C, 8'h00, 1'b1);

        // shift_right: S_Sel=10, S = {C, B[7:1]}
        // Set C=1 via PSW write, then test shift
        // First set C=1: use WE_PSW with DO[0]=1
        // Set W=0xAA, then use addition to get DO[0]=1
        apply_cycle("shift_right_setup_w", "REQ_ALU_SHIFT_ROTATE",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'hAA, 8'h00, 1'b1);
        // Set C=1 via WE_PSW: ALU_Op with C_Sel=0, WE_PSW=1, D_Sel=00
        // Need DO[0]=1, so use addition: 0x01+0x00=0x01
        apply_cycle("shift_right_setup_c", "REQ_ALU_SHIFT_ROTATE",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h01, 8'h00, 1'b1);
        // Now shift right: S_Sel=10, B_Sel=1, D_Sel=10
        // B=W=0xAA, C=1, S={1, 0xAA[7:1]} = {1, 0x55} = 0xD5
        apply_cycle("shift_right", "REQ_ALU_SHIFT_ROTATE",
            12'b010_0_0_10_10_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // shift_left: S_Sel=11, S = {B[6:0], C}
        // Set C=1 again
        apply_cycle("shift_left_setup_c", "REQ_ALU_SHIFT_ROTATE",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h01, 8'h00, 1'b1);
        // Set W=0x55
        apply_cycle("shift_left_setup_w", "REQ_ALU_SHIFT_ROTATE",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h55, 8'h00, 1'b1);
        // Shift left: S_Sel=11, B_Sel=1, D_Sel=10
        // B=W=0x55, C=1, S={0x55[6:0], 1} = {7'b1010101, 1'b1} = 8'b10101011 = 0xAB
        apply_cycle("shift_left", "REQ_ALU_SHIFT_ROTATE",
            12'b010_0_0_10_11_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_BIT_MANIPULATION tests
        // ============================================
        $display("Testing REQ_ALU_BIT_MANIPULATION...");

        // Test all bit masks and set/clear operations
        // D_Sel=11 for bit manipulation output
        for (int b = 0; b < 8; b++) begin
            // clear_bit: Set=0, Bit=b
            // ALU_Op: A_Sel=0, D_Sel=11, Bit=b, Set=0
            // DI=0xFF, Msk=1<<b, U=DI & ~Msk
            apply_cycle($sformatf("clear_bit%d", b), "REQ_ALU_BIT_MANIPULATION",
                {1'b0, 1'b0, 1'b0, 1'b0, 2'b11, 3'b000} | (b << 0) | (1'b0 << 3),
                1'b0, 1'b1, 8'hFF, 8'h00, 1'b1);

            // set_bit: Set=1, Bit=b
            // ALU_Op: A_Sel=0, D_Sel=11, Bit=b, Set=1
            // DI=0x00, Msk=1<<b, U=DI | Msk
            apply_cycle($sformatf("set_bit%d", b), "REQ_ALU_BIT_MANIPULATION",
                {1'b0, 1'b0, 1'b0, 1'b0, 2'b11, 3'b000} | (b << 0) | (1'b1 << 3),
                1'b0, 1'b1, 8'h00, 8'h00, 1'b1);
        end

        // ============================================
        // REQ_ALU_BIT_TEST tests
        // ============================================
        $display("Testing REQ_ALU_BIT_TEST...");

        // test_set_bit_present: Tst=1, Set=1, test bit that is set
        // ALU_Op: Tst=1, Set=1, Bit=0, D_Sel=00 (don't care for g)
        // DI=0x01, bit0=1, g should be 1
        apply_cycle("test_set_bit_present", "REQ_ALU_BIT_TEST",
            12'b000_1_0_00_00_000 | (1 << 8) | (1 << 3) | (0 << 0),
            1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // test_set_bit_absent: Tst=1, Set=1, test bit that is clear
        // DI=0xFE, bit0=0, g should be 0
        apply_cycle("test_set_bit_absent", "REQ_ALU_BIT_TEST",
            12'b000_1_0_00_00_000 | (1 << 8) | (1 << 3) | (0 << 0),
            1'b0, 1'b1, 8'hFE, 8'h00, 1'b1);

        // test_clear_bit_present: Tst=1, Set=0, test bit that is clear
        // DI=0xFE, bit0=0, g should be 1 (since Set=0 means test for clear)
        apply_cycle("test_clear_bit_present", "REQ_ALU_BIT_TEST",
            12'b000_1_0_00_00_000 | (1 << 8) | (0 << 3) | (0 << 0),
            1'b0, 1'b1, 8'hFE, 8'h00, 1'b1);

        // test_clear_bit_absent: Tst=1, Set=0, test bit that is set
        // DI=0x01, bit0=1, g should be 0
        apply_cycle("test_clear_bit_absent", "REQ_ALU_BIT_TEST",
            12'b000_1_0_00_00_000 | (1 << 8) | (0 << 3) | (0 << 0),
            1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // no_test: Tst=0, g should be 0 regardless
        // ALU_Op: Tst=0, Set=1, Bit=0
        // DI=0x01, g should be 0
        apply_cycle("no_test", "REQ_ALU_BIT_TEST",
            12'b000_0_0_00_00_000 | (0 << 8) | (1 << 3) | (0 << 0),
            1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_OUTPUT_SELECTION tests
        // ============================================
        $display("Testing REQ_ALU_OUTPUT_SELECTION...");

        // reset_active: already tested at beginning

        // output_addition: D_Sel=00 selects X
        // ALU_Op: A_Sel=0, B_Sel=0, D_Sel=00
        // DI=0x42, A=0x42, Y=0, X=0x42
        apply_cycle("output_addition", "REQ_ALU_OUTPUT_SELECTION",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h42, 8'h00, 1'b1);

        // output_logical: D_Sel=01 selects V
        // ALU_Op: A_Sel=0, D_Sel=01, LU_Op=00 (NOT)
        // DI=0xA5, A=0xA5, V=~0xA5=0x5A
        apply_cycle("output_logical", "REQ_ALU_OUTPUT_SELECTION",
            12'b000_0_0_01_00_000, 1'b0, 1'b1, 8'hA5, 8'h00, 1'b1);

        // output_shift: D_Sel=10 selects S
        // ALU_Op: B_Sel=1, D_Sel=10, S_Sel=00 (pass B)
        // W=0x33 from earlier? Let's set W explicitly
        apply_cycle("output_shift_setup", "REQ_ALU_OUTPUT_SELECTION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h33, 8'h00, 1'b1);
        apply_cycle("output_shift", "REQ_ALU_OUTPUT_SELECTION",
            12'b010_0_0_10_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // output_bit_manip: D_Sel=11 selects U
        // ALU_Op: A_Sel=0, D_Sel=11, Set=1, Bit=0
        // DI=0x00, U=0x01
        apply_cycle("output_bit_manip", "REQ_ALU_OUTPUT_SELECTION",
            12'b000_0_0_11_00_000 | (1 << 3) | (0 << 0),
            1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_W_REGISTER_UPDATE tests
        // ============================================
        $display("Testing REQ_ALU_W_REGISTER_UPDATE...");

        // reset_active: already tested

        // write_enabled: WE_W=1, CE=1, W updated to DO
        // Set DO to 0x55 via addition
        apply_cycle("write_enabled_setup", "REQ_ALU_W_REGISTER_UPDATE",
            12'b100_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h55, 1'b1);
        // Now WE_W=1, D_Sel=00, A_Sel=1, KI=0xAA
        // DO=0xAA, W should become 0xAA
        apply_cycle("write_enabled", "REQ_ALU_W_REGISTER_UPDATE",
            12'b101_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'hAA, 1'b1);

        // write_disabled: WE_W=0, CE=1, W retains value
        // DO changes to 0x55, but W should stay 0xAA
        apply_cycle("write_disabled", "REQ_ALU_W_REGISTER_UPDATE",
            12'b100_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h55, 1'b1);

        // clock_disabled: CE=0, W retains value even if WE_W=1
        // DO changes to 0x33, W should stay 0xAA
        apply_cycle("clock_disabled", "REQ_ALU_W_REGISTER_UPDATE",
            12'b101_0_0_00_00_000, 1'b0, 1'b0, 8'h00, 8'h33, 1'b1);

        // ============================================
        // REQ_ALU_ZERO_FLAG tests
        // ============================================
        $display("Testing REQ_ALU_ZERO_FLAG...");

        // reset_active: already tested

        // zero_test_zero_result: Z_Sel=1, DO=0x00, Z should be 1
        // ALU_Op: A_Sel=0, B_Sel=0, D_Sel=00, Z_Sel=1
        // DI=0x00, KI=0x00, DO=0x00, Z_Tst=1, Z=1
        apply_cycle("zero_test_zero_result", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000 | (1 << 5),
            1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // zero_test_nonzero_result: Z_Sel=1, DO=0x01, Z should be 0
        apply_cycle("zero_test_nonzero_result", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000 | (1 << 5),
            1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // psw_write_enabled: Z_Sel=0, WE_PSW=1, Z=DO[2]
        // Set DO=0x04 (bit2=1), Z should be 1
        apply_cycle("psw_write_enabled_z", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h04, 8'h00, 1'b1);

        // psw_write_disabled: Z_Sel=0, WE_PSW=0, Z retains
        // Change DO to 0x00, Z should stay 1
        apply_cycle("psw_write_disabled_z", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // clock_disabled: CE=0, Z retains even with Z_Sel=1
        // DO=0x00, Z_Tst=1, but CE=0 so Z stays 1
        apply_cycle("clock_disabled_z", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000 | (1 << 5),
            1'b0, 1'b0, 8'h00, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_DIGIT_CARRY_FLAG tests
        // ============================================
        $display("Testing REQ_ALU_DIGIT_CARRY_FLAG...");

        // reset_active: already tested

        // digit_carry_selected: DC_Sel=1 (ALU_Op[5] & ALU_Op[4]), DC=C3
        // Need an addition that produces C3=1
        // Set W=0x09
        apply_cycle("digit_carry_selected_setup", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h09, 8'h00, 1'b1);
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=00, ALU_Op[5]=1, ALU_Op[4]=1
        // DI=0x08, W=0x09, A=0x08, B=0x09, Y=0x09, X=0x11, C3=1
        apply_cycle("digit_carry_selected", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b010_0_0_00_00_000 | (1 << 5) | (1 << 4),
            1'b0, 1'b1, 8'h08, 8'h00, 1'b1);

        // psw_write_enabled: DC_Sel=0, WE_PSW=1, DC=DO[1]
        // Set DO=0x02 (bit1=1), DC should be 1
        apply_cycle("psw_write_enabled_dc", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h02, 8'h00, 1'b1);

        // psw_write_disabled: DC_Sel=0, WE_PSW=0, DC retains
        // Change DO to 0x00, DC should stay 1
        apply_cycle("psw_write_disabled_dc", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // clock_disabled: CE=0, DC retains
        apply_cycle("clock_disabled_dc", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b010_0_0_00_00_000 | (1 << 5) | (1 << 4),
            1'b0, 1'b0, 8'h08, 8'h00, 1'b1);

        // ============================================
        // REQ_ALU_CARRY_FLAG tests
        // ============================================
        $display("Testing REQ_ALU_CARRY_FLAG...");

        // reset_active: already tested

        // carry_from_addition: C_Sel=1, D_Sel=00, C=C7
        // Need addition with C7=1: 0x80 + 0x90 = 0x10, C7=1
        // Set W=0x90
        apply_cycle("carry_from_addition_setup", "REQ_ALU_CARRY_FLAG",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h90, 8'h00, 1'b1);
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=00, C_Sel=1 (ALU_Op[5]=1)
        // DI=0x80, W=0x90, A=0x80, B=0x90, Y=0x90, X=0x10, C7=1
        apply_cycle("carry_from_addition", "REQ_ALU_CARRY_FLAG",
            12'b010_0_0_00_00_000 | (1 << 5),
            1'b0, 1'b1, 8'h80, 8'h00, 1'b1);

        // psw_write_enabled: C_Sel=0, WE_PSW=1, C=DO[0]
        // Set DO=0x01 (bit0=1), C should be 1
        apply_cycle("psw_write_enabled_c", "REQ_ALU_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h01, 8'h00, 1'b1);

        // psw_write_disabled: C_Sel=0, WE_PSW=0, C retains
        // Change DO to 0x00, C should stay 1
        apply_cycle("psw_write_disabled_c", "REQ_ALU_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // clock_disabled: CE=0, C retains
        apply_cycle("clock_disabled_c", "REQ_ALU_CARRY_FLAG",
            12'b010_0_0_00_00_000 | (1 << 5),
            1'b0, 1'b0, 8'h80, 8'h00, 1'b1);

        // carry_from_shift_right: C_Sel=1, D_Sel=10, S_Dir=0, C=A[0]
        // Set W=0x55, then shift right
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=10, S_Sel=10, C_Sel=1, S_Dir=0
        // DI=0xAA (A=0xAA), A[0]=0, C should be 0
        apply_cycle("carry_from_shift_right_setup_w", "REQ_ALU_CARRY_FLAG",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h55, 8'h00, 1'b1);
        apply_cycle("carry_from_shift_right", "REQ_ALU_CARRY_FLAG",
            12'b010_0_0_10_10_000 | (1 << 5) | (0 << 4),
            1'b0, 1'b1, 8'hAA, 8'h00, 1'b1);

        // carry_from_shift_left: C_Sel=1, D_Sel=10, S_Dir=1, C=A[7]
        // ALU_Op: A_Sel=0, B_Sel=1, D_Sel=10, S_Sel=11, C_Sel=1, S_Dir=1
        // DI=0x80 (A=0x80), A[7]=1, C should be 1
        apply_cycle("carry_from_shift_left_setup_w", "REQ_ALU_CARRY_FLAG",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h55, 8'h00, 1'b1);
        apply_cycle("carry_from_shift_left", "REQ_ALU_CARRY_FLAG",
            12'b010_0_0_10_11_000 | (1 << 5) | (1 << 4),
            1'b0, 1'b1, 8'h80, 8'h00, 1'b1);

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Testing corner cases...");

        // Test W register update with CE=0 after reset
        apply_reset();
        // Set W to non-zero via WE_W
        apply_cycle("corner_w_ce0", "REQ_ALU_W_REGISTER_UPDATE",
            12'b101_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'hFF, 1'b1);
        // Now CE=0, WE_W=1, DO changes but W should stay 0xFF
        apply_cycle("corner_w_ce0_retain", "REQ_ALU_W_REGISTER_UPDATE",
            12'b101_0_0_00_00_000, 1'b0, 1'b0, 8'h00, 8'h00, 1'b1);

        // Test all flags with CE=0 retain
        apply_reset();
        // Set all flags to 1 via PSW writes
        // Z=1: DO[2]=1
        apply_cycle("corner_flags_set_z", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h04, 8'h00, 1'b1);
        // DC=1: DO[1]=1
        apply_cycle("corner_flags_set_dc", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h02, 8'h00, 1'b1);
        // C=1: DO[0]=1
        apply_cycle("corner_flags_set_c", "REQ_ALU_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h01, 8'h00, 1'b1);
        // Now CE=0, change DO, flags should retain
        apply_cycle("corner_flags_retain", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b0, 8'h00, 8'h00, 1'b1);

        // Test Z_Tst with various DO values
        apply_reset();
        // DO=0x00, Z_Tst=1
        apply_cycle("z_tst_zero", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);
        // DO=0x01, Z_Tst=0
        apply_cycle("z_tst_nonzero", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);
        // DO=0xFF, Z_Tst=0
        apply_cycle("z_tst_ff", "REQ_ALU_ZERO_FLAG",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'hFF, 8'h00, 1'b1);

        // Test addition with all combinations of C_In
        apply_reset();
        // Set W=0x01
        apply_cycle("add_cin_setup", "REQ_ALU_ADDITION",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);
        // C_In=0: 0x01+0x01=0x02
        apply_cycle("add_cin0", "REQ_ALU_ADDITION",
            12'b010_0_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);
        // C_In=1: 0x01+0x01+1=0x03
        apply_cycle("add_cin1", "REQ_ALU_ADDITION",
            12'b010_1_0_00_00_000, 1'b0, 1'b1, 8'h01, 8'h00, 1'b1);

        // Test logical operations with various operands
        apply_reset();
        // Set W=0x0F
        apply_cycle("logical_setup", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h0F, 8'h00, 1'b1);
        // AND: 0xF0 & 0x0F = 0x00
        apply_cycle("logical_and", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_10_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);
        // OR: 0xF0 | 0x0F = 0xFF
        apply_cycle("logical_or", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_01_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);
        // XOR: 0xF0 ^ 0x0F = 0xFF
        apply_cycle("logical_xor", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b010_0_0_01_11_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);
        // NOT: ~0xF0 = 0x0F
        apply_cycle("logical_not", "REQ_ALU_LOGICAL_OPERATIONS",
            12'b000_0_0_01_00_000, 1'b0, 1'b1, 8'hF0, 8'h00, 1'b1);

        // Test shift with carry feedback
        apply_reset();
        // Set C=1 via PSW
        apply_cycle("shift_carry_setup", "REQ_ALU_CARRY_FLAG",
            12'b000_0_0_00_00_000, 1'b1, 1'b1, 8'h01, 8'h00, 1'b1);
        // Set W=0x00
        apply_cycle("shift_carry_w", "REQ_ALU_SHIFT_ROTATE",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);
        // Shift right: S={C, B[7:1]} = {1, 0x00} = 0x80
        apply_cycle("shift_right_carry", "REQ_ALU_SHIFT_ROTATE",
            12'b010_0_0_10_10_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);
        // Shift left: S={B[6:0], C} = {0x00, 1} = 0x01
        apply_cycle("shift_left_carry", "REQ_ALU_SHIFT_ROTATE",
            12'b010_0_0_10_11_000, 1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        // Test bit manipulation with all bits
        for (int b = 0; b < 8; b++) begin
            // Test mask generation
            apply_reset();
            // Set bit: DI=0x00, Set=1, Bit=b, U should have only bit b set
            apply_cycle($sformatf("bit_manip_set_%d", b), "REQ_ALU_BIT_MANIPULATION",
                {1'b0, 1'b0, 1'b0, 1'b0, 2'b11, 3'b000} | (b << 0) | (1'b1 << 3),
                1'b0, 1'b1, 8'h00, 8'h00, 1'b1);
            // Clear bit: DI=0xFF, Set=0, Bit=b, U should have only bit b clear
            apply_cycle($sformatf("bit_manip_clear_%d", b), "REQ_ALU_BIT_MANIPULATION",
                {1'b0, 1'b0, 1'b0, 1'b0, 2'b11, 3'b000} | (b << 0) | (1'b0 << 3),
                1'b0, 1'b1, 8'hFF, 8'h00, 1'b1);
        end

        // Test g output with Tst=0 always 0
        apply_reset();
        apply_cycle("g_tst0", "REQ_ALU_BIT_TEST",
            12'b000_0_0_00_00_000, 1'b0, 1'b1, 8'hFF, 8'h00, 1'b1);

        // Test DC_Sel requires both ALU_Op[5] and ALU_Op[4]
        apply_reset();
        // Set W=0x09
        apply_cycle("dc_sel_setup", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b000_1_0_00_00_000, 1'b0, 1'b1, 8'h09, 8'h00, 1'b1);
        // ALU_Op[5]=1, ALU_Op[4]=0: DC_Sel=0, so DC should not update from C3
        // Use WE_PSW=0, so DC retains 0
        apply_cycle("dc_sel_partial", "REQ_ALU_DIGIT_CARRY_FLAG",
            12'b010_0_0_00_00_000 | (1 << 5) | (0 << 4),
            1'b0, 1'b1, 8'h08, 8'h00, 1'b1);

        // Test C_Sel with non-addition, non-shift modes (should be 0)
        apply_reset();
        // D_Sel=01 (logical), C_Sel=1, C should be 0
        apply_cycle("c_sel_logical", "REQ_ALU_CARRY_FLAG",
            12'b000_0_0_01_00_000 | (1 << 5),
            1'b0, 1'b1, 8'h00, 8'h00, 1'b1);

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
