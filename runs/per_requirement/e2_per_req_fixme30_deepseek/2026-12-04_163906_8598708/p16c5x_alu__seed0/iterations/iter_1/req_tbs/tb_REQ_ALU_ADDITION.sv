`timescale 1ns/1ps

module tb_REQ_ALU_ADDITION;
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
    endtask
    
    // Task to perform addition operation
    // ALU_Op bits: [11:8] control, [7:0] operation
    // For addition: ALU_Op = 12'h001 (A_Sel=0, B_Sel=0, B_Inv=0, C_In=0)
    // A_Sel=0 -> A=KI, B_Sel=0 -> B=W, B_Inv=0 -> Y=B, C_In=0
    task do_addition(input [7:0] a_val, input [7:0] b_val, input cin, 
                     output [7:0] sum, output carry, output digit_carry);
        // Set up operands
        KI = a_val;
        // Load W register with b_val first
        // Use a simple move operation (ALU_Op = 12'h002 for W=DI)
        DI = b_val;
        ALU_Op = 12'h002; // W = DI
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        
        // Now perform addition
        // ALU_Op = 12'h001 for A=KI, B=W, no inversion, no carry in
        // For carry in, use ALU_Op = 12'h009 (C_In=1)
        if (cin)
            ALU_Op = 12'h009;
        else
            ALU_Op = 12'h001;
        
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        
        // Capture results
        sum = DO;
        carry = C;
        digit_carry = DC;
        
        // Reset control signals
        CE = 0;
        WE_PSW = 0;
    endtask
    
    // Test scenario: lower_nibble_add
    task test_lower_nibble_add();
        logic [7:0] sum;
        logic carry, digit_carry;
        logic [7:0] exp_sum;
        logic exp_carry, exp_digit_carry;
        
        // Test 1: 0x05 + 0x03 = 0x08, no carries
        do_addition(8'h05, 8'h03, 0, sum, carry, digit_carry);
        exp_sum = 8'h08;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 2: 0x0A + 0x05 = 0x0F, no carries
        do_addition(8'h0A, 8'h05, 0, sum, carry, digit_carry);
        exp_sum = 8'h0F;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
    endtask
    
    // Test scenario: lower_nibble_carry
    task test_lower_nibble_carry();
        logic [7:0] sum;
        logic carry, digit_carry;
        logic [7:0] exp_sum;
        logic exp_carry, exp_digit_carry;
        
        // Test 1: 0x0F + 0x01 = 0x10, digit carry set, no carry
        do_addition(8'h0F, 8'h01, 0, sum, carry, digit_carry);
        exp_sum = 8'h10;
        exp_carry = 0;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 2: 0x0D + 0x03 = 0x10, digit carry set
        do_addition(8'h0D, 8'h03, 0, sum, carry, digit_carry);
        exp_sum = 8'h10;
        exp_carry = 0;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
    endtask
    
    // Test scenario: upper_nibble_add
    task test_upper_nibble_add();
        logic [7:0] sum;
        logic carry, digit_carry;
        logic [7:0] exp_sum;
        logic exp_carry, exp_digit_carry;
        
        // Test 1: 0x30 + 0x20 = 0x50, no carries
        do_addition(8'h30, 8'h20, 0, sum, carry, digit_carry);
        exp_sum = 8'h50;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 2: 0x50 + 0x30 = 0x80, no carries
        do_addition(8'h50, 8'h30, 0, sum, carry, digit_carry);
        exp_sum = 8'h80;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
    endtask
    
    // Test scenario: upper_nibble_carry
    task test_upper_nibble_carry();
        logic [7:0] sum;
        logic carry, digit_carry;
        logic [7:0] exp_sum;
        logic exp_carry, exp_digit_carry;
        
        // Test 1: 0xF0 + 0x10 = 0x00, carry set
        do_addition(8'hF0, 8'h10, 0, sum, carry, digit_carry);
        exp_sum = 8'h00;
        exp_carry = 1;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 2: 0x80 + 0x80 = 0x00, carry set
        do_addition(8'h80, 8'h80, 0, sum, carry, digit_carry);
        exp_sum = 8'h00;
        exp_carry = 1;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
    endtask
    
    // Test scenario: carry_in_set
    task test_carry_in_set();
        logic [7:0] sum;
        logic carry, digit_carry;
        logic [7:0] exp_sum;
        logic exp_carry, exp_digit_carry;
        
        // Test 1: 0x05 + 0x03 + 1 = 0x09, no carries
        do_addition(8'h05, 8'h03, 1, sum, carry, digit_carry);
        exp_sum = 8'h09;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 2: 0x0F + 0x00 + 1 = 0x10, digit carry set
        do_addition(8'h0F, 8'h00, 1, sum, carry, digit_carry);
        exp_sum = 8'h10;
        exp_carry = 0;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
        
        // Test 3: 0xFF + 0x00 + 1 = 0x00, both carries set
        do_addition(8'hFF, 8'h00, 1, sum, carry, digit_carry);
        exp_sum = 8'h00;
        exp_carry = 1;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum);
        if (carry !== exp_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry);
        if (digit_carry !== exp_digit_carry)
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Apply reset
        apply_reset();
        
        // Run all test scenarios
        test_lower_nibble_add();
        test_lower_nibble_carry();
        test_upper_nibble_add();
        test_upper_nibble_carry();
        test_carry_in_set();
        
        // All tests passed
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_ADDITION] Testbench timeout");
    end

endmodule
