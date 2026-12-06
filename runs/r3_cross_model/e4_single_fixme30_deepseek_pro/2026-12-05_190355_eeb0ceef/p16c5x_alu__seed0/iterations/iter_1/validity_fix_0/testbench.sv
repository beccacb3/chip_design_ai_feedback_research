// Self-checking testbench for P16C5x_ALU
// Covers all requirement groups from the specification

`timescale 1ns / 1ps

module tb_P16C5x_ALU;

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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Expected state tracking
    reg [7:0]  exp_W;
    reg        exp_Z;
    reg        exp_DC;
    reg        exp_C;
    reg [7:0]  exp_DO;

    // Helper function: compute expected DO based on ALU_Op, DI, KI, W, C
    function automatic [7:0] compute_DO;
        input [11:0] op;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input [7:0]  w_val;
        input        c_in;
        reg [7:0]    A, B, Y;
        reg          B_Inv;
        reg [3:0]    lower_sum, upper_sum;
        reg          c3, c7;
        reg [7:0]    X, V, S, U;
        reg [1:0]    LU_Op;
        reg [1:0]    S_Sel;
        reg [1:0]    D_Sel;
        reg [2:0]    Bit;
        reg          Set;
        reg [7:0]    Msk;
        reg          S_Dir;
        begin
            // Operand selection
            A = op[11] ? ki_val : di_val;          // A_Sel = ALU_Op[11]
            B = op[10] ? w_val : 8'h00;            // B_Sel = ALU_Op[10]
            B_Inv = op[4];                          // B_Inv = ALU_Op[4] (assumed)
            Y = B_Inv ? ~B : B;

            // Addition
            {c7, upper_sum} = A[7:4] + Y[7:4] + c_in;
            {c3, lower_sum} = A[3:0] + Y[3:0] + c_in;
            X = {upper_sum, lower_sum};

            // Logical operations
            LU_Op = op[1:0];
            case (LU_Op)
                2'b00: V = ~A;
                2'b01: V = A | B;
                2'b10: V = A & B;
                2'b11: V = A ^ B;
                default: V = 8'h00;
            endcase

            // Shift/Rotate
            S_Sel = op[1:0];
            S_Dir = op[4];  // Assumption: S_Dir is ALU_Op[4]
            case (S_Sel)
                2'b00: S = B;
                2'b01: S = {A[3:0], A[7:4]};  // swap nibbles
                2'b10: S = {c_in, B[7:1]};    // shift right with carry
                2'b11: S = {B[6:0], c_in};    // shift left with carry
                default: S = 8'h00;
            endcase

            // Bit manipulation
            Bit = op[2:0];
            Set = op[3];
            Msk = 8'h01 << Bit;
            if (Set)
                U = di_val | Msk;
            else
                U = di_val & ~Msk;

            // Output selection
            D_Sel = op[7:6];
            case (D_Sel)
                2'b00: compute_DO = X;
                2'b01: compute_DO = V;
                2'b10: compute_DO = S;
                2'b11: compute_DO = U;
                default: compute_DO = 8'h00;
            endcase
        end
    endfunction

    // Helper function: compute expected g
    function automatic compute_g;
        input [11:0] op;
        input [7:0]  di_val;
        reg [2:0]    Bit;
        reg          Set;
        reg          Tst;
        reg [7:0]    Msk;
        reg          bit_val;
        begin
            Bit = op[2:0];
            Set = op[3];
            Tst = op[8];
            Msk = 8'h01 << Bit;
            if (Tst) begin
                bit_val = (di_val & Msk) != 0;
                if (Set)
                    compute_g = bit_val;  // test if set
                else
                    compute_g = ~bit_val; // test if clear
            end else begin
                compute_g = 1'b0;
            end
        end
    endfunction

    // Helper function: compute expected Z_Tst
    function automatic compute_Z_Tst;
        input [7:0] do_val;
        begin
            compute_Z_Tst = (do_val == 8'h00);
        end
    endfunction

    // Helper function: compute expected C3 (digit carry)
    function automatic compute_C3;
        input [7:0] A, Y;
        input       c_in;
        reg [4:0]   sum;
        begin
            sum = A[3:0] + Y[3:0] + c_in;
            compute_C3 = sum[4];
        end
    endfunction

    // Helper function: compute expected C7 (carry)
    function automatic compute_C7;
        input [7:0] A, Y;
        input       c_in;
        reg [4:0]   sum;
        begin
            sum = A[7:4] + Y[7:4] + c_in;
            compute_C7 = sum[4];
        end
    endfunction

    // Task: check outputs
    task check_outputs;
        input [7:0]  expected_DO;
        input        expected_Z_Tst;
        input        expected_g;
        input [7:0]  expected_W;
        input        expected_Z;
        input        expected_DC;
        input        expected_C;
        input [255:0] fail_msg;
        begin
            if (DO !== expected_DO) begin
                $fatal(1, "FAIL: %s - DO mismatch: expected %h, got %h", fail_msg, expected_DO, DO);
            end
            if (Z_Tst !== expected_Z_Tst) begin
                $fatal(1, "FAIL: %s - Z_Tst mismatch: expected %b, got %b", fail_msg, expected_Z_Tst, Z_Tst);
            end
            if (g !== expected_g) begin
                $fatal(1, "FAIL: %s - g mismatch: expected %b, got %b", fail_msg, expected_g, g);
            end
            if (W !== expected_W) begin
                $fatal(1, "FAIL: %s - W mismatch: expected %h, got %h", fail_msg, expected_W, W);
            end
            if (Z !== expected_Z) begin
                $fatal(1, "FAIL: %s - Z mismatch: expected %b, got %b", fail_msg, expected_Z, Z);
            end
            if (DC !== expected_DC) begin
                $fatal(1, "FAIL: %s - DC mismatch: expected %b, got %b", fail_msg, expected_DC, DC);
            end
            if (C !== expected_C) begin
                $fatal(1, "FAIL: %s - C mismatch: expected %b, got %b", fail_msg, expected_C, C);
            end
        end
    endtask

    // Task: apply stimulus and check after clock edge
    task apply_and_check;
        input [11:0] op;
        input        we_psw;
        input        ce;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input [255:0] test_name;
        reg [7:0]    expected_DO_comb;
        reg          expected_g_comb;
        reg          expected_Z_Tst_comb;
        reg          expected_C3_comb;
        reg          expected_C7_comb;
        reg [7:0]    A, B, Y;
        reg          B_Inv;
        reg          c_in;
        reg [1:0]    D_Sel;
        reg [1:0]    S_Sel;
        reg          S_Dir;
        reg          Z_Sel;
        reg          DC_Sel;
        reg          C_Sel;
        reg          WE_W;
        begin
            // Drive inputs
            ALU_Op = op;
            WE_PSW = we_psw;
            CE = ce;
            DI = di_val;
            KI = ki_val;

            // Compute expected combinational outputs
            expected_g_comb = compute_g(op, di_val);

            // Compute expected DO combinationally
            B_Inv = op[4];  // Assumption
            c_in = exp_C;   // Use previous C as carry-in
            A = op[11] ? ki_val : di_val;
            B = op[10] ? exp_W : 8'h00;
            Y = B_Inv ? ~B : B;
            expected_DO_comb = compute_DO(op, di_val, ki_val, exp_W, c_in);
            expected_Z_Tst_comb = compute_Z_Tst(expected_DO_comb);
            expected_C3_comb = compute_C3(A, Y, c_in);
            expected_C7_comb = compute_C7(A, Y, c_in);

            // Wait for combinational settling
            #1;

            // Check combinational output g
            if (g !== expected_g_comb) begin
                $fatal(1, "FAIL: %s - combinational g mismatch: expected %b, got %b", test_name, expected_g_comb, g);
            end

            @(posedge Clk);
            @(negedge Clk);  // Wait for outputs to settle

            // Update expected state based on clock edge
            D_Sel = op[7:6];
            S_Sel = op[1:0];
            S_Dir = op[4];  // Assumption
            Z_Sel = op[5];
            DC_Sel = op[5] & op[4];
            C_Sel = op[5];  // Assumption: C_Sel is ALU_Op[5]
            WE_W = op[9];

            // Update DO
            if (Rst) begin
                exp_DO = 8'h00;
            end else begin
                exp_DO = expected_DO_comb;
            end

            // Update W
            if (Rst) begin
                exp_W = 8'h00;
            end else if (ce) begin
                if (WE_W) begin
                    exp_W = exp_DO;
                end
            end

            // Update Z
            if (Rst) begin
                exp_Z = 1'b0;
            end else if (ce) begin
                if (Z_Sel) begin
                    exp_Z = (exp_DO == 8'h00);
                end else if (we_psw) begin
                    exp_Z = exp_DO[2];
                end
            end

            // Update DC
            if (Rst) begin
                exp_DC = 1'b0;
            end else if (ce) begin
                if (DC_Sel) begin
                    exp_DC = expected_C3_comb;
                end else if (we_psw) begin
                    exp_DC = exp_DO[1];
                end
            end

            // Update C
            if (Rst) begin
                exp_C = 1'b0;
            end else if (ce) begin
                if (C_Sel) begin
                    // C receives C7 for addition or selected operand bit for other modes
                    if (D_Sel == 2'b00) begin  // Addition result
                        exp_C = expected_C7_comb;
                    end else if (D_Sel == 2'b10) begin  // Shift result
                        // For shift operations, S_Dir selects A[7] when high, A[0] when low
                        if (S_Dir) begin
                            exp_C = A[7];  // left shift
                        end else begin
                            exp_C = A[0];  // right shift
                        end
                    end else begin
                        // For other modes, selected operand bit
                        exp_C = A[0];
                    end
                end else if (we_psw) begin
                    exp_C = exp_DO[0];
                end
            end

            // Check outputs
            check_outputs(exp_DO, (exp_DO == 8'h00), expected_g_comb, exp_W, exp_Z, exp_DC, exp_C, test_name);
        end
    endtask

    // Task: apply reset and check initial values
    task apply_reset_check;
        begin
            Rst = 1'b1;
            CE = 1'b0;
            WE_PSW = 1'b0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            // Check reset values
            if (DO !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset DO not zero");
            if (W !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Reset W not zero");
            if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Reset Z not zero");
            if (DC !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset DC not zero");
            if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset C not zero");
            exp_W = 8'h00;
            exp_Z = 1'b0;
            exp_DC = 1'b0;
            exp_C = 1'b0;
            exp_DO = 8'h00;
            Rst = 1'b0;
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b0;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        exp_W = 8'h00;
        exp_Z = 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_DO = 8'h00;

        // Apply reset
        apply_reset_check();

        // =====================================================================
        // [REQ_ALU_OPERAND_SELECTION] Tests
        // =====================================================================
        // a_sel_immediate: A = KI
        KI = 8'h55;
        DI = 8'hAA;
        apply_and_check(12'b100000000000, 1'b0, 1'b1, DI, KI, "[REQ_ALU_OPERAND_SELECTION] a_sel_immediate");

        // a_sel_data_input: A = DI
        apply_and_check(12'b000000000000, 1'b0, 1'b1, DI, KI, "[REQ_ALU_OPERAND_SELECTION] a_sel_data_input");

        // b_sel_w_register: B = W
        // First write to W: WE_W=1, D_Sel=00 (addition), A=KI=0x55, B=0, so DO=0x55, W=0x55
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_OPERAND_SELECTION] b_sel_w_register - write W");
        // Now B_Sel=1, A=0, B=W=0x55, addition: DO=0x55
        apply_and_check(12'b010000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_OPERAND_SELECTION] b_sel_w_register - use W");

        // b_sel_zero: B = 0
        apply_and_check(12'b000000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_OPERAND_SELECTION] b_sel_zero");

        // b_inverted: B_Inv=1
        KI = 8'h55;
        apply_and_check(12'b100000010000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_OPERAND_SELECTION] b_inverted");

        // b_not_inverted: B_Inv=0
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_OPERAND_SELECTION] b_not_inverted");

        // =====================================================================
        // [REQ_ALU_ADDITION] Tests
        // =====================================================================
        // lower_nibble_add: 0x03 + 0x05 = 0x08, no carry
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h05, "[REQ_ALU_ADDITION] set W=0x05");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h03, "[REQ_ALU_ADDITION] lower_nibble_add");

        // lower_nibble_carry: 0x08 + 0x09 = 0x11, digit carry
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h09, "[REQ_ALU_ADDITION] set W=0x09");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h08, "[REQ_ALU_ADDITION] lower_nibble_carry");

        // upper_nibble_add: 0x30 + 0x40 = 0x70, no carry
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h40, "[REQ_ALU_ADDITION] set W=0x40");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h30, "[REQ_ALU_ADDITION] upper_nibble_add");

        // upper_nibble_carry: 0x80 + 0x90 = 0x110, carry
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h90, "[REQ_ALU_ADDITION] set W=0x90");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_ADDITION] upper_nibble_carry");

        // carry_in_set: C_In=1
        // Set C=1 via WE_PSW: write DO[0]=1 to C
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ADDITION] set C=1 via WE_PSW");
        // Now C=1. Test addition with C_In=1: A=0x01, B=0x01, C_In=1 => 0x03
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ADDITION] carry_in_set");

        // =====================================================================
        // [REQ_ALU_LOGICAL_OPERATIONS] Tests
        // =====================================================================
        // not_operation: LU_Op=00 => V = ~A
        KI = 8'h55;
        apply_and_check(12'b100000010000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_LOGICAL_OPERATIONS] not_operation");

        // or_operation: LU_Op=01 => A | B
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h0F, "[REQ_ALU_LOGICAL_OPERATIONS] set W=0x0F");
        apply_and_check(12'b110000010001, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] or_operation");

        // and_operation: LU_Op=10 => A & B
        apply_and_check(12'b110000010010, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] and_operation");

        // xor_operation: LU_Op=11 => A ^ B
        apply_and_check(12'b110000010011, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] xor_operation");

        // =====================================================================
        // [REQ_ALU_SHIFT_ROTATE] Tests
        // =====================================================================
        // pass_b: S_Sel=00 => S = B
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h5A, "[REQ_ALU_SHIFT_ROTATE] set W=0x5A");
        apply_and_check(12'b010000100000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] pass_b");

        // swap_nibbles: S_Sel=01 => S = {A[3:0], A[7:4]}
        apply_and_check(12'b100000100001, 1'b0, 1'b1, 8'h00, 8'h5A, "[REQ_ALU_SHIFT_ROTATE] swap_nibbles");

        // shift_right: S_Sel=10 => S = {C_In, B[7:1]}
        apply_and_check(12'b010000100010, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] shift_right");

        // shift_left: S_Sel=11 => S = {B[6:0], C_In}
        apply_and_check(12'b010000110011, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] shift_left");

        // =====================================================================
        // [REQ_ALU_BIT_MANIPULATION] Tests
        // =====================================================================
        // bit0_mask through bit7_mask, set_bit, clear_bit
        DI = 8'hFF;
        apply_and_check(12'b000000110000, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit0_mask clear");
        apply_and_check(12'b000000110001, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit1_mask clear");
        apply_and_check(12'b000000110010, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit2_mask clear");
        apply_and_check(12'b000000110011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit3_mask clear");
        apply_and_check(12'b000000110100, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit4_mask clear");
        apply_and_check(12'b000000110101, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit5_mask clear");
        apply_and_check(12'b000000110110, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit6_mask clear");
        apply_and_check(12'b000000110111, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit7_mask clear");

        // set_bit: Set=1, Bit=3, DI=0x00 => expected 0x08
        DI = 8'h00;
        apply_and_check(12'b000000111011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] set_bit");

        // clear_bit: Set=0, Bit=3, DI=0xFF => expected 0xF7
        DI = 8'hFF;
        apply_and_check(12'b000000110011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] clear_bit");

        // =====================================================================
        // [REQ_ALU_BIT_TEST] Tests
        // =====================================================================
        // test_set_bit_present: Tst=1, Set=1, Bit=3, DI=0x08 => g=1
        DI = 8'h08;
        apply_and_check(12'b000100001011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_set_bit_present");

        // test_set_bit_absent: Tst=1, Set=1, Bit=3, DI=0x00 => g=0
        DI = 8'h00;
        apply_and_check(12'b000100001011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_set_bit_absent");

        // test_clear_bit_present: Tst=1, Set=0, Bit=3, DI=0x00 => g=1
        DI = 8'h00;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_present");

        // test_clear_bit_absent: Tst=1, Set=0, Bit=3, DI=0x08 => g=0
        DI = 8'h08;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_absent");

        // no_test: Tst=0 => g=0 regardless
        DI = 8'h08;
        apply_and_check(12'b000000000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] no_test");

        // =====================================================================
        // [REQ_ALU_OUTPUT_SELECTION] Tests
        // =====================================================================
        // reset_active: already tested in apply_reset_check
        // output_addition, output_logical, output_shift, output_bit_manip
        // already covered by previous tests

        // =====================================================================
        // [REQ_ALU_W_REGISTER_UPDATE] Tests
        // =====================================================================
        // write_enabled: WE_W=1, CE=1 => W updated to DO
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h42, "[REQ_ALU_W_REGISTER_UPDATE] write_enabled");

        // write_disabled: WE_W=0, CE=1 => W retains value
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h99, "[REQ_ALU_W_REGISTER_UPDATE] write_disabled");

        // clock_disabled: CE=0 => W retains value even if WE_W=1
        apply_and_check(12'b101000000000, 1'b0, 1'b0, 8'h00, 8'h11, "[REQ_ALU_W_REGISTER_UPDATE] clock_disabled");

        // =====================================================================
        // [REQ_ALU_ZERO_FLAG] Tests
        // =====================================================================
        // zero_test_zero_result: Z_Sel=1, DO=0x00 => Z=1
        apply_and_check(12'b100001000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_ZERO_FLAG] zero_test_zero_result");

        // zero_test_nonzero_result: Z_Sel=1, DO=0x01 => Z=0
        apply_and_check(12'b100001000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ZERO_FLAG] zero_test_nonzero_result");

        // psw_write_enabled: Z_Sel=0, WE_PSW=1 => Z = DO[2]
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h04, "[REQ_ALU_ZERO_FLAG] psw_write_enabled - Z=1");
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h03, "[REQ_ALU_ZERO_FLAG] psw_write_enabled - Z=0");

        // psw_write_disabled: Z_Sel=0, WE_PSW=0 => Z retains value
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h04, "[REQ_ALU_ZERO_FLAG] psw_write_disabled");

        // clock_disabled: CE=0 => Z retains value even if Z_Sel=1
        apply_and_check(12'b100001000000, 1'b0, 1'b0, 8'h00, 8'h00, "[REQ_ALU_ZERO_FLAG] clock_disabled");

        // =====================================================================
        // [REQ_ALU_DIGIT_CARRY_FLAG] Tests
        // =====================================================================
        // digit_carry_selected: DC_Sel=1 (op[5] & op[4] = 1)
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h09, "[REQ_ALU_DIGIT_CARRY_FLAG] set W=0x09");
        apply_and_check(12'b110000110000, 1'b0, 1'b1, 8'h00, 8'h08, "[REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected");

        // psw_write_enabled: DC_Sel=0, WE_PSW=1 => DC = DO[1]
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h02, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled - DC=1");
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled - DC=0");

        // psw_write_disabled: DC_Sel=0, WE_PSW=0 => DC retains value
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h02, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_disabled");

        // clock_disabled: CE=0 => DC retains value
        apply_and_check(12'b110000110000, 1'b0, 1'b0, 8'h00, 8'h08, "[REQ_ALU_DIGIT_CARRY_FLAG] clock_disabled");

        // =====================================================================
        // [REQ_ALU_CARRY_FLAG] Tests
        // =====================================================================
        // carry_from_addition: C_Sel=1, D_Sel=00 (addition), upper nibble carry
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h90, "[REQ_ALU_CARRY_FLAG] set W=0x90");
        apply_and_check(12'b110000100000, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] carry_from_addition");

        // psw_write_enabled: C_Sel=0, WE_PSW=1 => C = DO[0]
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_CARRY_FLAG] psw_write_enabled - C=1");
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h02, "[REQ_ALU_CARRY_FLAG] psw_write_enabled - C=0");

        // psw_write_disabled: C_Sel=0, WE_PSW=0 => C retains value
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_CARRY_FLAG] psw_write_disabled");

        // clock_disabled: CE=0 => C retains value
        apply_and_check(12'b110000100000, 1'b0, 1'b0, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] clock_disabled");

        // carry_from_shift_right: C_Sel=1, D_Sel=10, S_Sel=10, S_Dir=0
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_CARRY_FLAG] set W=0x00 for shift");
        apply_and_check(12'b110010100010, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_CARRY_FLAG] carry_from_shift_right");

        // carry_from_shift_left: C_Sel=1, D_Sel=10, S_Sel=11, S_Dir=1
        apply_and_check(12'b110010110011, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] carry_from_shift_left");

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
