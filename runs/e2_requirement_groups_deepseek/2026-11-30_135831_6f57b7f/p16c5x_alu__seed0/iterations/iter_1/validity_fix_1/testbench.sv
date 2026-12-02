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
logic [7:0] expected_DO, expected_W;
logic expected_Z, expected_DC, expected_C;
logic expected_g, expected_Z_Tst;
int test_count = 0;

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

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

// Task to apply reset
task apply_reset();
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h000;
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h00;
    @(negedge Clk);
    @(negedge Clk);
    Rst = 0;
    @(negedge Clk);
    @(negedge Clk); // Extra cycle to ensure DUT fully exits reset
endtask

// Task to apply one clock cycle with given inputs
task apply_inputs(input logic rst, ce, we_psw, input logic [11:0] alu_op, input logic [7:0] di, ki);
    Rst = rst;
    CE = ce;
    WE_PSW = we_psw;
    ALU_Op = alu_op;
    DI = di;
    KI = ki;
    @(negedge Clk);
    @(posedge Clk);
    #1;
endtask

// Task to check outputs
task check_outputs(input string test_name, input logic [7:0] exp_DO, input logic [7:0] exp_W, input logic exp_Z, input logic exp_DC, input logic exp_C, input logic exp_g, input logic exp_Z_Tst);
    if (DO !== exp_DO) $fatal(1, "FAIL [%s]: DO mismatch, expected %02h, got %02h", test_name, exp_DO, DO);
    if (W !== exp_W) $fatal(1, "FAIL [%s]: W mismatch, expected %02h, got %02h", test_name, exp_W, W);
    if (Z !== exp_Z) $fatal(1, "FAIL [%s]: Z mismatch, expected %0b, got %0b", test_name, exp_Z, Z);
    if (DC !== exp_DC) $fatal(1, "FAIL [%s]: DC mismatch, expected %0b, got %0b", test_name, exp_DC, DC);
    if (C !== exp_C) $fatal(1, "FAIL [%s]: C mismatch, expected %0b, got %0b", test_name, exp_C, C);
    if (g !== exp_g) $fatal(1, "FAIL [%s]: g mismatch, expected %0b, got %0b", test_name, exp_g, g);
    if (Z_Tst !== exp_Z_Tst) $fatal(1, "FAIL [%s]: Z_Tst mismatch, expected %0b, got %0b", test_name, exp_Z_Tst, Z_Tst);
    test_count++;
endtask

// Task to check only DO and W (for output selection tests)
task check_DO_W(input string test_name, input logic [7:0] exp_DO, input logic [7:0] exp_W);
    if (DO !== exp_DO) $fatal(1, "FAIL [%s]: DO mismatch, expected %02h, got %02h", test_name, exp_DO, DO);
    if (W !== exp_W) $fatal(1, "FAIL [%s]: W mismatch, expected %02h, got %02h", test_name, exp_W, W);
    test_count++;
endtask

// Task to check flags only
task check_flags(input string test_name, input logic exp_Z, input logic exp_DC, input logic exp_C);
    if (Z !== exp_Z) $fatal(1, "FAIL [%s]: Z mismatch, expected %0b, got %0b", test_name, exp_Z, Z);
    if (DC !== exp_DC) $fatal(1, "FAIL [%s]: DC mismatch, expected %0b, got %0b", test_name, exp_DC, DC);
    if (C !== exp_C) $fatal(1, "FAIL [%s]: C mismatch, expected %0b, got %0b", test_name, exp_C, C);
    test_count++;
endtask

