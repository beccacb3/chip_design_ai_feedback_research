`timescale 1ns/1ps

module tb_P16C5x_ALU;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst;
wire g;
logic [7:0] W;
logic Z, DC, C;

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

// Testbench variables
logic [7:0] expected_DO, expected_W;
logic expected_Z, expected_DC, expected_C, expected_g;
logic [7:0] A, B, Y, X, V, S, U;
logic C3, C7;
logic [7:0] Msk;
logic [2:0] Bit;
logic Set, Tst;
logic [1:0] LU_Op, S_Sel;
logic [1:0] D_Sel;
logic WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir;
logic [7:0] temp_result;

// Task to apply reset with proper timing
task apply_reset;
begin
    Rst = 1;
    CE = 1;  // Ensure CE is high during reset
    ALU_Op = 12'h000;
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h00;
    // Hold reset for two clock cycles
    @(posedge Clk);
    @(posedge Clk);
    #1;
    // Check reset values
    if (DO !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] reset_active: DO not cleared");
    if (W !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W not cleared");
    if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] reset_active: Z not cleared");
    if (DC !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] reset_active: DC not cleared");
    if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset_active: C not cleared");
    Rst = 0;
    // Wait one more edge after deasserting reset
    @(posedge Clk);
    #1;
end
endtask

// Task to wait for clock edge and sample
task wait_and_sample;
begin
    @(posedge Clk);
    #1;
end
endtask

// Task to set ALU operation and inputs
task set_inputs;
    input [11:0] op;
    input [7:0] di;
    input [7:0] ki;
    input ce;
    input we_psw;
begin
    ALU_Op = op;
    DI = di;
    KI = ki;
    CE = ce;
    WE_PSW = we_psw;
end
endtask

// Task to compute expected values for addition
task compute_addition;
begin
    // Decode A_Sel (ALU_Op[11])
    if (ALU_Op[11]) A = KI;
    else A = DI;
    
    // Decode B_Sel (ALU_Op[10])
    if (ALU_Op[10]) B = W;
    else B = 8'h00;
    
    // Decode B_Inv (ALU_Op[8])
    if (ALU_Op[8]) Y = ~B;
    else Y = B;
    
    // Carry in (C_In) - use C flag as carry in
    {C7, X} = A + Y + C;
    C3 = (A[3:0] + Y[3:0] + C) > 4'hF;
end
endtask

// Task to compute expected logical result
task compute_logical;
begin
    LU_Op = ALU_Op[1:0];
    case (LU_Op)
        2'b00: V = ~A;
        2'b01: V = A | B;
        2'b10: V = A & B;
        2'b11: V = A ^ B;
    endcase
end
endtask

// Task to compute expected shift/rotate result
task compute_shift;
begin
    S_Sel = ALU_Op[1:0];
    case (S_Sel)
        2'b00: S = B;
        2'b01: S = {A[3:0], A[7:4]};
        2'b10: S = {C, A[7:1]}; // shift right with carry
        2'b11: S = {A[6:0], C}; // shift left with carry
    endcase
end
endtask

// Task to compute expected bit manipulation
task compute_bit_manip;
begin
    Bit = ALU_Op[2:0];
    Set = ALU_Op[3];
    Msk = 8'h01 << Bit;
    if (Set) U = DI | Msk;
    else U = DI & ~Msk;
    Tst = ALU_Op[8];
    if (Tst) begin
        if (Set) expected_g = (DI & Msk) != 0;
        else expected_g = (DI & Msk) == 0;
    end else begin
        expected_g = 0;
    end
end
endtask

// Task to compute expected DO
task compute_expected_DO;
begin
    D_Sel = ALU_Op[7:6];
    case (D_Sel)
        2'b00: expected_DO = X;
        2'b01: expected_DO = V;
        2'b10: expected_DO = S;
        2'b11: expected_DO = U;
    endcase
end
endtask

// Task to compute expected flags
task compute_expected_flags;
begin
    // Z flag
    Z_Sel = ALU_Op[5];
    if (Z_Sel) begin
        expected_Z = (expected_DO == 8'h00);
    end else if (WE_PSW) begin
        expected_Z = expected_DO[2];
    end else begin
        expected_Z = Z; // retain
    end
    
    // DC flag
    DC_Sel = ALU_Op[5] & ALU_Op[4];
    if (DC_Sel) begin
        expected_DC = C3;
    end else if (WE_PSW) begin
        expected_DC = expected_DO[1];
    end else begin
        expected_DC = DC; // retain
    end
    
    // C flag
    C_Sel = ALU_Op[5];
    S_Dir = ALU_Op[2];
    if (C_Sel) begin
        case (D_Sel)
            2'b00: expected_C = C7; // addition
            2'b10: expected_C = S_Dir ? A[7] : A[0]; // shift
            default: expected_C = C; // hold for other modes
        endcase
    end else if (WE_PSW) begin
        expected_C = expected_DO[0];
    end else begin
        expected_C = C; // hold
    end
end
endtask

// Task to check outputs
task check_outputs;
    input string test_name;
begin
    if (DO !== expected_DO) $fatal(1, "FAIL: [%s] DO mismatch: expected %h, got %h", test_name, expected_DO, DO);
    if (Z !== expected_Z) $fatal(1, "FAIL: [%s] Z mismatch: expected %b, got %b", test_name, expected_Z, Z);
    if (DC !== expected_DC) $fatal(1, "FAIL: [%s] DC mismatch: expected %b, got %b", test_name, expected_DC, DC);
    if (C !== expected_C) $fatal(1, "FAIL: [%s] C mismatch: expected %b, got %b", test_name, expected_C, C);
    if (g !== expected_g) $fatal(1, "FAIL: [%s] g mismatch: expected %b, got %b", test_name, expected_g, g);
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE = 0;
    ALU_Op = 12'h000;
    WE_PSW = 0;
    DI = 8'h00;
    KI = 8'h00;
    expected_g = 0;
    
    // Test 1: Reset
    apply_reset();
    $display("Reset test passed");
    
    // Test 2: Operand selection tests
    // a_sel_immediate
    set_inputs(12'b1_0_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = KI; B = 8'h00; Y = B;
    compute_logical(); // LU_Op = 00 -> NOT A
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION a_sel_immediate");
    
    // a_sel_data_input
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION a_sel_data_input");
    
    // b_sel_w_register
    // Set W through a write operation first
    set_inputs(12'b0_0_0_0_0_0_0_0_0_1_0_0, 8'h33, 8'h00, 1, 0);
    wait_and_sample();
    expected_W = DO;
    if (W !== expected_W) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W not updated");
    
    set_inputs(12'b0_1_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = DI; B = W; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION b_sel_w_register");
    
    // b_sel_zero
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION b_sel_zero");
    
    // b_inverted (using ALU_Op[8] as B_Inv)
    set_inputs(12'b0_1_1_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = DI; B = W; Y = ~B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION b_inverted");
    
    // b_not_inverted
    set_inputs(12'b0_1_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h55, 1, 0);
    wait_and_sample();
    A = DI; B = W; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OPERAND_SELECTION b_not_inverted");
    
    // Test 3: Addition tests
    // lower_nibble_add (no carry)
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h05, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_ADDITION lower_nibble_add");
    
    // lower_nibble_carry
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h0F, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_ADDITION lower_nibble_carry");
    
    // upper_nibble_add
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h50, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_ADDITION upper_nibble_add");
    
    // upper_nibble_carry
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'hF0, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_ADDITION upper_nibble_carry");
    
    // carry_in_set
    // Set C through PSW write
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_ADDITION carry_in_set");
    
    // Test 4: Logical operations
    // not_operation
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS not_operation");
    
    // or_operation
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_1, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS or_operation");
    
    // and_operation
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_1_0, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS and_operation");
    
    // xor_operation
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_1_1, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS xor_operation");
    
    // Test 5: Shift/Rotate
    // pass_b
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h00, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_shift();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_SHIFT_ROTATE pass_b");
    
    // swap_nibbles
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_1, 8'hAB, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_shift();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_SHIFT_ROTATE swap_nibbles");
    
    // shift_right
    // Set C through PSW write
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_1_0, 8'h80, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_shift();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_SHIFT_ROTATE shift_right");
    
    // shift_left
    // Set C through PSW write
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_1_1, 8'h01, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_shift();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_SHIFT_ROTATE shift_left");
    
    // Test 6: Bit manipulation
    // Test all bit masks - set
    for (int i = 0; i < 8; i++) begin
        set_inputs(12'b0_0_0_0_0_0_1_1_0_0_0_0, 8'h00, 8'h00, 1, 0);
        ALU_Op[2:0] = i;
        ALU_Op[3] = 1; // set bit
        wait_and_sample();
        A = DI; B = 8'h00; Y = B;
        compute_bit_manip();
        compute_expected_DO();
        compute_expected_flags();
        check_outputs($sformatf("REQ_ALU_BIT_MANIPULATION bit%d_mask set", i));
    end
    
    // Test clear bit
    for (int i = 0; i < 8; i++) begin
        set_inputs(12'b0_0_0_0_0_0_1_1_0_0_0_0, 8'hFF, 8'h00, 1, 0);
        ALU_Op[2:0] = i;
        ALU_Op[3] = 0; // clear bit
        wait_and_sample();
        A = DI; B = 8'h00; Y = B;
        compute_bit_manip();
        compute_expected_DO();
        compute_expected_flags();
        check_outputs($sformatf("REQ_ALU_BIT_MANIPULATION bit%d_mask clear", i));
    end
    
    // Test 7: Bit test
    // test_set_bit_present
    set_inputs(12'b0_0_0_0_0_0_0_1_1_0_0_0, 8'h08, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    if (g !== expected_g) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present: g mismatch");
    
    // test_set_bit_absent
    set_inputs(12'b0_0_0_0_0_0_0_1_1_0_0_0, 8'h00, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    if (g !== expected_g) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent: g mismatch");
    
    // test_clear_bit_present
    set_inputs(12'b0_0_0_0_0_0_0_1_1_0_0_0, 8'h00, 8'h00, 1, 0);
    ALU_Op[3] = 0; // clear test
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    if (g !== expected_g) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present: g mismatch");
    
    // test_clear_bit_absent
    set_inputs(12'b0_0_0_0_0_0_0_1_1_0_0_0, 8'h08, 8'h00, 1, 0);
    ALU_Op[3] = 0; // clear test
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    if (g !== expected_g) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent: g mismatch");
    
    // no_test
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h08, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    if (g !== expected_g) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] no_test: g mismatch");
    
    // Test 8: Output selection
    // output_addition (D_Sel = 00)
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h05, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_addition();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_addition");
    
    // output_logical (D_Sel = 01)
    set_inputs(12'b0_0_0_0_0_0_0_1_0_0_0_0, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_logical();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_logical");
    
    // output_shift (D_Sel = 10)
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_0_0, 8'hAB, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_shift();
    compute_expected_DO();
    compute_expected_flags();
    expected_g = 0;
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_shift");
    
    // output_bit_manip (D_Sel = 11)
    set_inputs(12'b0_0_0_0_0_0_1_1_0_0_0_0, 8'h00, 8'h00, 1, 0);
    wait_and_sample();
    A = DI; B = 8'h00; Y = B;
    compute_bit_manip();
    compute_expected_DO();
    compute_expected_flags();
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_bit_manip");
    
    // Test 9: W register update
    // write_enabled
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_0_0_0_1_0_0, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    expected_W = DO;
    if (W !== expected_W) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W not updated");
    
    // write_disabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'hAA, 8'h00, 1, 0);
    wait_and_sample();
    if (W !== expected_W) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_disabled: W changed");
    
    // clock_disabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_1_0_0, 8'hAA, 8'h00, 0, 0);
    wait_and_sample();
    if (W !== expected_W) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] clock_disabled: W changed");
    
    // Test 10: Zero flag
    // zero_test_zero_result
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_0_0, 8'h00, 8'h00, 1, 0);
    wait_and_sample();
    if (Z !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] zero_test_zero_result: Z not set");
    
    // zero_test_nonzero_result
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_0_0, 8'h01, 8'h00, 1, 0);
    wait_and_sample();
    if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result: Z not clear");
    
    // psw_write_enabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h04, 8'h00, 1, 1);
    wait_and_sample();
    if (Z !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled: Z not set from DO[2]");
    
    // psw_write_disabled
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h04, 8'h00, 1, 0);
    wait_and_sample();
    if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_disabled: Z changed");
    
    // clock_disabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h04, 8'h00, 0, 1);
    wait_and_sample();
    if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] clock_disabled: Z changed");
    
    // Test 11: Digit carry flag
    // digit_carry_selected
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_0_0, 8'h0F, 8'h00, 1, 0);
    wait_and_sample();
    if (DC !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected: DC not set");
    
    // psw_write_enabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h02, 8'h00, 1, 1);
    wait_and_sample();
    if (DC !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled: DC not set from DO[1]");
    
    // psw_write_disabled
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h02, 8'h00, 1, 0);
    wait_and_sample();
    if (DC !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] psw_write_disabled: DC changed");
    
    // clock_disabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h02, 8'h00, 0, 1);
    wait_and_sample();
    if (DC !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] clock_disabled: DC changed");
    
    // Test 12: Carry flag
    // carry_from_addition
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_0_0, 8'hF0, 8'h00, 1, 0);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_addition: C not set");
    
    // psw_write_enabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    // psw_write_disabled
    apply_reset();
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 0);
    wait_and_sample();
    if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_disabled: C changed");
    
    // clock_disabled
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 0, 1);
    wait_and_sample();
    if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] clock_disabled: C changed");
    
    // carry_from_shift_right
    // Set C through PSW write
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_1_0, 8'h80, 8'h00, 1, 0);
    wait_and_sample();
    if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_shift_right: C not set from A[0]");
    
    // carry_from_shift_left
    // Set C through PSW write
    set_inputs(12'b0_0_0_0_0_0_0_0_0_0_0_0, 8'h01, 8'h00, 1, 1);
    wait_and_sample();
    if (C !== 1'b1) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] psw_write_enabled: C not set from DO[0]");
    
    set_inputs(12'b0_0_0_0_0_0_1_0_0_0_1_1, 8'h01, 8'h00, 1, 0);
    wait_and_sample();
    if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] carry_from_shift_left: C not set from A[7]");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
