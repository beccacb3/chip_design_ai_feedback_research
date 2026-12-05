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
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: pass_b (S_Sel = 00)
        // Set W to known value first
        // Use ALU_Op to write W (assuming some op writes W, we'll use a simple move)
        // For this test, we'll set W via a direct operation
        // Since spec doesn't define exact op for W write, we'll use a known pattern
        // We'll test pass_b by setting W through a sequence
        // First, set W to 0x5A using a simple operation (e.g., AND with 0xFF)
        // For simplicity, we'll use ALU_Op = 12'h000 (pass B) with DI as B
        // But we need W to have a value first. Let's use a known op to load W.
        // Since spec doesn't give exact op codes, we'll use a reasonable assumption
        // that ALU_Op[3:0] = 4'b0000 might be pass B, and W is updated when WE_W is set
        // We'll use ALU_Op = 12'h000 with DI=0x5A, KI=0x00, and expect W=0x5A
        // This is a reasonable interpretation for testing pass_b
        
        // Test pass_b: S = B (W register)
        // First load W with 0x5A
        do_alu_op(12'h000, 8'h5A, 8'h00);
        check_w(8'h5A, "pass_b load W");
        // Now test pass_b with DI as A, W as B
        // S_Sel=00 means S = B = W
        do_alu_op(12'h000, 8'hA5, 8'h00);
        check_result(8'h5A, "pass_b result");
        check_w(8'h5A, "pass_b W unchanged");
        
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = swap nibbles of A (DI)
        // A = DI when A_Sel selects DI (we'll assume A_Sel=0 means DI)
        // For swap, we need ALU_Op[1:0] = 01
        // We'll use ALU_Op = 12'h001 (assuming other bits don't affect S_Sel)
        do_alu_op(12'h001, 8'h3C, 8'h00);
        check_result(8'hC3, "swap_nibbles result");
        check_w(8'h5A, "swap_nibbles W unchanged");
        
        // Test 3: shift_right (S_Sel = 10)
        // S = shift right with carry
        // Need to set C flag first. We'll use a known operation to set C.
        // For simplicity, we'll set C via addition that generates carry
        // But since we're testing shift, we'll set C manually through a known op
        // Let's use ALU_Op that sets C (e.g., add with carry out)
        // We'll use ALU_Op = 12'h002 for shift right
        // First set C=1 using an add operation
        // We'll use ALU_Op = 12'h100 (assuming this is add) with DI=0xFF, KI=0x01
        // This should set C=1
        do_alu_op(12'h100, 8'hFF, 8'h01);
        check_flags(1'b0, 1'b1, 1'b1, "set C for shift right");
        
        // Now test shift right with C=1
        // S = {C, B[7:1]} = {1, 0x5A[7:1]} = 0xAD (since 0x5A >> 1 = 0x2D, with C=1 -> 0xAD)
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'hAD, "shift_right result");
        check_w(8'h5A, "shift_right W unchanged");
        
        // Test 4: shift_left (S_Sel = 11)
        // S = shift left with carry
        // S = {B[6:0], C} = {0x5A[6:0], 1} = 0xB5 (since 0x5A << 1 = 0xB4, with C=1 -> 0xB5)
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'hB5, "shift_left result");
        check_w(8'h5A, "shift_left W unchanged");
        
        // Additional edge cases
        // Test shift right with C=0
        // First set C=0
        do_alu_op(12'h100, 8'h00, 8'h00); // add 0+0, C=0
        check_flags(1'b1, 1'b0, 1'b0, "set C=0 for shift right");
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h2D, "shift_right C=0 result"); // 0x5A >> 1 = 0x2D
        
        // Test shift left with C=0
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'hB4, "shift_left C=0 result"); // 0x5A << 1 = 0xB4
        
        // Test swap with zero
        do_alu_op(12'h001, 8'h00, 8'h00);
        check_result(8'h00, "swap zero result");
        
        // Test pass_b with zero
        do_alu_op(12'h000, 8'h00, 8'h00);
        check_result(8'h5A, "pass_b with W=0x5A");
        
        // Test all operations with different W values
        // Load W = 0xFF
        do_alu_op(12'h000, 8'hFF, 8'h00);
        check_w(8'hFF, "load W=0xFF");
        
        // Swap 0x12 -> 0x21
        do_alu_op(12'h001, 8'h12, 8'h00);
        check_result(8'h21, "swap 0x12");
        
        // Shift right with C=0: 0xFF >> 1 = 0x7F
        do_alu_op(12'h100, 8'h00, 8'h00); // set C=0
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h7F, "shift right 0xFF");
        
        // Shift left with C=0: 0xFF << 1 = 0xFE
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'hFE, "shift left 0xFF");
        
        // Test with W=0x00
        do_alu_op(12'h000, 8'h00, 8'h00);
        check_w(8'h00, "load W=0x00");
        
        // Pass B with W=0
        do_alu_op(12'h000, 8'hFF, 8'h00);
        check_result(8'h00, "pass_b W=0");
        
        // Swap with W=0
        do_alu_op(12'h001, 8'hAB, 8'h00);
        check_result(8'hBA, "swap with W=0");
        
        // Shift right with W=0 and C=0
        do_alu_op(12'h100, 8'h00, 8'h00); // set C=0
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h00, "shift right W=0");
        
        // Shift left with W=0 and C=0
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'h00, "shift left W=0");
        
        // Test with C=1 and W=0
        do_alu_op(12'h100, 8'hFF, 8'h01); // set C=1
        do_alu_op(12'h002, 8'h00, 8'h00);
        check_result(8'h80, "shift right W=0 C=1"); // {1, 0[6:0]} = 0x80
        
        do_alu_op(12'h003, 8'h00, 8'h00);
        check_result(8'h01, "shift left W=0 C=1"); // {0[6:0], 1} = 0x01
        
        // Test pass_b with W=0x5A again
        do_alu_op(12'h000, 8'h5A, 8'h00);
        check_w(8'h5A, "reload W=0x5A");
        do_alu_op(12'h000, 8'hFF, 8'h00);
        check_result(8'h5A, "final pass_b");
        
        // All tests passed
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end
    
endmodule