// Main test sequence
initial begin
    // Initialize
    apply_reset();
    
    // ========== REQ_ALU_OPERAND_SELECTION ==========
    $display("Testing operand selection...");
    
    // a_sel_immediate: A_Sel=0 (ALU_Op[11]=0), B_Sel=0 (ALU_Op[10]=0), B_Inv=0 (ALU_Op[9]=0)
    // Test addition with A=KI, B=W
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h05); // A=KI=5, B=W=0, add
    check_DO_W("a_sel_immediate", 8'h05, 8'h05);
    
    // a_sel_data_input: A_Sel=1 (ALU_Op[11]=1)
    apply_inputs(0, 1, 0, 12'b100_000_000_000, 8'h0A, 8'h00); // A=DI=10, B=W=0, add
    check_DO_W("a_sel_data_input", 8'h0A, 8'h0A);
    
    // b_sel_w_register: B_Sel=0 (ALU_Op[10]=0), W=0x05
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h03); // A=KI=3, B=W=5, add
    check_DO_W("b_sel_w_register", 8'h08, 8'h08);
    
    // b_sel_zero: B_Sel=1 (ALU_Op[10]=1)
    apply_inputs(0, 1, 0, 12'b000_100_000_000, 8'h00, 8'h07); // A=KI=7, B=0, add
    check_DO_W("b_sel_zero", 8'h07, 8'h07);
    
    // b_inverted: B_Inv=1 (ALU_Op[9]=1), test with OR operation
    apply_inputs(0, 1, 0, 12'b000_010_000_001, 8'h00, 8'h0F); // A=KI=0x0F, B=~W=~0x07=0xF8, OR
    check_DO_W("b_inverted", 8'hFF, 8'hFF);
    
    // b_not_inverted: B_Inv=0 (ALU_Op[9]=0)
    apply_inputs(0, 1, 0, 12'b000_000_000_001, 8'h00, 8'h0F); // A=KI=0x0F, B=W=0xFF, OR
    check_DO_W("b_not_inverted", 8'hFF, 8'hFF);
    
    // ========== REQ_ALU_ADDITION ==========
    $display("Testing addition...");
    
    // lower_nibble_add: 0x03 + 0x02 = 0x05, no carry
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h03); // A=KI=3, B=W=2 (from previous)
    check_DO_W("lower_nibble_add", 8'h05, 8'h05);
    
    // lower_nibble_carry: 0x0F + 0x01 = 0x10, DC=1
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h0F); // A=KI=0x0F, B=W=0x01
    check_DO_W("lower_nibble_carry", 8'h10, 8'h10);
    check_flags("lower_nibble_carry_flags", 1'b0, 1'b1, 1'b0);
    
    // upper_nibble_add: 0x10 + 0x20 = 0x30
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h10); // A=KI=0x10, B=W=0x20
    check_DO_W("upper_nibble_add", 8'h30, 8'h30);
    
    // upper_nibble_carry: 0xF0 + 0x20 = 0x10, C=1
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hF0); // A=KI=0xF0, B=W=0x20
    check_DO_W("upper_nibble_carry", 8'h10, 8'h10);
    check_flags("upper_nibble_carry_flags", 1'b0, 1'b0, 1'b1);
    
    // carry_in_set: 0x01 + 0x01 + C=1 = 0x03
    // First set C flag via addition
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x10 = 0x0F, C=1
    check_DO_W("carry_in_set_prep", 8'h0F, 8'h0F);
    check_flags("carry_in_set_prep_flags", 1'b0, 1'b0, 1'b1);
    
    // Now add with carry in
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h01); // 0x01 + 0x0F + C=1 = 0x11
    check_DO_W("carry_in_set", 8'h11, 8'h11);
    
    // ========== REQ_ALU_LOGICAL_OPERATIONS ==========
    $display("Testing logical operations...");
    
    // not_operation: LU_Op=00, NOT A
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h0F); // A=0x0F, NOT = 0xF0
    check_DO_W("not_operation", 8'hF0, 8'hF0);
    
    // or_operation: LU_Op=01, A OR B
    apply_inputs(0, 1, 0, 12'b000_000_000_001, 8'h00, 8'h0F); // A=0x0F, B=0xF0, OR = 0xFF
    check_DO_W("or_operation", 8'hFF, 8'hFF);
    
    // and_operation: LU_Op=10, A AND B
    apply_inputs(0, 1, 0, 12'b000_000_000_010, 8'h00, 8'h0F); // A=0x0F, B=0xFF, AND = 0x0F
    check_DO_W("and_operation", 8'h0F, 8'h0F);
    
    // xor_operation: LU_Op=11, A XOR B
    apply_inputs(0, 1, 0, 12'b000_000_000_011, 8'h00, 8'h0F); // A=0x0F, B=0xFF, XOR = 0xF0
    check_DO_W("xor_operation", 8'hF0, 8'hF0);
    
    // ========== REQ_ALU_SHIFT_ROTATE ==========
    $display("Testing shift/rotate...");
    
    // pass_b: S_Sel=00, S = B
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0xF0
    check_DO_W("pass_b", 8'hF0, 8'hF0);
    
    // swap_nibbles: S_Sel=01, swap A
    apply_inputs(0, 1, 0, 12'b000_000_000_100, 8'h00, 8'h12); // A=0x12, swap = 0x21
    check_DO_W("swap_nibbles", 8'h21, 8'h21);
    
    // shift_right: S_Sel=10, shift right with carry
    // Set C=1 first
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x21 = 0x20, C=1
    check_DO_W("shift_right_prep", 8'h20, 8'h20);
    check_flags("shift_right_prep_flags", 1'b0, 1'b0, 1'b1);
    
    // Now shift right: A=0x20, C=1, result = 0x10, C_out = 0
    apply_inputs(0, 1, 0, 12'b000_000_001_000, 8'h00, 8'h20); // S_Sel=10
    check_DO_W("shift_right", 8'h10, 8'h10);
    check_flags("shift_right_flags", 1'b0, 1'b0, 1'b0);
    
    // shift_left: S_Sel=11, shift left with carry
    // Set C=1 first
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x10 = 0x0F, C=1
    check_DO_W("shift_left_prep", 8'h0F, 8'h0F);
    check_flags("shift_left_prep_flags", 1'b0, 1'b0, 1'b1);
    
    // Now shift left: A=0x0F, C=1, result = 0x1F, C_out = 0
    apply_inputs(0, 1, 0, 12'b000_000_001_100, 8'h00, 8'h0F); // S_Sel=11
    check_DO_W("shift_left", 8'h1F, 8'h1F);
    check_flags("shift_left_flags", 1'b0, 1'b0, 1'b0);
    
    // ========== REQ_ALU_BIT_MANIPULATION ==========
    $display("Testing bit manipulation...");
    
    // Test all bit masks - explicit calls for each bit to avoid loop issues
    // bit0_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_000, 8'h00, 8'h00);
    check_DO_W("bit0_mask", 8'h01, 8'h01);
    
    // bit1_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_001, 8'h00, 8'h00);
    check_DO_W("bit1_mask", 8'h02, 8'h02);
    
    // bit2_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_010, 8'h00, 8'h00);
    check_DO_W("bit2_mask", 8'h04, 8'h04);
    
    // bit3_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_011, 8'h00, 8'h00);
    check_DO_W("bit3_mask", 8'h08, 8'h08);
    
    // bit4_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_100, 8'h00, 8'h00);
    check_DO_W("bit4_mask", 8'h10, 8'h10);
    
    // bit5_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_101, 8'h00, 8'h00);
    check_DO_W("bit5_mask", 8'h20, 8'h20);
    
    // bit6_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_110, 8'h00, 8'h00);
    check_DO_W("bit6_mask", 8'h40, 8'h40);
    
    // bit7_mask
    apply_inputs(0, 1, 0, 12'b000_000_001_111, 8'h00, 8'h00);
    check_DO_W("bit7_mask", 8'h80, 8'h80);
    
    // set_bit: Set=1, clear_bit: Set=0
    apply_inputs(0, 1, 0, 12'b000_000_001_000, 8'h00, 8'h00); // Set bit 0
    check_DO_W("set_bit", 8'h01, 8'h01);
    
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h00); // Clear bit 0
    check_DO_W("clear_bit", 8'h00, 8'h00);
    
    // ========== REQ_ALU_BIT_TEST ==========
    $display("Testing bit test...");
    
    // test_set_bit_present: Tst=1, Set=1, bit present
    apply_inputs(0, 1, 0, 12'b000_001_001_000, 8'h01, 8'h00); // Tst=1, Set=1, bit0
    check_outputs("test_set_bit_present", 8'h00, 8'h00, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1);
    
    // test_set_bit_absent: Tst=1, Set=1, bit absent
    apply_inputs(0, 1, 0, 12'b000_001_001_000, 8'h00, 8'h00); // Tst=1, Set=1, bit0
    check_outputs("test_set_bit_absent", 8'h00, 8'h00, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1);
    
    // test_clear_bit_present: Tst=1, Set=0, bit present
    apply_inputs(0, 1, 0, 12'b000_001_000_000, 8'h01, 8'h00); // Tst=1, Set=0, bit0
    check_outputs("test_clear_bit_present", 8'h00, 8'h00, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1);
    
    // test_clear_bit_absent: Tst=1, Set=0, bit absent
    apply_inputs(0, 1, 0, 12'b000_001_000_000, 8'h00, 8'h00); // Tst=1, Set=0, bit0
    check_outputs("test_clear_bit_absent", 8'h00, 8'h00, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1);
    
    // no_test: Tst=0, g=0
    apply_inputs(0, 1, 0, 12'b000_000_001_000, 8'h01, 8'h00); // Tst=0, Set=1, bit0
    check_outputs("no_test", 8'h01, 8'h01, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
    
    // ========== REQ_ALU_OUTPUT_SELECTION ==========
    $display("Testing output selection...");
    
    // reset_active
    apply_reset();
    check_DO_W("reset_active", 8'h00, 8'h00);
    
    // output_addition: D_Sel=00 (ALU_Op[7:6]=00)
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h05); // A=5, B=0, add
    check_DO_W("output_addition", 8'h05, 8'h05);
    
    // output_logical: D_Sel=01 (ALU_Op[7:6]=01)
    apply_inputs(0, 1, 0, 12'b000_000_010_001, 8'h00, 8'h0F); // A=0x0F, B=0x05, OR
    check_DO_W("output_logical", 8'h0F, 8'h0F);
    
    // output_shift: D_Sel=10 (ALU_Op[7:6]=10)
    apply_inputs(0, 1, 0, 12'b000_000_100_000, 8'h00, 8'h12); // A=0x12, swap
    check_DO_W("output_shift", 8'h21, 8'h21);
    
    // output_bit_manip: D_Sel=11 (ALU_Op[7:6]=11)
    apply_inputs(0, 1, 0, 12'b000_000_110_000, 8'h00, 8'h00); // Set bit 0
    check_DO_W("output_bit_manip", 8'h01, 8'h01);
    
    // ========== REQ_ALU_W_REGISTER_UPDATE ==========
    $display("Testing W register update...");
    
    // reset_active
    apply_reset();
    check_DO_W("reset_active_w", 8'h00, 8'h00);
    
    // write_enabled: WE_W=1 (ALU_Op[9]=1)
    apply_inputs(0, 1, 0, 12'b000_010_000_000, 8'h00, 8'h0A); // A=0x0A, add
    check_DO_W("write_enabled", 8'h0A, 8'h0A);
    
    // write_disabled: WE_W=0 (ALU_Op[9]=0)
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h05); // A=5, but WE_W=0
    check_DO_W("write_disabled", 8'h05, 8'h0A); // W retains 0x0A
    
    // clock_disabled: CE=0
    apply_inputs(0, 0, 0, 12'b000_010_000_000, 8'h00, 8'h0F); // CE=0, WE_W=1
    check_DO_W("clock_disabled", 8'h05, 8'h0A); // W retains 0x0A
    
    // ========== REQ_ALU_ZERO_FLAG ==========
    $display("Testing zero flag...");
    
    // reset_active
    apply_reset();
    check_flags("reset_active_z", 1'b0, 1'b0, 1'b0);
    
    // psw_write_enabled: WE_PSW=1, Z_Sel=0, DO[2]=0
    apply_inputs(0, 1, 1, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_enabled", 1'b0, 1'b0, 1'b0);
    
    // psw_write_disabled: WE_PSW=0
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_disabled", 1'b0, 1'b0, 1'b0);
    
    // clock_disabled: CE=0
    apply_inputs(0, 0, 1, 12'b000_000_000_000, 8'h00, 8'h00); // CE=0, WE_PSW=1
    check_flags("clock_disabled_z", 1'b0, 1'b0, 1'b0);
    
    // zero_test_zero_result: Z_Sel=1, DO=0
    apply_inputs(0, 1, 0, 12'b000_001_000_000, 8'h00, 8'h00); // Z_Sel=1, DO=0
    check_flags("zero_test_zero_result", 1'b1, 1'b0, 1'b0);
    
    // zero_test_nonzero_result: Z_Sel=1, DO=1
    apply_inputs(0, 1, 0, 12'b000_001_000_000, 8'h00, 8'h01); // Z_Sel=1, DO=1
    check_flags("zero_test_nonzero_result", 1'b0, 1'b0, 1'b0);
    
    // ========== REQ_ALU_DIGIT_CARRY_FLAG ==========
    $display("Testing digit carry flag...");
    
    // reset_active
    apply_reset();
    check_flags("reset_active_dc", 1'b0, 1'b0, 1'b0);
    
    // digit_carry_selected: DC_Sel=1 (ALU_Op[5]&ALU_Op[4]=1)
    apply_inputs(0, 1, 0, 12'b000_011_000_000, 8'h00, 8'h0F); // A=0x0F, B=0x01, add, DC=1
    check_flags("digit_carry_selected", 1'b0, 1'b1, 1'b0);
    
    // psw_write_enabled: WE_PSW=1, DC_Sel=0, DO[1]=0
    apply_inputs(0, 1, 1, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_enabled_dc", 1'b0, 1'b0, 1'b0);
    
    // psw_write_disabled: WE_PSW=0
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_disabled_dc", 1'b0, 1'b0, 1'b0);
    
    // clock_disabled: CE=0
    apply_inputs(0, 0, 1, 12'b000_000_000_000, 8'h00, 8'h00); // CE=0, WE_PSW=1
    check_flags("clock_disabled_dc", 1'b0, 1'b0, 1'b0);
    
    // ========== REQ_ALU_CARRY_FLAG ==========
    $display("Testing carry flag...");
    
    // reset_active
    apply_reset();
    check_flags("reset_active_c", 1'b0, 1'b0, 1'b0);
    
    // carry_from_addition: C_Sel=1, C7=1
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x01 = 0x00, C=1
    check_flags("carry_from_addition", 1'b1, 1'b1, 1'b1);
    
    // psw_write_enabled: WE_PSW=1, C_Sel=0, DO[0]=0
    apply_inputs(0, 1, 1, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_enabled_c", 1'b1, 1'b0, 1'b0);
    
    // psw_write_disabled: WE_PSW=0
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'h00); // A=0, B=0, add, DO=0
    check_flags("psw_write_disabled_c", 1'b1, 1'b0, 1'b0);
    
    // clock_disabled: CE=0
    apply_inputs(0, 0, 1, 12'b000_000_000_000, 8'h00, 8'h00); // CE=0, WE_PSW=1
    check_flags("clock_disabled_c", 1'b1, 1'b0, 1'b0);
    
    // carry_from_shift_right: S_Dir=0, A[0]=1
    // Set C=1 first
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x01 = 0x00, C=1
    check_flags("shift_right_prep_c", 1'b1, 1'b1, 1'b1);
    
    // Shift right: A=0x01, C_out = A[0] = 1
    apply_inputs(0, 1, 0, 12'b000_000_001_000, 8'h00, 8'h01); // S_Sel=10, shift right
    check_flags("carry_from_shift_right", 1'b0, 1'b0, 1'b1);
    
    // carry_from_shift_left: S_Dir=1, A[7]=1
    // Set C=1 first
    apply_inputs(0, 1, 0, 12'b000_000_000_000, 8'h00, 8'hFF); // 0xFF + 0x01 = 0x00, C=1
    check_flags("shift_left_prep_c", 1'b1, 1'b1, 1'b1);
    
    // Shift left: A=0x80, C_out = A[7] = 1
    apply_inputs(0, 1, 0, 12'b000_000_001_100, 8'h00, 8'h80); // S_Sel=11, shift left
    check_flags("carry_from_shift_left", 1'b0, 1'b0, 1'b1);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
