`timescale 1ns/1ps

module tb_P16C5x_ALU;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst, g;
logic [7:0] W;
logic Z, DC, C;

// Testbench signals
logic [7:0] exp_DO, exp_W;
logic exp_Z, exp_DC, exp_C;
logic [7:0] A, B, Y, X, V, S, U;
logic C3, C7;
logic [7:0] Msk;
logic [2:0] Bit;
logic Set, Tst;
logic [1:0] LU_Op, S_Sel, D_Sel;
logic WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir;
logic [7:0] w_expected, z_expected, dc_expected, c_expected;

// DUT instantiation
P16C5x_ALU dut (
    .Rst(Rst),
    .Clk(Clk),
    .CE(CE),
    .ALU_Op(ALU_Op),
    .WE_PSW(WE_PSW),
    .DI(DI),
    .KI(KI),
    .DO(DO),
    .Z_Tst(Z_Tst),
    .g(g),
    .W(W),
    .Z(Z),
    .DC(DC),
    .C(C)
);

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// Helper task to apply stimulus and check
task apply_and_check(
    input [11:0] op,
    input we_psw,
    input [7:0] di,
    input [7:0] ki,
    input ce,
    input rst,
    input [7:0] expected_DO,
    input [7:0] expected_W,
    input expected_Z,
    input expected_DC,
    input expected_C,
    input [7:0] tag
);
begin
    @(negedge Clk);
    ALU_Op = op;
    WE_PSW = we_psw;
    DI = di;
    KI = ki;
    CE = ce;
    Rst = rst;
    @(posedge Clk);
    @(negedge Clk);
    
    if (DO !== expected_DO) $fatal(1, "FAIL [%0d]: DO mismatch, expected %h got %h", tag, expected_DO, DO);
    if (W !== expected_W) $fatal(1, "FAIL [%0d]: W mismatch, expected %h got %h", tag, expected_W, W);
    if (Z !== expected_Z) $fatal(1, "FAIL [%0d]: Z mismatch, expected %b got %b", tag, expected_Z, Z);
    if (DC !== expected_DC) $fatal(1, "FAIL [%0d]: DC mismatch, expected %b got %b", tag, expected_DC, DC);
    if (C !== expected_C) $fatal(1, "FAIL [%0d]: C mismatch, expected %b got %b", tag, expected_C, C);
end
endtask

// Helper to compute expected values
task compute_expected(
    input [11:0] op,
    input [7:0] di,
    input [7:0] ki,
    input [7:0] w_in,
    input c_in,
    output [7:0] exp_DO,
    output [7:0] exp_W,
    output exp_Z,
    output exp_DC,
    output exp_C
);
begin
    // Decode control signals
    Bit = op[2:0];
    Set = op[3];
    LU_Op = op[1:0];
    S_Sel = op[1:0];
    D_Sel = op[7:6];
    WE_W = op[9];
    Z_Sel = op[5];
    DC_Sel = op[5] & op[4];
    C_Sel = op[10];
    S_Dir = op[8];
    Tst = op[8];
    
    // Operand selection
    A = op[11] ? ki : di;
    B = op[10] ? w_in : 8'h00;
    Y = op[9] ? ~B : B;
    
    // Addition
    {C7, X} = A + Y + c_in;
    C3 = (A[3:0] + Y[3:0] + c_in) > 4'hF;
    
    // Logical
    case (LU_Op)
        2'b00: V = ~A;
        2'b01: V = A | Y;
        2'b10: V = A & Y;
        2'b11: V = A ^ Y;
    endcase
    
    // Shift/rotate
    case (S_Sel)
        2'b00: S = B;
        2'b01: S = {A[3:0], A[7:4]};
        2'b10: S = {c_in, A[7:1]};
        2'b11: S = {A[6:0], c_in};
    endcase
    
    // Bit manipulation
    Msk = 8'h01 << Bit;
    U = Set ? (di | Msk) : (di & ~Msk);
    
    // Output selection
    case (D_Sel)
        2'b00: exp_DO = X;
        2'b01: exp_DO = V;
        2'b10: exp_DO = S;
        2'b11: exp_DO = U;
    endcase
    
    // W register
    if (WE_W && CE) exp_W = exp_DO;
    else exp_W = w_in;
    
    // Z flag
    if (Z_Sel) exp_Z = (exp_DO == 8'h00);
    else if (WE_PSW) exp_Z = exp_DO[2];
    else exp_Z = Z;
    
    // DC flag
    if (DC_Sel) exp_DC = C3;
    else if (WE_PSW) exp_DC = exp_DO[1];
    else exp_DC = DC;
    
    // C flag
    if (C_Sel) begin
        case (D_Sel)
            2'b00: exp_C = C7;
            2'b10: exp_C = S_Dir ? A[7] : A[0];
            default: exp_C = C;
        endcase
    end
    else if (WE_PSW) exp_C = exp_DO[0];
    else exp_C = C;
end
endtask

// Main test sequence
initial begin
    // Initialize inputs
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h000;
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h00;
    
    // Reset test
    @(negedge Clk);
    Rst = 1;
    @(posedge Clk);
    @(negedge Clk);
    if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: reset DO not zero");
    if (W !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: reset W not zero");
    if (Z !== 0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: reset Z not zero");
    if (DC !== 0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: reset DC not zero");
    if (C !== 0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: reset C not zero");
    Rst = 0;
    
    // Test operand selection and addition
    // [REQ_ALU_OPERAND_SELECTION] a_sel_immediate, b_sel_w_register, b_not_inverted
    // [REQ_ALU_ADDITION] lower_nibble_add, upper_nibble_add
    CE = 1;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // A=KI, B=W, no invert, add, D_Sel=00
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h12;
    w_expected = 8'h34;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 1);
    
    // [REQ_ALU_OPERAND_SELECTION] a_sel_data_input, b_sel_zero
    // [REQ_ALU_ADDITION] lower_nibble_carry
    ALU_Op = 12'b0_1_0_0_00_00_00_00_0_00; // A=DI, B=0, add
    DI = 8'h0F;
    KI = 8'h00;
    w_expected = 8'h34;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 2);
    
    // [REQ_ALU_ADDITION] upper_nibble_carry, carry_in_set
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // A=KI, B=W, carry_in=1
    KI = 8'hF0;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 1, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 3);
    
    // [REQ_ALU_OPERAND_SELECTION] b_inverted
    ALU_Op = 12'b1_0_1_0_00_00_00_00_0_00; // B inverted
    KI = 8'h05;
    w_expected = 8'h0A;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 4);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] not_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_00_0_00; // D_Sel=01 (V), LU_Op=00 (NOT)
    KI = 8'h55;
    w_expected = 8'h0A;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 5);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] or_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_01_0_00; // LU_Op=01 (OR)
    KI = 8'h0F;
    w_expected = 8'hF0;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 6);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] and_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_10_0_00; // LU_Op=10 (AND)
    KI = 8'h0F;
    w_expected = 8'hF0;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 7);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] xor_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_11_0_00; // LU_Op=11 (XOR)
    KI = 8'h0F;
    w_expected = 8'hF0;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 8);
    
    // [REQ_ALU_SHIFT_ROTATE] pass_b
    ALU_Op = 12'b1_0_0_0_00_00_10_00_0_00; // D_Sel=10 (S), S_Sel=00 (pass B)
    KI = 8'h00;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 9);
    
    // [REQ_ALU_SHIFT_ROTATE] swap_nibbles
    ALU_Op = 12'b1_0_0_0_00_00_10_01_0_00; // S_Sel=01 (swap)
    KI = 8'hAB;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 10);
    
    // [REQ_ALU_SHIFT_ROTATE] shift_right
    ALU_Op = 12'b1_0_0_0_00_00_10_10_0_00; // S_Sel=10 (shift right)
    KI = 8'h80;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 11);
    
    // [REQ_ALU_SHIFT_ROTATE] shift_left
    ALU_Op = 12'b1_0_0_0_00_00_10_11_0_00; // S_Sel=11 (shift left)
    KI = 8'h01;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 12);
    
    // [REQ_ALU_BIT_MANIPULATION] bit0_mask, set_bit
    ALU_Op = 12'b1_0_0_0_00_00_11_00_1_00; // D_Sel=11 (U), Bit=000, Set=1
    DI = 8'h00;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 13);
    
    // [REQ_ALU_BIT_MANIPULATION] bit7_mask, clear_bit
    ALU_Op = 12'b1_0_0_0_00_00_11_11_0_00; // Bit=111, Set=0
    DI = 8'hFF;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 14);
    
    // [REQ_ALU_BIT_TEST] test_set_bit_present
    ALU_Op = 12'b1_0_0_1_00_00_11_00_1_00; // Tst=1, Set=1, Bit=000
    DI = 8'h01;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 15);
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not set for present bit");
    
    // [REQ_ALU_BIT_TEST] test_set_bit_absent
    ALU_Op = 12'b1_0_0_1_00_00_11_00_1_00; // Tst=1, Set=1, Bit=000
    DI = 8'h00;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 16);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not clear for absent bit");
    
    // [REQ_ALU_BIT_TEST] test_clear_bit_present
    ALU_Op = 12'b1_0_0_1_00_00_11_00_0_00; // Tst=1, Set=0, Bit=000
    DI = 8'h00;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 17);
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not set for clear bit present");
    
    // [REQ_ALU_BIT_TEST] test_clear_bit_absent
    ALU_Op = 12'b1_0_0_1_00_00_11_00_0_00; // Tst=1, Set=0, Bit=000
    DI = 8'h01;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 18);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not clear for clear bit absent");
    
    // [REQ_ALU_BIT_TEST] no_test
    ALU_Op = 12'b1_0_0_0_00_00_11_00_1_00; // Tst=0
    DI = 8'h01;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 19);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not zero when Tst=0");
    
    // [REQ_ALU_W_REGISTER_UPDATE] write_enabled
    ALU_Op = 12'b1_0_1_0_00_00_00_00_0_00; // WE_W=1
    KI = 8'h42;
    w_expected = 8'hA5;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 20);
    
    // [REQ_ALU_W_REGISTER_UPDATE] write_disabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // WE_W=0
    KI = 8'h99;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 21);
    
    // [REQ_ALU_W_REGISTER_UPDATE] clock_disabled
    ALU_Op = 12'b1_0_1_0_00_00_00_00_0_00; // WE_W=1
    KI = 8'h77;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 22);
    
    // [REQ_ALU_ZERO_FLAG] zero_test_zero_result
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h00;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 23);
    
    // [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h01;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 24);
    
    // [REQ_ALU_ZERO_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // Z_Sel=0
    WE_PSW = 1;
    KI = 8'h04; // DO[2]=1
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 25);
    
    // [REQ_ALU_ZERO_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 26);
    
    // [REQ_ALU_ZERO_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h00;
    w_expected = 8'h42;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 27);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected
    ALU_Op = 12'b1_0_0_0_11_00_00_00_0_00; // DC_Sel=1
    KI = 8'h0F;
    w_expected = 8'h01;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 28);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // DC_Sel=0
    WE_PSW = 1;
    KI = 8'h02; // DO[1]=1
    w_expected = 8'h01;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 29);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    w_expected = 8'h01;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 30);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_11_00_00_00_0_00; // DC_Sel=1
    KI = 8'h0F;
    w_expected = 8'h01;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 31);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_addition
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // C_Sel=1, D_Sel=00
    KI = 8'hF0;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 32);
    
    // [REQ_ALU_CARRY_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // C_Sel=0
    WE_PSW = 1;
    KI = 8'h01; // DO[0]=1
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 33);
    
    // [REQ_ALU_CARRY_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 34);
    
    // [REQ_ALU_CARRY_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // C_Sel=1
    KI = 8'hF0;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 35);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_shift_right
    ALU_Op = 12'b1_0_0_0_00_00_10_10_1_00; // C_Sel=1, D_Sel=10, S_Dir=0 (right)
    KI = 8'h80;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 36);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_shift_left
    ALU_Op = 12'b1_0_0_0_00_00_10_11_1_00; // C_Sel=1, D_Sel=10, S_Dir=1 (left)
    KI = 8'h01;
    w_expected = 8'h10;
    compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 37);
    
    // Test all bit masks
    for (int i = 0; i < 8; i++) begin
        ALU_Op = {1'b1, 1'b0, 1'b0, 1'b0, 2'b00, 2'b00, 2'b11, i[2:0], 1'b1, 2'b00};
        DI = 8'h00;
        w_expected = 8'h10;
        compute_expected(ALU_Op, DI, KI, w_expected, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C);
        apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, exp_DO, exp_W, exp_Z, exp_DC, exp_C, 38+i);
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
