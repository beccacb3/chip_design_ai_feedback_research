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
logic A_Sel, B_Sel, B_Inv, C_In;
logic [1:0] LU_Op, S_Sel;
logic [1:0] D_Sel;
logic WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir;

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

// Task to apply reset
task apply_reset();
begin
    Rst = 1;
    CE = 0;
    WE_PSW = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    @(posedge Clk);
    #1;
    Rst = 0;
    #1;
end
endtask

// Task to wait for clock edge and sample
task wait_clk();
begin
    @(posedge Clk);
    #1;
end
endtask

// Task to set ALU_Op fields
task set_alu_op(
    input logic [1:0] lu_op,
    input logic [1:0] s_sel,
    input logic [1:0] d_sel,
    input logic we_w,
    input logic z_sel,
    input logic dc_sel,
    input logic c_sel,
    input logic s_dir,
    input logic tst,
    input logic set,
    input logic [2:0] bit_sel,
    input logic a_sel,
    input logic b_sel,
    input logic b_inv,
    input logic c_in
);
begin
    ALU_Op[1:0] = lu_op;
    ALU_Op[3:2] = {set, bit_sel[0]}; // Actually bit_sel is 3 bits, need to map properly
    // Reconstruct ALU_Op properly
    ALU_Op = 12'h000;
    ALU_Op[1:0] = lu_op;
    ALU_Op[3:2] = {set, bit_sel[0]};
    ALU_Op[5:4] = {z_sel, dc_sel};
    ALU_Op[7:6] = d_sel;
    ALU_Op[8] = tst;
    ALU_Op[9] = we_w;
    ALU_Op[10] = s_dir;
    ALU_Op[11] = c_sel;
    // Note: A_Sel, B_Sel, B_Inv, C_In are not directly in ALU_Op per spec
    // They are internal signals, we'll drive them via testbench logic
end
endtask

