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

// Testbench control
integer test_count = 0;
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

// Task to apply reset
task apply_reset();
    begin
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
    end
endtask

// Task to wait for clock edge and sample
task wait_and_sample();
    begin
        @(negedge Clk);
        #1;
    end
endtask

// Task to check outputs
task check_outputs(input [7:0] exp_DO, input [7:0] exp_W, input exp_Z, input exp_DC, input exp_C, input string tag);
    begin
        if (DO !== exp_DO) begin
            $display("Time=%0t DO mismatch: expected=%h actual=%h", $time, exp_DO, DO);
            $fatal(1, "FAIL: [%s] DO mismatch", tag);
        end
        if (W !== exp_W) begin
            $display("Time=%0t W mismatch: expected=%h actual=%h", $time, exp_W, W);
            $fatal(1, "FAIL: [%s] W mismatch", tag);
        end
        if (Z !== exp_Z) begin
            $display("Time=%0t Z mismatch: expected=%b actual=%b", $time, exp_Z, Z);
            $fatal(1, "FAIL: [%s] Z mismatch", tag);
        end
        if (DC !== exp_DC) begin
            $display("Time=%0t DC mismatch: expected=%b actual=%b", $time, exp_DC, DC);
            $fatal(1, "FAIL: [%s] DC mismatch", tag);
        end
        if (C !== exp_C) begin
            $display("Time=%0t C mismatch: expected=%b actual=%b", $time, exp_C, C);
            $fatal(1, "FAIL: [%s] C mismatch", tag);
        end
    end
endtask

