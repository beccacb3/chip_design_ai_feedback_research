`timescale 1ns/1ps

module tb_REQ_ALU_SHIFT_ROTATE;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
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
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to perform one ALU operation
    // op[1:0] = S_Sel: 00=pass B, 01=swap A, 10=shift right, 11=shift left
    // op[3:2] = D_Sel: 00=pass S to DO, 01=pass V, 10=pass U, 11=pass X
    // op[4] = WE_W: write enable for W register
    // op[5] = S_Dir: shift direction (0=right, 1=left) - redundant with S_Sel
    // op[6] = C_Drv: carry source for shift (0=from C flag, 1=from bit)
    // op[7] = B_Inv: invert B operand
    // op[8] = A_Sel: 0=KI, 1=DI
    // op[9] = B_Sel: 0=W, 1=0
    // op[11:10] = LU_Op: logical unit operation
    task do_alu_op(input [11:0] op, input [7:0] di_val, input [7:0] ki_val);
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = di_val;
            KI = ki_val;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            WE_PSW = 0;
        end
    endtask
    
    // Task to check S result (via DO output)
    task check_result(input [7:0] expected, input string test_name);
        begin
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Expected DO=0x%02h, got 0x%02h", test_name, expected, DO);
            end
        end
    endtask
    
    // Task to check W register
    task check_w(input [7:0] expected, input string test_name);
        begin
            if (W !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Expected W=0x%02h, got 0x%02h", test_name, expected, W);
            end
        end
    endtask
    
    // Task to check flags
    task check_flags(input logic exp_z, input logic exp_dc, input logic exp_c, input string test_name);
        begin
            if (Z !== exp_z) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z flag mismatch. Expected %0b, got %0b", test_name, exp_z, Z);
            if (DC !== exp_dc) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC flag mismatch. Expected %0b, got %0b", test_name, exp_dc, DC);
            if (C !== exp_c) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C flag mismatch. Expected %0b, got %0b", test_name, exp_c, C);
        end
    endtask
    
    // Task to set W register to a specific value
    // Use pass_b operation with W write enable
    task set_w(input [7:0] value);
        begin
            // First set W to 0 via pass_b with W=0
            do_alu_op(12'h010, 8'h00, 8'h00); // S_Sel=00, D_Sel=00, WE_W=1
            check_w(8'h00, "set_w init");
            
            // Now load W with desired value using pass_b with DI as source
            // Need to use an operation that writes W from DI
            // Use addition: W = DI + 0 with carry 0
            do_alu_op(12'h100, value, 8'h00); // Addition operation
            check_w(value, "set_w value");
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // After reset, W should be 0x00 (assuming reset initializes W)
        check_w(8'h00, "reset W value");
        
        // Test 1: pass_b (S_Sel = 00) with W=0x00
        // S = B = W = 0x00, D_Sel=00 routes S to DO
        do_alu_op(12'h000, 8'hA5, 8'h00); // S_Sel=00, D_Sel=00, WE_W=0
        check_result(8'h00, "pass_b with W=0x00");
        check_w(8'h00, "pass_b W unchanged");
        
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = swap nibbles of A (DI), D_Sel=00 routes S to DO
        do_alu_op(12'h001, 8'h3C, 8'h00); // S_Sel=01, D_Sel=00, WE_W=0
        check_result(8'hC3, "swap_nibbles 0x3C");
        check_w(8'h00, "swap_nibbles W unchanged");
        
        // Test 3: shift_right (S_Sel = 10) with C=0
        // S = {C, B[7:1]} = {0, 0x00[7:1]} = 0x00
        do_alu_op(12'h002, 8'h00, 8'h00); // S_Sel=10, D_Sel=00, WE_W=0
        check_result(8'h00, "shift_right C=0 W=0");
        check_w(8'h00, "shift_right W unchanged");
        
        // Test 4: shift_left (S_Sel = 11) with C=0
        // S = {B[6:0], C} = {0x00[6:0], 0} = 0x00
        do_alu_op(12'h003, 8'h00, 8'h00); // S_Sel=11, D_Sel=00, WE_W=0
        check_result(8'h00, "shift_left C=0 W=0");
        check_w(8'h00, "shift_left W unchanged");
        
        // Test swap with different DI values
        do_alu_op(12'h001, 8'h12, 8'h00);
        check_result(8'h21, "swap 0x12");
        
        do_alu_op(12'h001, 8'hFF, 8'h00);
        check_result(8'hFF, "swap 0xFF");
        
        do_alu_op(12'h001, 8'h00, 8'h00);
        check_result(8'h00, "swap 0x00");
        
        // Test pass_b with different DI values (W still 0x00)
        do_alu_op(12'h000, 8'hFF, 8'h00);
        check_result(8'h00, "pass_b with DI=0xFF");
        
        do_alu_op(12'h000, 8'h00, 8'h00);
        check_result(8'h00, "pass_b with DI=0x00");
        
        // Test shift operations with different DI values (W=0x00, C=0)
        do_alu_op(12'h002, 8'hFF, 8'h00);
        check_result(8'h00, "shift_right DI=0xFF W=0");
        
        do_alu_op(12'h003, 8'hFF, 8'h00);
        check_result(8'h00, "shift_left DI=0xFF W=0");
        
        // Test with C=1 (set via addition operation)
        // Use addition to set C flag: 0xFF + 0x01 = 0x00 with C=1
        do_alu_op(12'h100, 8'hFF, 8'h01); // Addition operation
        check_flags(1'b1, 1'b1, 1'b1, "set C=1 via addition");
        
        // Now test shift right with C=1 and W=0x00
        // S = {C, B[7:1]} = {1, 0x00[7:1]} = 0x80
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h80, "shift_right C=1 W=0");
        
        // Test shift left with C=1 and W=0x00
        // S = {B[6:0], C} = {0x00[6:0], 1} = 0x01
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'h01, "shift_left C=1 W=0");
        
        // Test with C=0 again
        do_alu_op(12'h100, 8'h00, 8'h00); // 0x00 + 0x00 = 0x00, C=0
        check_flags(1'b1, 1'b0, 1'b0, "set C=0 via addition");
        
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h00, "shift_right C=0 W=0 final");
        
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'h00, "shift_left C=0 W=0 final");
        
        // Test swap with various values
        do_alu_op(12'h001, 8'hAB, 8'h00);
        check_result(8'hBA, "swap 0xAB");
        
        do_alu_op(12'h001, 8'h01, 8'h00);
        check_result(8'h10, "swap 0x01");
        
        do_alu_op(12'h001, 8'h80, 8'h00);
        check_result(8'h08, "swap 0x80");
        
        // Test with non-zero W register
        // Set W to 0x5A using addition
        do_alu_op(12'h100, 8'h5A, 8'h00); // W = 0x5A + 0x00
        check_w(8'h5A, "set W=0x5A");
        
        // Test pass_b with W=0x5A
        do_alu_op(12'h000, 8'h00, 8'h00);
        check_result(8'h5A, "pass_b with W=0x5A");
        
        // Test shift right with W=0x5A, C=0
        // S = {0, 0x5A[7:1]} = 0x2D
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h2D, "shift_right W=0x5A C=0");
        
        // Test shift left with W=0x5A, C=0
        // S = {0x5A[6:0], 0} = 0xB4
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'hB4, "shift_left W=0x5A C=0");
        
        // Test shift right with W=0x5A, C=1
        // Set C=1 via addition
        do_alu_op(12'h100, 8'hFF, 8'h01);
        check_flags(1'b1, 1'b1, 1'b1, "set C=1 for shift test");
        
        // S = {1, 0x5A[7:1]} = 0xAD
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'hAD, "shift_right W=0x5A C=1");
        
        // Test shift left with W=0x5A, C=1
        // S = {0x5A[6:0], 1} = 0xB5
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'hB5, "shift_left W=0x5A C=1");
        
        // All tests passed
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end
    
endmodule