// Task to compute expected values
task compute_expected();
begin
    // Operand selection
    A = A_Sel ? KI : DI;
    B = B_Sel ? W : 8'h00;
    Y = B_Inv ? ~B : B;
    
    // Addition
    {C7, X} = A + Y + C_In;
    C3 = (A[3:0] + Y[3:0] + C_In) > 4'hF;
    
    // Logical operations
    case (LU_Op)
        2'b00: V = ~A;
        2'b01: V = A | B;
        2'b10: V = A & B;
        2'b11: V = A ^ B;
    endcase
    
    // Shift/rotate
    case (S_Sel)
        2'b00: S = B;
        2'b01: S = {A[3:0], A[7:4]};
        2'b10: S = {C, A[7:1]};
        2'b11: S = {A[6:0], C};
    endcase
    
    // Bit manipulation
    Bit = ALU_Op[2:0];
    Msk = 8'h01 << Bit;
    Set = ALU_Op[3];
    U = Set ? (DI | Msk) : (DI & ~Msk);
    
    // Output selection
    case (D_Sel)
        2'b00: exp_DO = X;
        2'b01: exp_DO = V;
        2'b10: exp_DO = S;
        2'b11: exp_DO = U;
    endcase
    
    // W register
    if (Rst) exp_W = 8'h00;
    else if (CE && WE_W) exp_W = exp_DO;
    else exp_W = W;
    
    // Z flag
    if (Rst) exp_Z = 0;
    else if (CE && Z_Sel) exp_Z = (exp_DO == 8'h00);
    else if (CE && WE_PSW) exp_Z = DO[2];
    else exp_Z = Z;
    
    // DC flag
    if (Rst) exp_DC = 0;
    else if (CE && DC_Sel) exp_DC = C3;
    else if (CE && WE_PSW) exp_DC = DO[1];
    else exp_DC = DC;
    
    // C flag
    if (Rst) exp_C = 0;
    else if (CE && C_Sel) begin
        case (D_Sel)
            2'b00: exp_C = C7;
            2'b10: exp_C = S_Dir ? A[7] : A[0];
            default: exp_C = C;
        endcase
    end
    else if (CE && WE_PSW) exp_C = DO[0];
    else exp_C = C;
end
endtask

// Task to check outputs
task check_outputs(input string test_name);
begin
    if (DO !== exp_DO) $fatal(1, "FAIL [%s]: DO mismatch. Expected %02h, got %02h", test_name, exp_DO, DO);
    if (W !== exp_W) $fatal(1, "FAIL [%s]: W mismatch. Expected %02h, got %02h", test_name, exp_W, W);
    if (Z !== exp_Z) $fatal(1, "FAIL [%s]: Z mismatch. Expected %0b, got %0b", test_name, exp_Z, Z);
    if (DC !== exp_DC) $fatal(1, "FAIL [%s]: DC mismatch. Expected %0b, got %0b", test_name, exp_DC, DC);
    if (C !== exp_C) $fatal(1, "FAIL [%s]: C mismatch. Expected %0b, got %0b", test_name, exp_C, C);
end
endtask

// Test procedure
initial begin
    // Initialize signals
    Rst = 0; CE = 0; WE_PSW = 0; ALU_Op = 12'h000; DI = 8'h00; KI = 8'h00;
    
    // Test 1: Reset
    apply_reset();
    exp_DO = 8'h00; exp_W = 8'h00; exp_Z = 0; exp_DC = 0; exp_C = 0;
    check_outputs("REQ_ALU_OUTPUT_SELECTION reset_active");
    check_outputs("REQ_ALU_W_REGISTER_UPDATE reset_active");
    check_outputs("REQ_ALU_ZERO_FLAG reset_active");
    check_outputs("REQ_ALU_DIGIT_CARRY_FLAG reset_active");
    check_outputs("REQ_ALU_CARRY_FLAG reset_active");
    
    // Test operand selection [REQ_ALU_OPERAND_SELECTION]
    // a_sel_immediate
    CE = 1; WE_PSW = 0;
    A_Sel = 1; B_Sel = 0; B_Inv = 0; C_In = 0;
    LU_Op = 2'b10; // AND
    S_Sel = 2'b00; D_Sel = 2'b01; // output V
    WE_W = 0; Z_Sel = 0; DC_Sel = 0; C_Sel = 0; S_Dir = 0;
    Tst = 0; Set = 0; Bit = 3'b000;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    DI = 8'h0F; KI = 8'hF0; W = 8'h00;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION a_sel_immediate");
    
    // a_sel_data_input
    A_Sel = 0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION a_sel_data_input");
    
    // b_sel_w_register
    B_Sel = 1; W = 8'hAA;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION b_sel_w_register");
    
    // b_sel_zero
    B_Sel = 0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION b_sel_zero");
    
    // b_inverted
    B_Inv = 1;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION b_inverted");
    
    // b_not_inverted
    B_Inv = 0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OPERAND_SELECTION b_not_inverted");
    
    // Test addition [REQ_ALU_ADDITION]
    // lower_nibble_add
    A_Sel = 1; B_Sel = 1; B_Inv = 0; C_In = 0;
    LU_Op = 2'b00; S_Sel = 2'b00; D_Sel = 2'b00; // output X
    WE_W = 0; Z_Sel = 0; DC_Sel = 0; C_Sel = 0; S_Dir = 0;
    Tst = 0; Set = 0; Bit = 3'b000;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    KI = 8'h01; W = 8'h02;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ADDITION lower_nibble_add");
    
    // lower_nibble_carry
    KI = 8'h0F; W = 8'h01;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ADDITION lower_nibble_carry");
    
    // upper_nibble_add
    KI = 8'h10; W = 8'h20;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ADDITION upper_nibble_add");
    
    // upper_nibble_carry
    KI = 8'hF0; W = 8'h10;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ADDITION upper_nibble_carry");
    
    // carry_in_set
    C_In = 1;
    KI = 8'h01; W = 8'h01;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ADDITION carry_in_set");
    C_In = 0;
    
    // Test logical operations [REQ_ALU_LOGICAL_OPERATIONS]
    // not_operation
    LU_Op = 2'b00; D_Sel = 2'b01; // output V
    A_Sel = 1; B_Sel = 0; B_Inv = 0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    KI = 8'h0F;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS not_operation");
    
    // or_operation
    LU_Op = 2'b01; B_Sel = 1; W = 8'hF0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS or_operation");
    
    // and_operation
    LU_Op = 2'b10; KI = 8'h0F; W = 8'hF0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS and_operation");
    
    // xor_operation
    LU_Op = 2'b11; KI = 8'h0F; W = 8'hF0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_LOGICAL_OPERATIONS xor_operation");
    
    // Test shift/rotate [REQ_ALU_SHIFT_ROTATE]
    // pass_b
    S_Sel = 2'b00; D_Sel = 2'b10; // output S
    B_Sel = 1; W = 8'hA5;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_SHIFT_ROTATE pass_b");
    
    // swap_nibbles
    S_Sel = 2'b01; A_Sel = 1; KI = 8'hA5;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_SHIFT_ROTATE swap_nibbles");
    
    // shift_right
    S_Sel = 2'b10; C = 1; KI = 8'h80;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_SHIFT_ROTATE shift_right");
    
    // shift_left
    S_Sel = 2'b11; C = 0; KI = 8'h01;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_SHIFT_ROTATE shift_left");
    
    // Test bit manipulation [REQ_ALU_BIT_MANIPULATION]
    // Test all bit masks
    for (int i = 0; i < 8; i++) begin
        Bit = i[2:0];
        Set = 1; D_Sel = 2'b11; // output U
        set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
        DI = 8'h00;
        compute_expected();
        wait_clk();
        $sformat(test_name, "REQ_ALU_BIT_MANIPULATION bit%d_mask", i);
        check_outputs(test_name);
        
        // Test clear bit
        Set = 0;
        DI = 8'hFF;
        compute_expected();
        wait_clk();
        $sformat(test_name, "REQ_ALU_BIT_MANIPULATION clear_bit%d", i);
        check_outputs(test_name);
    end
    
    // Test set_bit and clear_bit
    Set = 1; Bit = 3'b101; DI = 8'h00;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_BIT_MANIPULATION set_bit");
    
    Set = 0; DI = 8'hFF;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_BIT_MANIPULATION clear_bit");
    
    // Test bit test [REQ_ALU_BIT_TEST]
    // test_set_bit_present
    Tst = 1; Set = 1; Bit = 3'b010; DI = 8'h04;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST test_set_bit_present]: g expected 1, got %0b", g);
    
    // test_set_bit_absent
    DI = 8'h00;
    compute_expected();
    wait_clk();
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST test_set_bit_absent]: g expected 0, got %0b", g);
    
    // test_clear_bit_present
    Set = 0; DI = 8'h00;
    compute_expected();
    wait_clk();
    if (g !== 1) $fatal(1, "FAIL [REQ_ALU_BIT_TEST test_clear_bit_present]: g expected 1, got %0b", g);
    
    // test_clear_bit_absent
    DI = 8'h04;
    compute_expected();
    wait_clk();
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST test_clear_bit_absent]: g expected 0, got %0b", g);
    
    // no_test
    Tst = 0;
    compute_expected();
    wait_clk();
    if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST no_test]: g expected 0, got %0b", g);
    
    // Test output selection [REQ_ALU_OUTPUT_SELECTION]
    // output_addition
    D_Sel = 2'b00; A_Sel = 1; B_Sel = 1; B_Inv = 0; C_In = 0;
    KI = 8'h01; W = 8'h02;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_addition");
    
    // output_logical
    D_Sel = 2'b01; LU_Op = 2'b10; KI = 8'h0F; W = 8'hF0;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_logical");
    
    // output_shift
    D_Sel = 2'b10; S_Sel = 2'b01; KI = 8'hA5;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_shift");
    
    // output_bit_manip
    D_Sel = 2'b11; Set = 1; Bit = 3'b000; DI = 8'h00;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_OUTPUT_SELECTION output_bit_manip");
    
    // Test W register update [REQ_ALU_W_REGISTER_UPDATE]
    // write_enabled
    WE_W = 1; CE = 1; D_Sel = 2'b00; KI = 8'h55; W = 8'h00;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_W_REGISTER_UPDATE write_enabled");
    
    // write_disabled
    WE_W = 0; W = 8'hAA;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_W_REGISTER_UPDATE write_disabled");
    
    // clock_disabled
    CE = 0; W = 8'hBB;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_W_REGISTER_UPDATE clock_disabled");
    CE = 1;
    
    // Test zero flag [REQ_ALU_ZERO_FLAG]
    // psw_write_enabled
    WE_PSW = 1; Z_Sel = 0; DO = 8'h04; // DO[2] = 1
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ZERO_FLAG psw_write_enabled");
    
    // psw_write_disabled
    WE_PSW = 0; Z = 0;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ZERO_FLAG psw_write_disabled");
    
    // clock_disabled
    CE = 0; Z = 1;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ZERO_FLAG clock_disabled");
    CE = 1;
    
    // zero_test_zero_result
    Z_Sel = 1; D_Sel = 2'b00; KI = 8'h00; W = 8'h00;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ZERO_FLAG zero_test_zero_result");
    
    // zero_test_nonzero_result
    KI = 8'h01;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_ZERO_FLAG zero_test_nonzero_result");
    
    // Test digit carry flag [REQ_ALU_DIGIT_CARRY_FLAG]
    // digit_carry_selected
    DC_Sel = 1; Z_Sel = 1; D_Sel = 2'b00; KI = 8'h0F; W = 8'h01;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_DIGIT_CARRY_FLAG digit_carry_selected");
    
    // psw_write_enabled
    DC_Sel = 0; WE_PSW = 1; DO = 8'h02; // DO[1] = 1
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_DIGIT_CARRY_FLAG psw_write_enabled");
    
    // psw_write_disabled
    WE_PSW = 0; DC = 0;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_DIGIT_CARRY_FLAG psw_write_disabled");
    
    // clock_disabled
    CE = 0; DC = 1;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_DIGIT_CARRY_FLAG clock_disabled");
    CE = 1;
    
    // Test carry flag [REQ_ALU_CARRY_FLAG]
    // carry_from_addition
    C_Sel = 1; D_Sel = 2'b00; KI = 8'hF0; W = 8'h10;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG carry_from_addition");
    
    // psw_write_enabled
    C_Sel = 0; WE_PSW = 1; DO = 8'h01; // DO[0] = 1
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG psw_write_enabled");
    
    // psw_write_disabled
    WE_PSW = 0; C = 0;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG psw_write_disabled");
    
    // clock_disabled
    CE = 0; C = 1;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG clock_disabled");
    CE = 1;
    
    // carry_from_shift_right
    C_Sel = 1; D_Sel = 2'b10; S_Sel = 2'b10; S_Dir = 0; KI = 8'h80;
    set_alu_op(LU_Op, S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, Tst, Set, Bit, A_Sel, B_Sel, B_Inv, C_In);
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG carry_from_shift_right");
    
    // carry_from_shift_left
    S_Sel = 2'b11; S_Dir = 1; KI = 8'h01;
    compute_expected();
    wait_clk();
    check_outputs("REQ_ALU_CARRY_FLAG carry_from_shift_left");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
