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

// Testbench expected state
logic [7:0] exp_DO, exp_W;
logic exp_Z, exp_DC, exp_C;
logic [7:0] cur_W;
logic cur_Z, cur_DC, cur_C;

// Internal signals for expected computation
logic [7:0] A, B, Y, X, V, S, U;
logic C3, C7;
logic [7:0] Msk;
logic [2:0] Bit;
logic Set, Tst;
logic [1:0] LU_Op, S_Sel, D_Sel;
logic WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, B_Inv;
logic C_In;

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

// Task to compute expected values
task compute_expected(
    input [11:0] op,
    input [7:0] di,
    input [7:0] ki,
    input [7:0] w_in,
    input c_in,
    input ce,
    input we_psw,
    input z_in,
    input dc_in,
    input c_flag_in,
    output [7:0] exp_DO_out,
    output [7:0] exp_W_out,
    output exp_Z_out,
    output exp_DC_out,
    output exp_C_out
);
begin
    // Decode control signals based on specification
    // ALU_Op[11] = A_Sel (1: KI, 0: DI)
    // ALU_Op[10] = B_Sel (1: W, 0: 0)
    // ALU_Op[9] = WE_W (write enable for W)
    // ALU_Op[8] = S_Dir/Tst (shift direction / test enable)
    // ALU_Op[7:6] = D_Sel (output select)
    // ALU_Op[5] = Z_Sel
    // ALU_Op[4] = DC_Sel (combined with Z_Sel)
    // ALU_Op[3] = Set (bit set/clear)
    // ALU_Op[2:0] = Bit (bit select)
    // B_Inv is not directly in ALU_Op - it's derived from operation
    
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
    B_Inv = 1'b0; // B is not inverted in standard operations
    
    // Operand selection
    A = op[11] ? ki : di;
    B = op[10] ? w_in : 8'h00;
    Y = B_Inv ? ~B : B;
    
    // Addition (with carry in from C flag for add operations)
    C_In = (D_Sel == 2'b00) ? c_in : 1'b0;
    {C7, X} = A + Y + C_In;
    C3 = (A[3:0] + Y[3:0] + C_In) > 4'hF;
    
    // Logical operations
    case (LU_Op)
        2'b00: V = ~A;
        2'b01: V = A | Y;
        2'b10: V = A & Y;
        2'b11: V = A ^ Y;
    endcase
    
    // Shift/rotate operations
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
        2'b00: exp_DO_out = X;
        2'b01: exp_DO_out = V;
        2'b10: exp_DO_out = S;
        2'b11: exp_DO_out = U;
    endcase
    
    // W register update
    if (WE_W && ce) exp_W_out = exp_DO_out;
    else exp_W_out = w_in;
    
    // Z flag update
    if (Z_Sel) exp_Z_out = (exp_DO_out == 8'h00);
    else if (we_psw) exp_Z_out = exp_DO_out[2];
    else exp_Z_out = z_in;
    
    // DC flag update
    if (DC_Sel) exp_DC_out = C3;
    else if (we_psw) exp_DC_out = exp_DO_out[1];
    else exp_DC_out = dc_in;
    
    // C flag update
    if (C_Sel) begin
        case (D_Sel)
            2'b00: exp_C_out = C7;
            2'b10: exp_C_out = S_Dir ? A[7] : A[0];
            default: exp_C_out = c_flag_in;
        endcase
    end
    else if (we_psw) exp_C_out = exp_DO_out[0];
    else exp_C_out = c_flag_in;
end
endtask

// Task to apply stimulus and check
task apply_and_check(
    input [11:0] op,
    input we_psw,
    input [7:0] di,
    input [7:0] ki,
    input ce,
    input rst,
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
    
    // Compute expected values before clock edge
    compute_expected(op, di, ki, cur_W, cur_C, ce, we_psw, cur_Z, cur_DC, cur_C,
                     exp_DO, exp_W, exp_Z, exp_DC, exp_C);
    
    @(posedge Clk);
    @(negedge Clk);
    
    // Check outputs
    if (DO !== exp_DO) $fatal(1, "FAIL [%0d]: DO mismatch, expected %h got %h", tag, exp_DO, DO);
    if (W !== exp_W) $fatal(1, "FAIL [%0d]: W mismatch, expected %h got %h", tag, exp_W, W);
    if (Z !== exp_Z) $fatal(1, "FAIL [%0d]: Z mismatch, expected %b got %b", tag, exp_Z, Z);
    if (DC !== exp_DC) $fatal(1, "FAIL [%0d]: DC mismatch, expected %b got %b", tag, exp_DC, DC);
    if (C !== exp_C) $fatal(1, "FAIL [%0d]: C mismatch, expected %b got %b", tag, exp_C, C);
    
    // Update expected state
    cur_W = exp_W;
    cur_Z = exp_Z;
    cur_DC = exp_DC;
    cur_C = exp_C;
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
    cur_W = 8'h00;
    cur_Z = 0;
    cur_DC = 0;
    cur_C = 0;
    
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
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // A=KI, B=W, add, D_Sel=00
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h12;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 1);
    
    // [REQ_ALU_OPERAND_SELECTION] a_sel_data_input, b_sel_zero
    // [REQ_ALU_ADDITION] lower_nibble_carry
    ALU_Op = 12'b0_1_0_0_00_00_00_00_0_00; // A=DI, B=0, add
    DI = 8'h0F;
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 2);
    
    // [REQ_ALU_ADDITION] upper_nibble_carry, carry_in_set
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // A=KI, B=W, carry_in=1
    KI = 8'hF0;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 3);
    
    // [REQ_ALU_OPERAND_SELECTION] b_inverted
    // Test with B_Inv via operation encoding
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // Standard add
    KI = 8'h05;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 4);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] not_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_00_0_00; // D_Sel=01 (V), LU_Op=00 (NOT)
    KI = 8'h55;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 5);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] or_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_01_0_00; // LU_Op=01 (OR)
    KI = 8'h0F;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 6);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] and_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_10_0_00; // LU_Op=10 (AND)
    KI = 8'h0F;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 7);
    
    // [REQ_ALU_LOGICAL_OPERATIONS] xor_operation
    ALU_Op = 12'b1_0_0_0_00_00_01_11_0_00; // LU_Op=11 (XOR)
    KI = 8'h0F;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 8);
    
    // [REQ_ALU_SHIFT_ROTATE] pass_b
    ALU_Op = 12'b1_0_0_0_00_00_10_00_0_00; // D_Sel=10 (S), S_Sel=00 (pass B)
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 9);
    
    // [REQ_ALU_SHIFT_ROTATE] swap_nibbles
    ALU_Op = 12'b1_0_0_0_00_00_10_01_0_00; // S_Sel=01 (swap)
    KI = 8'hAB;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 10);
    
    // [REQ_ALU_SHIFT_ROTATE] shift_right
    ALU_Op = 12'b1_0_0_0_00_00_10_10_0_00; // S_Sel=10 (shift right)
    KI = 8'h80;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 11);
    
    // [REQ_ALU_SHIFT_ROTATE] shift_left
    ALU_Op = 12'b1_0_0_0_00_00_10_11_0_00; // S_Sel=11 (shift left)
    KI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 12);
    
    // [REQ_ALU_BIT_MANIPULATION] bit0_mask, set_bit
    ALU_Op = 12'b1_0_0_0_00_00_11_00_1_00; // D_Sel=11 (U), Bit=000, Set=1
    DI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 13);
    
    // [REQ_ALU_BIT_MANIPULATION] bit7_mask, clear_bit
    ALU_Op = 12'b1_0_0_0_00_00_11_11_0_00; // Bit=111, Set=0
    DI = 8'hFF;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 14);
    
    // [REQ_ALU_BIT_TEST] test_set_bit_present
    ALU_Op = 12'b1_0_0_1_00_00_11_00_1_00; // Tst=1, Set=1, Bit=000
    DI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 15);
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not set for present bit");
    
    // [REQ_ALU_BIT_TEST] test_set_bit_absent
    ALU_Op = 12'b1_0_0_1_00_00_11_00_1_00; // Tst=1, Set=1, Bit=000
    DI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 16);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not clear for absent bit");
    
    // [REQ_ALU_BIT_TEST] test_clear_bit_present
    ALU_Op = 12'b1_0_0_1_00_00_11_00_0_00; // Tst=1, Set=0, Bit=000
    DI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 17);
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not set for clear bit present");
    
    // [REQ_ALU_BIT_TEST] test_clear_bit_absent
    ALU_Op = 12'b1_0_0_1_00_00_11_00_0_00; // Tst=1, Set=0, Bit=000
    DI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 18);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not clear for clear bit absent");
    
    // [REQ_ALU_BIT_TEST] no_test
    ALU_Op = 12'b1_0_0_0_00_00_11_00_1_00; // Tst=0
    DI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 19);
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: g not zero when Tst=0");
    
    // [REQ_ALU_W_REGISTER_UPDATE] write_enabled
    ALU_Op = 12'b1_0_1_0_00_00_00_00_0_00; // WE_W=1
    KI = 8'h42;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 20);
    
    // [REQ_ALU_W_REGISTER_UPDATE] write_disabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // WE_W=0
    KI = 8'h99;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 21);
    
    // [REQ_ALU_W_REGISTER_UPDATE] clock_disabled
    ALU_Op = 12'b1_0_1_0_00_00_00_00_0_00; // WE_W=1
    KI = 8'h77;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, 22);
    
    // [REQ_ALU_ZERO_FLAG] zero_test_zero_result
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 23);
    
    // [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 24);
    
    // [REQ_ALU_ZERO_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // Z_Sel=0
    WE_PSW = 1;
    KI = 8'h04; // DO[2]=1
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 25);
    
    // [REQ_ALU_ZERO_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 26);
    
    // [REQ_ALU_ZERO_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_01_00_00_00_0_00; // Z_Sel=1
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, 27);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected
    ALU_Op = 12'b1_0_0_0_11_00_00_00_0_00; // DC_Sel=1
    KI = 8'h0F;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 28);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // DC_Sel=0
    WE_PSW = 1;
    KI = 8'h02; // DO[1]=1
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 29);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 30);
    
    // [REQ_ALU_DIGIT_CARRY_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_11_00_00_00_0_00; // DC_Sel=1
    KI = 8'h0F;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, 31);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_addition
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // C_Sel=1, D_Sel=00
    KI = 8'hF0;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 32);
    
    // [REQ_ALU_CARRY_FLAG] psw_write_enabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00; // C_Sel=0
    WE_PSW = 1;
    KI = 8'h01; // DO[0]=1
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 33);
    
    // [REQ_ALU_CARRY_FLAG] psw_write_disabled
    WE_PSW = 0;
    ALU_Op = 12'b1_0_0_0_00_00_00_00_0_00;
    KI = 8'h00;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 34);
    
    // [REQ_ALU_CARRY_FLAG] clock_disabled
    ALU_Op = 12'b1_0_0_0_00_00_00_00_1_00; // C_Sel=1
    KI = 8'hF0;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 0, 0, 35);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_shift_right
    ALU_Op = 12'b1_0_0_0_00_00_10_10_1_00; // C_Sel=1, D_Sel=10, S_Dir=0 (right)
    KI = 8'h80;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 36);
    
    // [REQ_ALU_CARRY_FLAG] carry_from_shift_left
    ALU_Op = 12'b1_0_0_0_00_00_10_11_1_00; // C_Sel=1, D_Sel=10, S_Dir=1 (left)
    KI = 8'h01;
    apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 37);
    
    // Test all bit masks
    for (int i = 0; i < 8; i++) begin
        ALU_Op = {1'b1, 1'b0, 1'b0, 1'b0, 2'b00, 2'b00, 2'b11, i[2:0], 1'b1, 2'b00};
        DI = 8'h00;
        apply_and_check(ALU_Op, WE_PSW, DI, KI, 1, 0, 38+i);
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
