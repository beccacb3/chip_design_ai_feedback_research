`timescale 1ns/1ps

module tb_REQ_ALU_SHIFT_ROTATE;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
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
    task apply_reset;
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
    
    // Task to perform one operation
    task do_operation;
        input [11:0] op;
        input [7:0] data_in;
        input [7:0] imm;
        input we_psw;
        input ce;
        begin
            ALU_Op = op;
            DI = data_in;
            KI = imm;
            WE_PSW = we_psw;
            CE = ce;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check S result (via DO)
    task check_do;
        input [7:0] expected;
        input [127:0] test_name;
        begin
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DO = %02h, expected %02h", test_name, DO, expected);
            end
        end
    endtask
    
    // Task to check W register
    task check_w;
        input [7:0] expected;
        input [127:0] test_name;
        begin
            if (W !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: W = %02h, expected %02h", test_name, W, expected);
            end
        end
    endtask
    
    // Task to check flags
    task check_flags;
        input expected_z;
        input expected_dc;
        input expected_c;
        input [127:0] test_name;
        begin
            if (Z !== expected_z) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: Z = %b, expected %b", test_name, Z, expected_z);
            end
            if (DC !== expected_dc) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DC = %b, expected %b", test_name, DC, expected_dc);
            end
            if (C !== expected_c) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: C = %b, expected %b", test_name, C, expected_c);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: pass_b (S_Sel = 00)
        // Set W to known value first
        // Use ALU_Op with S_Sel=00, D_Sel=00 (pass S to DO)
        // ALU_Op[1:0] = 00 for pass_b
        // Need to set W first - use an operation that writes W
        // For simplicity, use ALU_Op = 12'h000 (pass B, no write)
        // First set W via a known operation - let's use ALU_Op that writes W
        // We'll use ALU_Op[11:8] for WE_W control - assume bit 8 enables W write
        // Based on spec, WE_W is derived from ALU_Op - we'll use a known pattern
        // For this test, we'll set W directly through a write operation
        // Use ALU_Op = 12'h100 (assume bit 8 = WE_W)
        do_operation(12'h100, 8'hA5, 8'h00, 0, 1); // Write W = A5
        check_w(8'hA5, "init_W");
        
        // Now test pass_b: S = B = W = A5
        // ALU_Op[1:0] = 00, D_Sel should select S
        // Assume D_Sel = ALU_Op[3:2] = 00 selects S
        do_operation(12'h000, 8'h00, 8'h00, 0, 1);
        check_do(8'hA5, "pass_b");
        
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = swap nibbles of A = swap(DI)
        // ALU_Op[1:0] = 01
        // A = DI (since A_Sel selects DI for this operation)
        do_operation(12'h001, 8'h3C, 8'h00, 0, 1);
        check_do(8'hC3, "swap_nibbles");
        
        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C, A[7:1]} - shift right, carry in from C flag
        // First set C flag to 1
        // Use an operation that sets C - assume ALU_Op[6] controls C_Drv
        // For simplicity, we'll set C through a known operation
        // Use ALU_Op = 12'h040 (assume bit 6 sets C)
        do_operation(12'h040, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 1, "set_C");
        
        // Now shift right with carry in = 1
        // A = DI = 0x80, C=1, result = {1, 0x80[7:1]} = 0xC0
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'hC0, "shift_right_carry_in");
        
        // Test shift right with carry in = 0
        // Clear C first
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // This might set C, need to clear
        // Use a different approach - set C=0 via operation
        // Assume ALU_Op[7] clears C
        do_operation(12'h080, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 0, "clear_C");
        
        // Shift right with C=0: A=0x80, result = {0, 0x80[7:1]} = 0x40
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'h40, "shift_right_no_carry");
        
        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {A[6:0], C} - shift left, carry in from C flag
        // Set C=1
        do_operation(12'h040, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 1, "set_C_again");
        
        // Shift left with C=1: A=0x01, result = {0x01[6:0], 1} = 0x03
        do_operation(12'h003, 8'h01, 8'h00, 0, 1);
        check_do(8'h03, "shift_left_carry_in");
        
        // Shift left with C=0
        do_operation(12'h080, 8'h00, 8'h00, 1, 1);
        check_flags(0, 0, 0, "clear_C_again");
        
        // Shift left with C=0: A=0x01, result = {0x01[6:0], 0} = 0x02
        do_operation(12'h003, 8'h01, 8'h00, 0, 1);
        check_do(8'h02, "shift_left_no_carry");
        
        // Additional edge cases
        // Test swap with 0x00
        do_operation(12'h001, 8'h00, 8'h00, 0, 1);
        check_do(8'h00, "swap_zero");
        
        // Test swap with 0xFF
        do_operation(12'h001, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "swap_FF");
        
        // Test pass_b with W=0
        do_operation(12'h100, 8'h00, 8'h00, 0, 1); // Write W = 0
        check_w(8'h00, "init_W_zero");
        do_operation(12'h000, 8'h00, 8'h00, 0, 1);
        check_do(8'h00, "pass_b_zero");
        
        // Test shift right with all ones
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Set C=1
        do_operation(12'h002, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "shift_right_FF"); // {1, 0xFF[7:1]} = 0xFF
        
        // Test shift left with all ones
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Set C=1
        do_operation(12'h003, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "shift_left_FF"); // {0xFF[6:0], 1} = 0xFF
        
        // Test with CE=0 (should not update)
        do_operation(12'h001, 8'h12, 8'h00, 0, 0); // CE=0, swap should not happen
        check_do(8'hFF, "ce_disabled"); // DO should remain from previous
        
        // Test with WE_PSW=0 (flags not updated)
        do_operation(12'h002, 8'h80, 8'h00, 0, 1); // Shift right, but WE_PSW=0
        // Flags should not change from previous state
        check_flags(0, 0, 1, "flags_not_updated");
        
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Simulation timeout");
    end

endmodule
