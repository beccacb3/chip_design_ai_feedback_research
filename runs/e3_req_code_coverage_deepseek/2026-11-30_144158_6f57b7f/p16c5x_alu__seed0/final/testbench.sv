`timescale 1ns/1ps

module tb_P16C5x_ALU;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
wire [7:0] DO;
wire Z_Tst, g;
wire [7:0] W;
wire Z, DC, C;

// Testbench control
logic [7:0] expected_DO, expected_W;
logic expected_Z, expected_DC, expected_C;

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

// Task to apply reset and verify reset state
task apply_reset();
    begin
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1; // Allow DUT to settle after clock edge
        // Check reset values while reset is still asserted
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: reset DO mismatch. Expected 00, got %02h", DO);
        if (W !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: reset W mismatch. Expected 00, got %02h", W);
        if (Z !== 0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: reset Z mismatch. Expected 0, got %0b", Z);
        if (DC !== 0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: reset DC mismatch. Expected 0, got %0b", DC);
        if (C !== 0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: reset C mismatch. Expected 0, got %0b", C);
        Rst = 0;
        #1;
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
    end
endtask

// Task to check all outputs
task check_outputs(input string test_name);
    begin
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL [%s]: DO mismatch. Expected %02h, got %02h", test_name, expected_DO, DO);
        end
        if (W !== expected_W) begin
            $fatal(1, "FAIL [%s]: W mismatch. Expected %02h, got %02h", test_name, expected_W, W);
        end
        if (Z !== expected_Z) begin
            $fatal(1, "FAIL [%s]: Z mismatch. Expected %0b, got %0b", test_name, expected_Z, Z);
        end
        if (DC !== expected_DC) begin
            $fatal(1, "FAIL [%s]: DC mismatch. Expected %0b, got %0b", test_name, expected_DC, DC);
        end
        if (C !== expected_C) begin
            $fatal(1, "FAIL [%s]: C mismatch. Expected %0b, got %0b", test_name, expected_C, C);
        end
    end
endtask

// Task to apply one clock cycle with given inputs and wait for output to settle
task apply_inputs(input logic rst, input logic ce, input logic [11:0] alu_op, 
                  input logic we_psw, input logic [7:0] di, input logic [7:0] ki);
    begin
        Rst = rst;
        CE = ce;
        ALU_Op = alu_op;
        WE_PSW = we_psw;
        DI = di;
        KI = ki;
        @(posedge Clk);
        #1; // Allow DUT to settle after clock edge
    end
endtask

// Test REQ_ALU_OPERAND_SELECTION
task test_operand_selection();
    begin
        logic [7:0] A, B, Y;
        logic [7:0] expected_X;
        logic C3, C7;
        logic [8:0] sum_temp;
        
        // a_sel_immediate: A_Sel=0 (ALU_Op[11]=0), B_Sel=0 (ALU_Op[10]=0), B_Inv=0 (ALU_Op[9]=0)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, no invert, add
        DI = 8'h00; KI = 8'h05;
        expected_W = 8'h00;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("a_sel_immediate");
        
        // a_sel_data_input: A_Sel=1 (ALU_Op[11]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b100000000000; // A=DI, B=W, no invert, add
        DI = 8'h0A; KI = 8'h00;
        expected_W = 8'h00;
        @(posedge Clk);
        #1;
        A = DI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("a_sel_data_input");
        
        // b_sel_w_register: B_Sel=0 (ALU_Op[10]=0)
        apply_reset();
        // First set W to known value
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // A=KI, B=W, no invert, add, WE_W=1 (ALU_Op[9]=1)
        DI = 8'h00; KI = 8'h03;
        @(posedge Clk);
        #1;
        expected_W = 8'h03;
        check_outputs("set_w_for_b_sel");
        
        // Now test B=W
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, no invert, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("b_sel_w_register");
        
        // b_sel_zero: B_Sel=1 (ALU_Op[10]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b001000000000; // A=KI, B=0, no invert, add
        DI = 8'h00; KI = 8'h07;
        @(posedge Clk);
        #1;
        A = KI; B = 8'h00; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("b_sel_zero");
        
        // b_inverted: B_Inv=1 (ALU_Op[9]=1)
        apply_reset();
        // Set W first
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // A=KI, B=W, no invert, add, WE_W=1
        DI = 8'h00; KI = 8'h03;
        @(posedge Clk);
        #1;
        expected_W = 8'h03;
        
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100000000; // A=KI, B=W, invert, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = ~B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("b_inverted");
        
        // b_not_inverted: B_Inv=0 (ALU_Op[9]=0)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, no invert, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("b_not_inverted");
    end
endtask

// Test REQ_ALU_ADDITION
task test_addition();
    begin
        logic [7:0] A, B, Y;
        logic [7:0] expected_X;
        logic C3, C7;
        logic [8:0] sum_temp;
        
        // lower_nibble_add: no carry from lower nibble
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("lower_nibble_add");
        
        // lower_nibble_carry: carry from lower nibble
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, add
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("lower_nibble_carry");
        
        // upper_nibble_add: no carry from upper nibble
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, add
        DI = 8'h00; KI = 8'h10;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("upper_nibble_add");
        
        // upper_nibble_carry: carry from upper nibble
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, add
        DI = 8'h00; KI = 8'hF0;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("upper_nibble_carry");
        
        // carry_in_set: C_In=1 (ALU_Op[8]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000001000000; // A=KI, B=W, add with carry in
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y + 1;
        C7 = sum_temp[8];
        expected_X = sum_temp[7:0];
        C3 = (A[3:0] + Y[3:0] + 1) > 4'hF;
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("carry_in_set");
    end
endtask

// Test REQ_ALU_LOGICAL_OPERATIONS
task test_logical_operations();
    begin
        logic [7:0] A, B, Y;
        logic [7:0] expected_V;
        
        // not_operation: LU_Op=00 (ALU_Op[1:0]=00)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // A=KI, B=W, LU_Op=00
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_V = ~A;
        expected_DO = expected_V;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("not_operation");
        
        // or_operation: LU_Op=01 (ALU_Op[1:0]=01)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000001; // A=KI, B=W, LU_Op=01
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_V = A | Y;
        expected_DO = expected_V;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("or_operation");
        
        // and_operation: LU_Op=10 (ALU_Op[1:0]=10)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000010; // A=KI, B=W, LU_Op=10
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_V = A & Y;
        expected_DO = expected_V;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("and_operation");
        
        // xor_operation: LU_Op=11 (ALU_Op[1:0]=11)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000011; // A=KI, B=W, LU_Op=11
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_V = A ^ Y;
        expected_DO = expected_V;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("xor_operation");
    end
endtask

// Test REQ_ALU_SHIFT_ROTATE
task test_shift_rotate();
    begin
        logic [7:0] A, B, Y;
        logic [7:0] expected_S;
        
        // pass_b: S_Sel=00 (ALU_Op[1:0]=00)
        apply_reset();
        // Set W first
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // A=KI, B=W, add, WE_W=1
        DI = 8'h00; KI = 8'h3C;
        @(posedge Clk);
        #1;
        expected_W = 8'h3C;
        
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // S_Sel=00
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_S = B;
        expected_DO = expected_S;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("pass_b");
        
        // swap_nibbles: S_Sel=01 (ALU_Op[1:0]=01)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000001; // S_Sel=01
        DI = 8'h00; KI = 8'h3C;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_S = {A[3:0], A[7:4]};
        expected_DO = expected_S;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("swap_nibbles");
        
        // shift_right: S_Sel=10 (ALU_Op[1:0]=10), S_Dir=0 (ALU_Op[3]=0)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000010; // S_Sel=10, S_Dir=0
        DI = 8'h00; KI = 8'h80;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_S = {C, A[7:1]};
        expected_DO = expected_S;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("shift_right");
        
        // shift_left: S_Sel=11 (ALU_Op[1:0]=11), S_Dir=1 (ALU_Op[3]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000001011; // S_Sel=11, S_Dir=1
        DI = 8'h00; KI = 8'h01;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_S = {A[6:0], C};
        expected_DO = expected_S;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("shift_left");
    end
endtask

// Test REQ_ALU_BIT_MANIPULATION
task test_bit_manipulation();
    begin
        logic [7:0] expected_U;
        logic [7:0] expected_Msk;
        logic [2:0] bit_sel;
        logic set_bit;
        
        // Test all bit positions
        for (int i = 0; i < 8; i++) begin
            bit_sel = i[2:0];
            set_bit = 1; // Set operation
            
            apply_reset();
            CE = 1; WE_PSW = 0;
            ALU_Op = {4'b0000, set_bit, 3'b000, bit_sel}; // Set bit
            DI = 8'h00; KI = 8'h00;
            @(posedge Clk);
            #1;
            expected_Msk = 8'h01 << i;
            expected_U = DI | expected_Msk;
            expected_DO = expected_U;
            expected_Z = 0; expected_DC = 0; expected_C = 0;
            case (i)
                0: check_outputs("bit0_mask");
                1: check_outputs("bit1_mask");
                2: check_outputs("bit2_mask");
                3: check_outputs("bit3_mask");
                4: check_outputs("bit4_mask");
                5: check_outputs("bit5_mask");
                6: check_outputs("bit6_mask");
                7: check_outputs("bit7_mask");
            endcase
        end
        
        // set_bit: Set=1 (ALU_Op[3]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000001000; // Set bit 0
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_U = DI | expected_Msk;
        expected_DO = expected_U;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("set_bit");
        
        // clear_bit: Set=0 (ALU_Op[3]=0)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // Clear bit 0
        DI = 8'hFF; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_U = DI & ~expected_Msk;
        expected_DO = expected_U;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("clear_bit");
    end
endtask

// Test REQ_ALU_BIT_TEST
task test_bit_test();
    begin
        logic [7:0] expected_Msk;
        logic expected_g;
        
        // test_set_bit_present: Tst=1, Set=1, bit present
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100001000; // Tst=1, Set=1, bit 0
        DI = 8'h01; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_g = (DI & expected_Msk) != 0;
        if (g !== expected_g) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_set_bit_present g mismatch");
        expected_DO = 8'h00; // D_Sel=00, but Tst doesn't affect DO
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("test_set_bit_present");
        
        // test_set_bit_absent: Tst=1, Set=1, bit absent
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100001000; // Tst=1, Set=1, bit 0
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_g = (DI & expected_Msk) != 0;
        if (g !== expected_g) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_set_bit_absent g mismatch");
        expected_DO = 8'h00;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("test_set_bit_absent");
        
        // test_clear_bit_present: Tst=1, Set=0, bit present
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100000000; // Tst=1, Set=0, bit 0
        DI = 8'h01; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_g = (DI & expected_Msk) == 0;
        if (g !== expected_g) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_clear_bit_present g mismatch");
        expected_DO = 8'h00;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("test_clear_bit_present");
        
        // test_clear_bit_absent: Tst=1, Set=0, bit absent
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100000000; // Tst=1, Set=0, bit 0
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Msk = 8'h01;
        expected_g = (DI & expected_Msk) == 0;
        if (g !== expected_g) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: test_clear_bit_absent g mismatch");
        expected_DO = 8'h00;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("test_clear_bit_absent");
        
        // no_test: Tst=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000001000; // Tst=0, Set=1, bit 0
        DI = 8'h01; KI = 8'h00;
        @(posedge Clk);
        #1;
        if (g !== 0) $fatal(1, "FAIL [REQ_ALU_BIT_TEST]: no_test g mismatch");
        expected_DO = 8'h01; // U = DI | mask
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("no_test");
    end
endtask

// Test REQ_ALU_OUTPUT_SELECTION
task test_output_selection();
    begin
        logic [7:0] A, B, Y;
        logic [7:0] expected_X, expected_V, expected_S, expected_U;
        logic [8:0] sum_temp;
        
        // reset_active
        apply_reset();
        if (DO !== 8'h00) $fatal(1, "FAIL [REQ_ALU_OUTPUT_SELECTION]: reset_active DO mismatch");
        
        // output_addition: D_Sel=00 (ALU_Op[7:6]=00)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // D_Sel=00, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        expected_X = sum_temp[7:0];
        expected_DO = expected_X;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("output_addition");
        
        // output_logical: D_Sel=01 (ALU_Op[7:6]=01)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000100000001; // D_Sel=01, OR
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_V = A | Y;
        expected_DO = expected_V;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("output_logical");
        
        // output_shift: D_Sel=10 (ALU_Op[7:6]=10)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b001000000010; // D_Sel=10, shift right
        DI = 8'h00; KI = 8'h80;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_S = {C, A[7:1]};
        expected_DO = expected_S;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("output_shift");
        
        // output_bit_manip: D_Sel=11 (ALU_Op[7:6]=11)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b001100001000; // D_Sel=11, set bit 0
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_U = DI | 8'h01;
        expected_DO = expected_U;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("output_bit_manip");
    end
endtask

// Test REQ_ALU_W_REGISTER_UPDATE
task test_w_register_update();
    begin
        // reset_active
        apply_reset();
        if (W !== 8'h00) $fatal(1, "FAIL [REQ_ALU_W_REGISTER_UPDATE]: reset_active W mismatch");
        
        // write_enabled: WE_W=1 (ALU_Op[9]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // WE_W=1, add
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        expected_W = 8'h05;
        expected_DO = 8'h05;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("write_enabled");
        
        // write_disabled: WE_W=0 (ALU_Op[9]=0)
        apply_reset();
        // Set W first
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // WE_W=1
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        expected_W = 8'h05;
        
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // WE_W=0
        DI = 8'h00; KI = 8'h0A;
        @(posedge Clk);
        #1;
        expected_W = 8'h05; // W retains
        expected_DO = 8'h0A;
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("write_disabled");
        
        // clock_disabled: CE=0
        apply_reset();
        // Set W first
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // WE_W=1
        DI = 8'h00; KI = 8'h05;
        @(posedge Clk);
        #1;
        expected_W = 8'h05;
        
        CE = 0; WE_PSW = 0;
        ALU_Op = 12'b010000000000; // WE_W=1 but CE=0
        DI = 8'h00; KI = 8'h0A;
        @(posedge Clk);
        #1;
        expected_W = 8'h05; // W retains
        expected_DO = 8'h05; // DO retains
        expected_Z = 0; expected_DC = 0; expected_C = 0;
        check_outputs("clock_disabled");
    end
endtask

// Test REQ_ALU_ZERO_FLAG
task test_zero_flag();
    begin
        // reset_active
        apply_reset();
        if (Z !== 0) $fatal(1, "FAIL [REQ_ALU_ZERO_FLAG]: reset_active Z mismatch");
        
        // psw_write_enabled: WE_PSW=1, Z_Sel=0, Z=DO[2]
        apply_reset();
        CE = 1; WE_PSW = 1;
        ALU_Op = 12'b000000000000; // Z_Sel=0, add
        DI = 8'h00; KI = 8'h04; // DO[2]=1
        @(posedge Clk);
        #1;
        expected_Z = 1;
        expected_DO = 8'h04;
        expected_DC = 0; expected_C = 0;
        check_outputs("psw_write_enabled");
        
        // psw_write_disabled: WE_PSW=0, Z_Sel=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // Z_Sel=0, add
        DI = 8'h00; KI = 8'h04;
        @(posedge Clk);
        #1;
        expected_Z = 0; // Z retains (was 0 from reset)
        expected_DO = 8'h04;
        expected_DC = 0; expected_C = 0;
        check_outputs("psw_write_disabled");
        
        // clock_disabled: CE=0
        apply_reset();
        CE = 0; WE_PSW = 1;
        ALU_Op = 12'b000000000000;
        DI = 8'h00; KI = 8'h04;
        @(posedge Clk);
        #1;
        expected_Z = 0; // Z retains
        expected_DO = 8'h00; // DO retains
        expected_DC = 0; expected_C = 0;
        check_outputs("clock_disabled");
        
        // zero_test_zero_result: Z_Sel=1, DO=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000010000000; // Z_Sel=1 (ALU_Op[5]=1), add
        DI = 8'h00; KI = 8'h00;
        @(posedge Clk);
        #1;
        expected_Z = 1; // Z_Tst=1 since DO=0
        expected_DO = 8'h00;
        expected_DC = 0; expected_C = 0;
        check_outputs("zero_test_zero_result");
        
        // zero_test_nonzero_result: Z_Sel=1, DO!=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000010000000; // Z_Sel=1, add
        DI = 8'h00; KI = 8'h01;
        @(posedge Clk);
        #1;
        expected_Z = 0; // Z_Tst=0 since DO!=0
        expected_DO = 8'h01;
        expected_DC = 0; expected_C = 0;
        check_outputs("zero_test_nonzero_result");
    end
endtask

// Test REQ_ALU_DIGIT_CARRY_FLAG
task test_digit_carry_flag();
    begin
        logic [7:0] A, B, Y;
        logic C3;
        
        // reset_active
        apply_reset();
        if (DC !== 0) $fatal(1, "FAIL [REQ_ALU_DIGIT_CARRY_FLAG]: reset_active DC mismatch");
        
        // digit_carry_selected: DC_Sel=1 (ALU_Op[5]&ALU_Op[4]=1)
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000011000000; // DC_Sel=1, add
        DI = 8'h00; KI = 8'h0F;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        C3 = (A[3:0] + Y[3:0]) > 4'hF;
        expected_DC = C3;
        expected_DO = 8'h0F;
        expected_Z = 0; expected_C = 0;
        check_outputs("digit_carry_selected");
        
        // psw_write_enabled: WE_PSW=1, DC_Sel=0, DC=DO[1]
        apply_reset();
        CE = 1; WE_PSW = 1;
        ALU_Op = 12'b000000000000; // DC_Sel=0, add
        DI = 8'h00; KI = 8'h02; // DO[1]=1
        @(posedge Clk);
        #1;
        expected_DC = 1;
        expected_DO = 8'h02;
        expected_Z = 0; expected_C = 0;
        check_outputs("psw_write_enabled");
        
        // psw_write_disabled: WE_PSW=0, DC_Sel=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // DC_Sel=0, add
        DI = 8'h00; KI = 8'h02;
        @(posedge Clk);
        #1;
        expected_DC = 0; // DC retains
        expected_DO = 8'h02;
        expected_Z = 0; expected_C = 0;
        check_outputs("psw_write_disabled");
        
        // clock_disabled: CE=0
        apply_reset();
        CE = 0; WE_PSW = 1;
        ALU_Op = 12'b000000000000;
        DI = 8'h00; KI = 8'h02;
        @(posedge Clk);
        #1;
        expected_DC = 0; // DC retains
        expected_DO = 8'h00;
        expected_Z = 0; expected_C = 0;
        check_outputs("clock_disabled");
    end
endtask

// Test REQ_ALU_CARRY_FLAG
task test_carry_flag();
    begin
        logic [7:0] A, B, Y;
        logic C7;
        logic [8:0] sum_temp;
        
        // reset_active
        apply_reset();
        if (C !== 0) $fatal(1, "FAIL [REQ_ALU_CARRY_FLAG]: reset_active C mismatch");
        
        // carry_from_addition: C_Sel=1, addition
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000001000000; // C_Sel=1 (ALU_Op[6]=1), add
        DI = 8'h00; KI = 8'hF0;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        sum_temp = A + Y;
        C7 = sum_temp[8];
        expected_C = C7;
        expected_DO = sum_temp[7:0];
        expected_Z = 0; expected_DC = 0;
        check_outputs("carry_from_addition");
        
        // psw_write_enabled: WE_PSW=1, C_Sel=0, C=DO[0]
        apply_reset();
        CE = 1; WE_PSW = 1;
        ALU_Op = 12'b000000000000; // C_Sel=0, add
        DI = 8'h00; KI = 8'h01; // DO[0]=1
        @(posedge Clk);
        #1;
        expected_C = 1;
        expected_DO = 8'h01;
        expected_Z = 0; expected_DC = 0;
        check_outputs("psw_write_enabled");
        
        // psw_write_disabled: WE_PSW=0, C_Sel=0
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b000000000000; // C_Sel=0, add
        DI = 8'h00; KI = 8'h01;
        @(posedge Clk);
        #1;
        expected_C = 0; // C retains
        expected_DO = 8'h01;
        expected_Z = 0; expected_DC = 0;
        check_outputs("psw_write_disabled");
        
        // clock_disabled: CE=0
        apply_reset();
        CE = 0; WE_PSW = 1;
        ALU_Op = 12'b000000000000;
        DI = 8'h00; KI = 8'h01;
        @(posedge Clk);
        #1;
        expected_C = 0; // C retains
        expected_DO = 8'h00;
        expected_Z = 0; expected_DC = 0;
        check_outputs("clock_disabled");
        
        // carry_from_shift_right: S_Dir=0, shift right
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b001000000010; // D_Sel=10, S_Sel=10, S_Dir=0, C_Sel=1
        DI = 8'h00; KI = 8'h80;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_C = A[0];
        expected_DO = {C, A[7:1]};
        expected_Z = 0; expected_DC = 0;
        check_outputs("carry_from_shift_right");
        
        // carry_from_shift_left: S_Dir=1, shift left
        apply_reset();
        CE = 1; WE_PSW = 0;
        ALU_Op = 12'b001000001011; // D_Sel=10, S_Sel=11, S_Dir=1, C_Sel=1
        DI = 8'h00; KI = 8'h01;
        @(posedge Clk);
        #1;
        A = KI; B = W; Y = B;
        expected_C = A[7];
        expected_DO = {A[6:0], C};
        expected_Z = 0; expected_DC = 0;
        check_outputs("carry_from_shift_left");
    end
endtask

// Main test sequence
initial begin
    $display("Starting P16C5x_ALU tests...");
    
    test_operand_selection();
    $display("Operand selection tests passed");
    
    test_addition();
    $display("Addition tests passed");
    
    test_logical_operations();
    $display("Logical operations tests passed");
    
    test_shift_rotate();
    $display("Shift/rotate tests passed");
    
    test_bit_manipulation();
    $display("Bit manipulation tests passed");
    
    test_bit_test();
    $display("Bit test tests passed");
    
    test_output_selection();
    $display("Output selection tests passed");
    
    test_w_register_update();
    $display("W register update tests passed");
    
    test_zero_flag();
    $display("Zero flag tests passed");
    
    test_digit_carry_flag();
    $display("Digit carry flag tests passed");
    
    test_carry_flag();
    $display("Carry flag tests passed");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