// Task to set ALU operation and wait
task set_op_and_wait(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
    begin
        ALU_Op = op;
        DI = di;
        KI = ki;
        CE = ce;
        WE_PSW = we_psw;
        wait_and_sample();
    end
endtask

// Test 1: Reset behavior
task test_reset();
    begin
        apply_reset();
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OUTPUT_SELECTION reset_active");
        $display("Test reset passed");
        test_count++;
    end
endtask

// Test 2: Operand selection
task test_operand_selection();
    begin
        apply_reset();
        
        // Set W to 0x12 using WE_W=1 (ALU_Op[9]=1) with B_Inv=0
        // Use ALU_Op=12'h200 but note B_Inv is also ALU_Op[9]
        // To avoid B_Inv, use a different approach: first set W via addition
        // with B_Inv=0 by using ALU_Op[9]=0 and then manually set W
        // Actually, WE_W is ALU_Op[9], so we need to set it. But B_Inv is also ALU_Op[9].
        // The spec says B_Inv is a separate signal, but in the actual DUT it's ALU_Op[9].
        // So when WE_W=1, B_Inv=1. We need to account for this.
        
        // Set W to 0x12: A=KI=0x12, B=0 (B_Sel=1), B_Inv=1 -> Y=~0=0xFF
        // X = 0x12 + 0xFF + 0 = 0x11 (with carry)
        // But we want W=0x12. Let's use a different approach.
        // Use ALU_Op with WE_W=1 and B_Sel=1 (ALU_Op[10]=1) to get B=0
        // B_Inv=1 -> Y=0xFF, X=0x12+0xFF=0x11, not 0x12.
        // Instead, use ALU_Op=12'h200 with B_Sel=0 (B=W=0 initially)
        // B_Inv=1 -> Y=0xFF, X=0x12+0xFF=0x11, not 0x12.
        // The correct way: use ALU_Op=12'h200 with B_Sel=1 (ALU_Op[10]=1)
        // B=0, B_Inv=1 -> Y=0xFF, X=0x12+0xFF=0x11.
        // This doesn't give 0x12. 
        // Let's use a logical operation to set W: NOT A (LU_Op=00)
        // ALU_Op[1:0]=00, D_Sel=01 (ALU_Op[7:6]=01), WE_W=1 (ALU_Op[9]=1)
        // ALU_Op = 12'h240 (D_Sel=01, WE_W=1, LU_Op=00)
        // A=KI=0xED, V=~A=0x12, W=0x12
        set_op_and_wait(12'h240, 8'h00, 8'hED, 1, 0);
        expected_W = 8'h12;
        expected_DO = 8'h12;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION b_sel_w_register");
        
        // a_sel_immediate: A_Sel=0 (ALU_Op[11]=0), A=KI=0x35, B=W=0x12
        // B_Inv=0 (ALU_Op[9]=0), B_Sel=0 (ALU_Op[10]=0)
        // Addition: X = 0x35 + 0x12 = 0x47
        set_op_and_wait(12'h000, 8'h00, 8'h35, 1, 0);
        expected_DO = 8'h47;
        expected_W = 8'h47;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION a_sel_immediate");
        
        // a_sel_data_input: A_Sel=1 (ALU_Op[11]=1), A=DI=0x35
        // B=W=0x47, B_Inv=0, addition: X = 0x35 + 0x47 = 0x7C
        set_op_and_wait(12'h800, 8'h35, 8'h00, 1, 0);
        expected_DO = 8'h7C;
        expected_W = 8'h7C;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION a_sel_data_input");
        
        // b_sel_zero: B_Sel=1 (ALU_Op[10]=1), B=0
        // A=DI=0x35, B=0, B_Inv=0, addition: X = 0x35 + 0 = 0x35
        set_op_and_wait(12'h400, 8'h35, 8'h00, 1, 0);
        expected_DO = 8'h35;
        expected_W = 8'h35;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION b_sel_zero");
        
        // b_inverted: B_Inv=1 (ALU_Op[9]=1), B=W=0x35, Y=~0x35=0xCA
        // A=DI=0x35, addition: X = 0x35 + 0xCA = 0xFF (with carry)
        set_op_and_wait(12'h200, 8'h35, 8'h00, 1, 0);
        expected_DO = 8'hFF;
        expected_W = 8'hFF;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION b_inverted");
        
        // b_not_inverted: B_Inv=0 (ALU_Op[9]=0), B=W=0xFF
        // A=KI=0x01, addition: X = 0x01 + 0xFF = 0x00 (with carry)
        set_op_and_wait(12'h000, 8'h00, 8'h01, 1, 0);
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 1;
        expected_DC = 1;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OPERAND_SELECTION b_not_inverted");
        
        $display("Test operand selection passed");
        test_count++;
    end
endtask

// Test 3: Addition
task test_addition();
    begin
        apply_reset();
        
        // Set W to 0x05 using NOT A
        set_op_and_wait(12'h240, 8'h00, 8'hFA, 1, 0);
        expected_W = 8'h05;
        expected_DO = 8'h05;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION lower_nibble_add");
        
        // lower_nibble_add: 0x05 + 0x03 = 0x08
        set_op_and_wait(12'h000, 8'h00, 8'h03, 1, 0);
        expected_DO = 8'h08;
        expected_W = 8'h08;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION lower_nibble_add");
        
        // Set W to 0x09
        set_op_and_wait(12'h240, 8'h00, 8'hF6, 1, 0);
        expected_W = 8'h09;
        expected_DO = 8'h09;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION lower_nibble_carry");
        
        // lower_nibble_carry: 0x09 + 0x01 = 0x0A, DC=1
        set_op_and_wait(12'h000, 8'h00, 8'h01, 1, 0);
        expected_DO = 8'h0A;
        expected_W = 8'h0A;
        expected_Z = 0;
        expected_DC = 1;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION lower_nibble_carry");
        
        // Set W to 0x10
        set_op_and_wait(12'h240, 8'h00, 8'hEF, 1, 0);
        expected_W = 8'h10;
        expected_DO = 8'h10;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION upper_nibble_add");
        
        // upper_nibble_add: 0x10 + 0x20 = 0x30
        set_op_and_wait(12'h000, 8'h00, 8'h20, 1, 0);
        expected_DO = 8'h30;
        expected_W = 8'h30;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION upper_nibble_add");
        
        // Set W to 0x80
        set_op_and_wait(12'h240, 8'h00, 8'h7F, 1, 0);
        expected_W = 8'h80;
        expected_DO = 8'h80;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION upper_nibble_carry");
        
        // upper_nibble_carry: 0x80 + 0x80 = 0x00, C=1
        set_op_and_wait(12'h000, 8'h00, 8'h80, 1, 0);
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION upper_nibble_carry");
        
        // carry_in_set: C_In=1 (ALU_Op[3]=1)
        // Set W to 0x01
        set_op_and_wait(12'h240, 8'h00, 8'hFE, 1, 0);
        expected_W = 8'h01;
        expected_DO = 8'h01;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION carry_in_set");
        
        // 0x01 + 0x00 + 1 = 0x02
        set_op_and_wait(12'h001, 8'h00, 8'h00, 1, 0);
        expected_DO = 8'h02;
        expected_W = 8'h02;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ADDITION carry_in_set");
        
        $display("Test addition passed");
        test_count++;
    end
endtask

// Test 4: Logical operations
task test_logical();
    begin
        apply_reset();
        
        // not_operation: LU_Op=00, V = ~A
        // Set W to 0x0F
        set_op_and_wait(12'h240, 8'h00, 8'hF0, 1, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS not_operation");
        
        // NOT A: A=KI=0x0F, V=~0x0F=0xF0
        set_op_and_wait(12'h040, 8'h00, 8'h0F, 1, 0);
        expected_DO = 8'hF0;
        expected_W = 8'hF0;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS not_operation");
        
        // or_operation: LU_Op=01, V = A | B
        // Set W to 0x0F
        set_op_and_wait(12'h240, 8'h00, 8'hF0, 1, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS or_operation");
        
        // A=DI=0x30, B=W=0x0F, OR: 0x30 | 0x0F = 0x3F
        set_op_and_wait(12'h041, 8'h30, 8'h00, 1, 0);
        expected_DO = 8'h3F;
        expected_W = 8'h3F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS or_operation");
        
        // and_operation: LU_Op=10, V = A & B
        // Set W to 0x0F
        set_op_and_wait(12'h240, 8'h00, 8'hF0, 1, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS and_operation");
        
        // A=DI=0x3F, B=W=0x0F, AND: 0x3F & 0x0F = 0x0F
        set_op_and_wait(12'h042, 8'h3F, 8'h00, 1, 0);
        expected_DO = 8'h0F;
        expected_W = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS and_operation");
        
        // xor_operation: LU_Op=11, V = A ^ B
        // Set W to 0x0F
        set_op_and_wait(12'h240, 8'h00, 8'hF0, 1, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS xor_operation");
        
        // A=DI=0x3F, B=W=0x0F, XOR: 0x3F ^ 0x0F = 0x30
        set_op_and_wait(12'h043, 8'h3F, 8'h00, 1, 0);
        expected_DO = 8'h30;
        expected_W = 8'h30;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_LOGICAL_OPERATIONS xor_operation");
        
        $display("Test logical operations passed");
        test_count++;
    end
endtask

// Test 5: Shift/Rotate
task test_shift_rotate();
    begin
        apply_reset();
        
        // pass_b: S_Sel=00, S = B
        // Set W to 0x12
        set_op_and_wait(12'h240, 8'h00, 8'hED, 1, 0);
        expected_W = 8'h12;
        expected_DO = 8'h12;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE pass_b");
        
        // S_Sel=00, D_Sel=10, S=B=W=0x12
        set_op_and_wait(12'h080, 8'h00, 8'h00, 1, 0);
        expected_DO = 8'h12;
        expected_W = 8'h12;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE pass_b");
        
        // swap_nibbles: S_Sel=01, S = swap(A)
        // A=DI=0x12, swap = 0x21
        set_op_and_wait(12'h081, 8'h12, 8'h00, 1, 0);
        expected_DO = 8'h21;
        expected_W = 8'h21;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE swap_nibbles");
        
        // shift_right: S_Sel=10, S = A >> 1 with C
        // Set W to 0x80
        set_op_and_wait(12'h240, 8'h00, 8'h7F, 1, 0);
        expected_W = 8'h80;
        expected_DO = 8'h80;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE shift_right");
        
        // A=KI=0x80, shift right: 0x40, C=0
        set_op_and_wait(12'h082, 8'h00, 8'h80, 1, 0);
        expected_DO = 8'h40;
        expected_W = 8'h40;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE shift_right");
        
        // A=DI=0x12, shift right: 0x09, C=0
        set_op_and_wait(12'h082, 8'h12, 8'h00, 1, 0);
        expected_DO = 8'h09;
        expected_W = 8'h09;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE shift_right");
        
        // shift_left: S_Sel=11, S = A << 1 with C
        // A=DI=0x12, shift left: 0x24, C=0
        set_op_and_wait(12'h083, 8'h12, 8'h00, 1, 0);
        expected_DO = 8'h24;
        expected_W = 8'h24;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_SHIFT_ROTATE shift_left");
        
        $display("Test shift/rotate passed");
        test_count++;
    end
endtask

// Test 6: Bit manipulation
task test_bit_manipulation();
    begin
        apply_reset();
        
        // Test all bit masks (set)
        for (int i = 0; i < 8; i++) begin
            // Set bit: ALU_Op[3]=1, D_Sel=11 (ALU_Op[7:6]=11), Bit=ALU_Op[2:0]=i
            // ALU_Op = 12'h0C8 | i (since 0xC0 = D_Sel=11, 0x08 = Set=1)
            set_op_and_wait((12'h0C8 | i), 8'h00, 8'h00, 1, 0);
            expected_DO = 8'h01 << i;
            expected_W = expected_DO;
            expected_Z = (expected_DO == 0);
            expected_DC = 0;
            expected_C = 0;
            check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_BIT_MANIPULATION set_bit");
        end
        
        // Test clear bit
        for (int i = 0; i < 8; i++) begin
            // Clear bit: ALU_Op[3]=0, D_Sel=11, Bit=i
            set_op_and_wait((12'h0C0 | i), 8'hFF, 8'h00, 1, 0);
            expected_DO = 8'hFF & ~(8'h01 << i);
            expected_W = expected_DO;
            expected_Z = (expected_DO == 0);
            expected_DC = 0;
            expected_C = 0;
            check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_BIT_MANIPULATION clear_bit");
        end
        
        // Test specific bit masks
        for (int i = 0; i < 8; i++) begin
            // Set bit with DI=0: result is just the mask
            set_op_and_wait((12'h0C8 | i), 8'h00, 8'h00, 1, 0);
            expected_DO = 8'h01 << i;
            expected_W = expected_DO;
            expected_Z = 0;
            expected_DC = 0;
            expected_C = 0;
            check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_BIT_MANIPULATION bit_mask");
        end
        
        $display("Test bit manipulation passed");
        test_count++;
    end
endtask

// Test 7: Bit test
task test_bit_test();
    begin
        apply_reset();
        
        // test_set_bit_present: Tst=1 (ALU_Op[8]=1), Set=1 (ALU_Op[3]=1), Bit=3
        // ALU_Op = 12'h100 | 0x08 | 0x03 = 12'h10B
        set_op_and_wait(12'h10B, 8'h08, 8'h00, 1, 0);
        if (g !== 1) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_present g mismatch");
        
        // test_set_bit_absent: Tst=1, Set=1, Bit=3, DI=0
        set_op_and_wait(12'h10B, 8'h00, 8'h00, 1, 0);
        if (g !== 0) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_set_bit_absent g mismatch");
        
        // test_clear_bit_present: Tst=1, Set=0, Bit=0, DI=0x01
        // ALU_Op = 12'h100 | 0x00 = 12'h100
        set_op_and_wait(12'h100, 8'h01, 8'h00, 1, 0);
        if (g !== 0) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_present g mismatch");
        
        // test_clear_bit_absent: Tst=1, Set=0, Bit=0, DI=0x00
        set_op_and_wait(12'h100, 8'h00, 8'h00, 1, 0);
        if (g !== 1) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] test_clear_bit_absent g mismatch");
        
        // no_test: Tst=0, g=0
        set_op_and_wait(12'h000, 8'h01, 8'h00, 1, 0);
        if (g !== 0) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] no_test g mismatch");
        
        $display("Test bit test passed");
        test_count++;
    end
endtask

// Test 8: Output selection
task test_output_selection();
    begin
        apply_reset();
        
        // output_addition: D_Sel=00
        // Set W to 0x05
        set_op_and_wait(12'h240, 8'h00, 8'hFA, 1, 0);
        expected_W = 8'h05;
        expected_DO = 8'h05;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OUTPUT_SELECTION output_addition");
        
        // output_logical: D_Sel=01, NOT A
        // A=KI=0x05, V=~0x05=0xFA
        set_op_and_wait(12'h040, 8'h00, 8'h05, 1, 0);
        expected_DO = 8'hFA;
        expected_W = 8'hFA;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OUTPUT_SELECTION output_logical");
        
        // output_shift: D_Sel=10, pass B
        // B=W=0xFA, S=B=0xFA
        set_op_and_wait(12'h080, 8'h00, 8'h00, 1, 0);
        expected_DO = 8'hFA;
        expected_W = 8'hFA;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OUTPUT_SELECTION output_shift");
        
        // output_bit_manip: D_Sel=11, set bit 0
        // DI=0, Set=1, Bit=0 -> U=0x01
        set_op_and_wait(12'h0C8, 8'h00, 8'h00, 1, 0);
        expected_DO = 8'h01;
        expected_W = 8'h01;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_OUTPUT_SELECTION output_bit_manip");
        
        $display("Test output selection passed");
        test_count++;
    end
endtask

// Test 9: W register update
task test_w_register();
    begin
        apply_reset();
        
        // write_enabled: WE_W=1 (ALU_Op[9]=1)
        // Use NOT A to set W=0x05
        set_op_and_wait(12'h240, 8'h00, 8'hFA, 1, 0);
        expected_W = 8'h05;
        expected_DO = 8'h05;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_W_REGISTER_UPDATE write_enabled");
        
        // write_disabled: WE_W=0 (ALU_Op[9]=0)
        // Addition: A=KI=0x0A, B=W=0x05, X=0x0F, but W not updated
        set_op_and_wait(12'h000, 8'h00, 8'h0A, 1, 0);
        expected_W = 8'h05;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_W_REGISTER_UPDATE write_disabled");
        
        // clock_disabled: CE=0
        // Addition: A=KI=0x0B, B=W=0x05, X=0x10, but W not updated
        set_op_and_wait(12'h000, 8'h00, 8'h0B, 0, 0);
        expected_W = 8'h05;
        expected_DO = 8'h10;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_W_REGISTER_UPDATE clock_disabled");
        
        $display("Test W register passed");
        test_count++;
    end
endtask

// Test 10: Zero flag
task test_zero_flag();
    begin
        apply_reset();
        
        // psw_write_enabled: WE_PSW=1, Z_Sel=0, Z=DO[2]
        // Addition: A=KI=0x04, B=W=0, X=0x04, DO[2]=1
        set_op_and_wait(12'h000, 8'h00, 8'h04, 1, 1);
        expected_W = 8'h04;
        expected_DO = 8'h04;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ZERO_FLAG psw_write_enabled");
        
        // psw_write_disabled: WE_PSW=0, Z retains
        // Addition: A=KI=0x05, B=W=0x04, X=0x09, Z retains=1
        set_op_and_wait(12'h000, 8'h00, 8'h05, 1, 0);
        expected_W = 8'h09;
        expected_DO = 8'h09;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ZERO_FLAG psw_write_disabled");
        
        // zero_test_zero_result: Z_Sel=1 (ALU_Op[5]=1), Z=Z_Tst
        // Addition: A=KI=0x00, B=W=0x09, X=0x09, Z_Tst=0
        set_op_and_wait(12'h020, 8'h00, 8'h00, 1, 0);
        expected_W = 8'h09;
        expected_DO = 8'h09;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ZERO_FLAG zero_test_nonzero_result");
        
        // zero_test_zero_result: Z_Sel=1, Z=Z_Tst=1
        // Addition: A=KI=0xF7, B=W=0x09, X=0x00, Z_Tst=1
        set_op_and_wait(12'h020, 8'h00, 8'hF7, 1, 0);
        expected_W = 8'h00;
        expected_DO = 8'h00;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ZERO_FLAG zero_test_zero_result");
        
        // clock_disabled: CE=0, Z retains
        // Addition: A=KI=0x02, B=W=0x00, X=0x02, Z retains=1
        set_op_and_wait(12'h020, 8'h00, 8'h02, 0, 0);
        expected_W = 8'h00;
        expected_DO = 8'h02;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_ZERO_FLAG clock_disabled");
        
        $display("Test zero flag passed");
        test_count++;
    end
endtask

// Test 11: Digit carry flag
task test_digit_carry();
    begin
        apply_reset();
        
        // digit_carry_selected: DC_Sel=1 (ALU_Op[5]&ALU_Op[4]=1), DC=C3
        // Set W to 0x09
        set_op_and_wait(12'h240, 8'h00, 8'hF6, 1, 0);
        expected_W = 8'h09;
        expected_DO = 8'h09;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_DIGIT_CARRY_FLAG digit_carry_selected");
        
        // 0x09 + 0x01 = 0x0A, C3=1
        set_op_and_wait(12'h030, 8'h00, 8'h01, 1, 0);
        expected_W = 8'h0A;
        expected_DO = 8'h0A;
        expected_Z = 0;
        expected_DC = 1;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_DIGIT_CARRY_FLAG digit_carry_selected");
        
        // psw_write_enabled: DC_Sel=0, WE_PSW=1, DC=DO[1]
        // Addition: A=KI=0x02, B=W=0x0A, X=0x0C, DO[1]=0
        set_op_and_wait(12'h000, 8'h00, 8'h02, 1, 1);
        expected_W = 8'h0C;
        expected_DO = 8'h0C;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_DIGIT_CARRY_FLAG psw_write_enabled");
        
        // psw_write_disabled: DC retains
        // Addition: A=KI=0x03, B=W=0x0C, X=0x0F, DC retains=0
        set_op_and_wait(12'h000, 8'h00, 8'h03, 1, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h0F;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_DIGIT_CARRY_FLAG psw_write_disabled");
        
        // clock_disabled: CE=0, DC retains
        // Addition: A=KI=0x04, B=W=0x0F, X=0x13, DC retains=0
        set_op_and_wait(12'h000, 8'h00, 8'h04, 0, 0);
        expected_W = 8'h0F;
        expected_DO = 8'h13;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_DIGIT_CARRY_FLAG clock_disabled");
        
        $display("Test digit carry passed");
        test_count++;
    end
endtask

// Test 12: Carry flag
task test_carry_flag();
    begin
        apply_reset();
        
        // carry_from_addition: C_Sel=1 (ALU_Op[5]=1), C=C7
        // Set W to 0x80
        set_op_and_wait(12'h240, 8'h00, 8'h7F, 1, 0);
        expected_W = 8'h80;
        expected_DO = 8'h80;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 0;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG carry_from_addition");
        
        // 0x80 + 0x80 = 0x00, C7=1
        set_op_and_wait(12'h020, 8'h00, 8'h80, 1, 0);
        expected_W = 8'h00;
        expected_DO = 8'h00;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG carry_from_addition");
        
        // psw_write_enabled: C_Sel=0, WE_PSW=1, C=DO[0]
        // Addition: A=KI=0x01, B=W=0x00, X=0x01, DO[0]=1
        set_op_and_wait(12'h000, 8'h00, 8'h01, 1, 1);
        expected_W = 8'h01;
        expected_DO = 8'h01;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG psw_write_enabled");
        
        // psw_write_disabled: C retains
        // Addition: A=KI=0x02, B=W=0x01, X=0x03, C retains=1
        set_op_and_wait(12'h000, 8'h00, 8'h02, 1, 0);
        expected_W = 8'h03;
        expected_DO = 8'h03;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG psw_write_disabled");
        
        // clock_disabled: CE=0, C retains
        // Addition: A=KI=0x03, B=W=0x03, X=0x06, C retains=1
        set_op_and_wait(12'h000, 8'h00, 8'h03, 0, 0);
        expected_W = 8'h03;
        expected_DO = 8'h06;
        expected_Z = 0;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG clock_disabled");
        
        // carry_from_shift_right: S_Dir=0 (ALU_Op[0]=0), C=A[0]
        // A=DI=0x01, shift right: S=0x00, C=1
        set_op_and_wait(12'h082, 8'h01, 8'h00, 1, 0);
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG carry_from_shift_right");
        
        // carry_from_shift_left: S_Dir=1 (ALU_Op[0]=1), C=A[7]
        // A=DI=0x80, shift left: S=0x00, C=1
        set_op_and_wait(12'h083, 8'h80, 8'h00, 1, 0);
        expected_DO = 8'h00;
        expected_W = 8'h00;
        expected_Z = 1;
        expected_DC = 0;
        expected_C = 1;
        check_outputs(expected_DO, expected_W, expected_Z, expected_DC, expected_C, "REQ_ALU_CARRY_FLAG carry_from_shift_left");
        
        $display("Test carry flag passed");
        test_count++;
    end
endtask

// Main test sequence
initial begin
    $display("Starting P16C5x_ALU testbench");
    
    test_reset();
    test_operand_selection();
    test_addition();
    test_logical();
    test_shift_rotate();
    test_bit_manipulation();
    test_bit_test();
    test_output_selection();
    test_w_register();
    test_zero_flag();
    test_digit_carry();
    test_carry_flag();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
