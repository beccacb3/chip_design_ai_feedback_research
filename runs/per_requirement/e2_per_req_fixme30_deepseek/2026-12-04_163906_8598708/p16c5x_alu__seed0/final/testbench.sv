`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
    reg __req_done = 1'b0;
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
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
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
    
    // Task to perform a single ALU operation
    task do_operation(
        input [11:0] op,
        input [7:0] data_in,
        input [7:0] imm,
        input ce,
        input we_psw
    );
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = data_in;
            KI = imm;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1; // Sample after clock edge
        end
    endtask
    
    // Task to initialize W register through a legal operation
    // Using ALU_Op bits: A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, WE_W=1
    // This performs ADD W + KI and writes result to W
    task init_w(input [7:0] value);
        begin
            // First reset W to 0 by adding 0 to 0
            do_operation(12'h001, 8'h00, 8'h00, 1, 0);
            // Now add value to W (W=0) and write to W
            // Need WE_W=1, which is bit 11 in ALU_Op
            do_operation(12'h801, 8'h00, value, 1, 0);
        end
    endtask
    
    // Task to check operand selection for ADD operation
    // ALU_Op bit assignments (based on spec):
    // [11] WE_W, [10] S_Dir, [9:8] S_Sel, [7:6] D_Sel, [5] B_Inv, [4] B_Sel, [3] A_Sel, [2:0] LU_Op
    task check_a_sel_immediate();
        logic [7:0] expected;
        begin
            // Initialize W to known value
            apply_reset();
            init_w(8'h10);
            if (W !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W initialization failed"); end
            
            // Test A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0
            // ADD W + KI: W=0x10, KI=0x20 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_immediate: DO=%h, expected %h", DO, expected); end
            if (W !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_immediate: W should not change"); end
            test_count++;
        end
    endtask
    
    // Task to check A_Sel=1 (DI)
    task check_a_sel_data_input();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test A_Sel=1 (DI), B_Sel=0 (W), B_Inv=0
            // ADD W + DI: W=0x10, DI=0x20 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=1, LU_Op=001
            do_operation(12'h009, 8'h20, 8'h00, 1, 1);
            expected = 8'h30;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_data_input: DO=%h, expected %h", DO, expected); end
            test_count++;
        end
    endtask
    
    // Task to check B_Sel=0 (W register)
    task check_b_sel_w_register();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Sel=0 (W), A_Sel=0 (KI)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_sel_w_register: DO=%h, expected %h", DO, expected); end
            test_count++;
        end
    endtask
    
    // Task to check B_Sel=1 (zero)
    task check_b_sel_zero();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Sel=1 (0), A_Sel=0 (KI)
            // ADD KI + 0: KI=0x20 => 0x20
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=1, A_Sel=0, LU_Op=001
            do_operation(12'h011, 8'h00, 8'h20, 1, 1);
            expected = 8'h20;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_sel_zero: DO=%h, expected %h", DO, expected); end
            test_count++;
        end
    endtask
    
    // Task to check B_Inv=1 (inverted B)
    task check_b_inverted();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Inv=1, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + ~W: KI=0x20, ~W=0xEF => 0x20 + 0xEF = 0x10F, lower 8 bits = 0x0F
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=1, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h021, 8'h00, 8'h20, 1, 1);
            expected = 8'h0F;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_inverted: DO=%h, expected %h", DO, expected); end
            test_count++;
        end
    endtask
    
    // Task to check B_Inv=0 (not inverted)
    task check_b_not_inverted();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Inv=0, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_not_inverted: DO=%h, expected %h", DO, expected); end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ALU_OPERAND_SELECTION tests");
        check_a_sel_immediate();
        check_a_sel_data_input();
        check_b_sel_w_register();
        check_b_sel_zero();
        check_b_inverted();
        check_b_not_inverted();
        
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_ADDITION =====
module tb_REQ_ALU_ADDITION;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 2: 0x0A + 0x05 = 0x0F, no carries
        do_addition(8'h0A, 8'h05, 0, sum, carry, digit_carry);
        exp_sum = 8'h0F;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 2: 0x0D + 0x03 = 0x10, digit carry set
        do_addition(8'h0D, 8'h03, 0, sum, carry, digit_carry);
        exp_sum = 8'h10;
        exp_carry = 0;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 2: 0x50 + 0x30 = 0x80, no carries
        do_addition(8'h50, 8'h30, 0, sum, carry, digit_carry);
        exp_sum = 8'h80;
        exp_carry = 0;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 2: 0x80 + 0x80 = 0x00, carry set
        do_addition(8'h80, 8'h80, 0, sum, carry, digit_carry);
        exp_sum = 8'h00;
        exp_carry = 1;
        exp_digit_carry = 0;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 2: 0x0F + 0x00 + 1 = 0x10, digit carry set
        do_addition(8'h0F, 8'h00, 1, sum, carry, digit_carry);
        exp_sum = 8'h10;
        exp_carry = 0;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
        
        // Test 3: 0xFF + 0x00 + 1 = 0x00, both carries set
        do_addition(8'hFF, 8'h00, 1, sum, carry, digit_carry);
        exp_sum = 8'h00;
        exp_carry = 1;
        exp_digit_carry = 1;
        
        if (sum !== exp_sum)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set sum mismatch: expected %02h, got %02h", exp_sum, sum); end
        if (carry !== exp_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry mismatch: expected %0b, got %0b", exp_carry, carry); end
        if (digit_carry !== exp_digit_carry)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set digit_carry mismatch: expected %0b, got %0b", exp_digit_carry, digit_carry); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_LOGICAL_OPERATIONS =====
module tb_REQ_ALU_LOGICAL_OPERATIONS;
    reg __req_done = 1'b0;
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
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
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
    
    // Task to write W register through DUT operation
    // Uses ALU_Op[1:0]=01 (OR) with A=0, B=W to pass through W value
    // This is a legal DUT operation to set W
    task write_W(input [7:0] w_val);
        begin
            // Set up operation: A_Sel=0 (KI), B_Sel=0 (W), LU_Op=01 (OR)
            // With KI=0, result = 0 | W = W, then WE_W=1 to write W
            // ALU_Op[8] = WE_W (write enable for W)
            // ALU_Op[1:0] = LU_Op = 01 (OR)
            // ALU_Op[3:2] = 00 (select V as output)
            // ALU_Op[4] = 0 (A_Sel = 0, select KI as A)
            // ALU_Op[5] = 0 (B_Sel = 0, select W as B)
            // ALU_Op[6] = 0 (B_Inv = 0)
            // ALU_Op[7] = 0 (C_In = 0)
            // ALU_Op[9] = 0 (D_Sel = 0)
            // ALU_Op[10] = 0 (S_Sel = 0)
            // ALU_Op[11] = 0 (S_Dir = 0)
            ALU_Op = 12'b000000_00_00_01; // LU_Op=01, WE_W=0
            KI = 8'h00;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            // Now write W with the value
            ALU_Op = 12'b000001_00_00_01; // Set WE_W=1 (bit 8)
            KI = w_val;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            // Verify W was written correctly
            if (W !== w_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W write failed: Expected W=%02h, got %02h", w_val, W); end
            end
        end
    endtask
    
    // Task to perform logical operation and check result
    task check_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        begin
            // Write W register with b_val first
            write_W(b_val);
            
            // Set up logical operation
            // ALU_Op[1:0] = LU_Op
            // ALU_Op[3:2] = 2'b00 (select V as output)
            // ALU_Op[4] = 0 (A_Sel = 0, select KI as A)
            // ALU_Op[5] = 0 (B_Sel = 0, select W as B)
            // ALU_Op[6] = 0 (B_Inv = 0)
            // ALU_Op[7] = 0 (C_In = 0)
            // ALU_Op[8] = 0 (WE_W = 0)
            // ALU_Op[9] = 0 (D_Sel = 0)
            // ALU_Op[10] = 0 (S_Sel = 0)
            // ALU_Op[11] = 0 (S_Dir = 0)
            ALU_Op = {6'b000000, 2'b00, 2'b00, lu_op};
            KI = a_val;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            
            // Check V result (should be in DO)
            if (DO !== expected_v) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b, A=%02h, B=%02h: Expected DO=%02h, got %02h", 
                       lu_op, a_val, b_val, expected_v, DO); end
            end
            
            test_count++;
        end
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
        
        // Test NOT A (LU_Op = 00)
        // NOT A: V = ~A
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        
        // Test A OR B (LU_Op = 01)
        // A OR B: V = A | B
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h12, 8'h34, 8'h36);
        check_logical_op(2'b01, 8'h80, 8'h01, 8'h81);
        
        // Test A AND B (LU_Op = 10)
        // A AND B: V = A & B
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h12, 8'h34, 8'h10);
        check_logical_op(2'b10, 8'hF0, 8'h0F, 8'h00);
        
        // Test A XOR B (LU_Op = 11)
        // A XOR B: V = A ^ B
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h12, 8'h34, 8'h26);
        check_logical_op(2'b11, 8'h80, 8'h01, 8'h81);
        
        // Additional edge cases
        // All ones and zeros
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        // Random patterns
        check_logical_op(2'b00, 8'hA5, 8'h00, 8'h5A);
        check_logical_op(2'b01, 8'hA5, 8'h5A, 8'hFF);
        check_logical_op(2'b10, 8'hA5, 8'h5A, 8'h00);
        check_logical_op(2'b11, 8'hA5, 8'h5A, 8'hFF);
        
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_SHIFT_ROTATE =====
module tb_REQ_ALU_SHIFT_ROTATE;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Expected DO=0x%02h, got 0x%02h", test_name, expected, DO); end
            end
        end
    endtask
    
    // Task to check W register
    task check_w(input [7:0] expected, input string test_name);
        begin
            if (W !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Expected W=0x%02h, got 0x%02h", test_name, expected, W); end
            end
        end
    endtask
    
    // Task to check flags
    task check_flags(input logic exp_z, input logic exp_dc, input logic exp_c, input string test_name);
        begin
            if (Z !== exp_z) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z flag mismatch. Expected %0b, got %0b", test_name, exp_z, Z); end
            if (DC !== exp_dc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC flag mismatch. Expected %0b, got %0b", test_name, exp_dc, DC); end
            if (C !== exp_c) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C flag mismatch. Expected %0b, got %0b", test_name, exp_c, C); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
    // Testbench variables
    integer test_count = 0;
    reg [7:0] expected_DO;
    reg expected_g;
    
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
            #5;
            Rst = 0;
            @(posedge Clk);
            #5;
        end
    endtask
    
    // Task to perform bit manipulation operation
    // ALU_Op[2:0] = bit position
    // ALU_Op[3] = set/clear (1=set, 0=clear)
    // ALU_Op[11:4] = 0 for bit manipulation (based on spec)
    task do_bit_op;
        input [2:0] bit_pos;
        input set_clear; // 1=set, 0=clear
        input [7:0] data_in;
        reg [7:0] expected_DO_local;
        reg expected_g_local;
        begin
            // Setup ALU_Op for bit manipulation
            ALU_Op = {8'h00, set_clear, bit_pos};
            DI = data_in;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #5; // Wait for outputs to settle
            
            // Calculate expected results
            if (set_clear)
                expected_DO_local = data_in | (8'h01 << bit_pos);
            else
                expected_DO_local = data_in & ~(8'h01 << bit_pos);
            
            expected_g_local = (data_in >> bit_pos) & 1'b1;
            
            // Check outputs
            if (DO !== expected_DO_local) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for bit %0d %s: expected %02h, got %02h", 
                       bit_pos, set_clear ? "set" : "clear", expected_DO_local, DO); end
            end
            
            if (g !== expected_g_local) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for bit %0d: expected %0b, got %0b",
                       bit_pos, expected_g_local, g); end
            end
            
            // Update expected values for subsequent checks
            expected_DO = expected_DO_local;
            expected_g = expected_g_local;
            test_count = test_count + 1;
        end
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
        
        // Test all bit positions with set operation on zero data
        do_bit_op(3'd0, 1'b1, 8'h00); // bit0_mask, set_bit
        do_bit_op(3'd1, 1'b1, 8'h00); // bit1_mask, set_bit
        do_bit_op(3'd2, 1'b1, 8'h00); // bit2_mask, set_bit
        do_bit_op(3'd3, 1'b1, 8'h00); // bit3_mask, set_bit
        do_bit_op(3'd4, 1'b1, 8'h00); // bit4_mask, set_bit
        do_bit_op(3'd5, 1'b1, 8'h00); // bit5_mask, set_bit
        do_bit_op(3'd6, 1'b1, 8'h00); // bit6_mask, set_bit
        do_bit_op(3'd7, 1'b1, 8'h00); // bit7_mask, set_bit
        
        // Test all bit positions with clear operation on all-ones data
        do_bit_op(3'd0, 1'b0, 8'hFF); // bit0_mask, clear_bit
        do_bit_op(3'd1, 1'b0, 8'hFF); // bit1_mask, clear_bit
        do_bit_op(3'd2, 1'b0, 8'hFF); // bit2_mask, clear_bit
        do_bit_op(3'd3, 1'b0, 8'hFF); // bit3_mask, clear_bit
        do_bit_op(3'd4, 1'b0, 8'hFF); // bit4_mask, clear_bit
        do_bit_op(3'd5, 1'b0, 8'hFF); // bit5_mask, clear_bit
        do_bit_op(3'd6, 1'b0, 8'hFF); // bit6_mask, clear_bit
        do_bit_op(3'd7, 1'b0, 8'hFF); // bit7_mask, clear_bit
        
        // Test with mixed data patterns
        do_bit_op(3'd0, 1'b1, 8'h55); // set bit 0 on 0x55
        do_bit_op(3'd3, 1'b1, 8'hAA); // set bit 3 on 0xAA
        do_bit_op(3'd5, 1'b0, 8'hFF); // clear bit 5 on 0xFF
        do_bit_op(3'd7, 1'b0, 8'h80); // clear bit 7 on 0x80
        
        // Test edge cases
        do_bit_op(3'd0, 1'b1, 8'h01); // set already set bit
        do_bit_op(3'd7, 1'b0, 8'h00); // clear already clear bit
        do_bit_op(3'd4, 1'b1, 8'hF0); // set bit in high nibble
        do_bit_op(3'd2, 1'b0, 8'h0F); // clear bit in low nibble
        
        // Test with CE=0 - no update should occur
        CE = 0;
        ALU_Op = {8'h00, 1'b1, 3'd3};
        DI = 8'h00;
        @(posedge Clk);
        #5;
        // DO should not change from previous value
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0: expected %02h, got %02h", expected_DO, DO); end
        end
        
        // Test with WE_PSW=0 - DO should still update
        CE = 1;
        WE_PSW = 0;
        ALU_Op = {8'h00, 1'b1, 3'd1};
        DI = 8'h00;
        @(posedge Clk);
        #5;
        // DO should update to 0x02
        if (DO !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch with WE_PSW=0: expected 02, got %02h", DO); end
        end
        expected_DO = 8'h02;
        
        // Test reset behavior
        apply_reset();
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO not reset to 0: got %02h", DO); end
        end
        
        // Verify all required scenarios were covered
        if (test_count < 24) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Not all scenarios tested: %0d tests performed", test_count); end
        end
        
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_TEST =====
module tb_REQ_ALU_BIT_TEST;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench local signals
    logic [7:0] expected_DO;
    logic expected_g;
    logic [7:0] expected_W;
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
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to perform bit test operation
    // bit_num: 0-7, set: 1 for test set, 0 for test clear
    // tst: 1 to enable test, 0 for no test
    task do_bit_test(input [2:0] bit_num, input set, input tst);
        begin
            logic [7:0] mask;
            logic [7:0] test_data;
            logic [11:0] op_code;
            
            mask = 8'h01 << bit_num;
            test_data = DI;
            
            // Build ALU_Op for bit test operation
            // Based on specification: ALU_Op[8] is Tst
            // Set signal is derived from ALU_Op[7] (as per DUT implementation)
            // Bit select is in ALU_Op[2:0]
            op_code = 12'h000;
            op_code[8] = tst;
            op_code[7] = set;
            op_code[2:0] = bit_num;
            ALU_Op = op_code;
            
            // Expected g output
            if (tst) begin
                if (set)
                    expected_g = (test_data & mask) != 0;
                else
                    expected_g = (test_data & mask) == 0;
            end else begin
                expected_g = 0;
            end
            
            // Drive inputs
            CE = 1;
            WE_PSW = 0;
            @(negedge Clk);
            
            // Check g output
            if (g !== expected_g) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %0d, got %0d (bit=%0d, set=%0d, tst=%0d, DI=%0h)",
                       expected_g, g, bit_num, set, tst, DI); end
            end
            
            // Check Z_Tst (should be 1 if DO is zero, but DO may not be updated in this test)
            // We'll check DO is not affected by bit test operation
            if (DO !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] DO should be 0 for bit test, got %0h", DO); end
            end
            
            CE = 0;
            @(negedge Clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: test_set_bit_present - bit 0 set, DI has bit 0 set
        DI = 8'h01;
        do_bit_test(3'd0, 1'b1, 1'b1);
        
        // Test 2: test_set_bit_absent - bit 1 set, DI has bit 1 clear
        DI = 8'h00;
        do_bit_test(3'd1, 1'b1, 1'b1);
        
        // Test 3: test_clear_bit_present - bit 2 clear, DI has bit 2 set
        DI = 8'h04;
        do_bit_test(3'd2, 1'b0, 1'b1);
        
        // Test 4: test_clear_bit_absent - bit 3 clear, DI has bit 3 clear
        DI = 8'h00;
        do_bit_test(3'd3, 1'b0, 1'b1);
        
        // Test 5: no_test - Tst low, g should be 0 regardless of bit
        DI = 8'hFF;
        do_bit_test(3'd4, 1'b1, 1'b0);
        
        // Test 6: Additional corner - all bits with set test
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            do_bit_test(i[2:0], 1'b1, 1'b1);
        end
        
        // Test 7: Additional corner - all bits with clear test
        for (int i = 0; i < 8; i++) begin
            DI = ~(8'h01 << i);
            do_bit_test(i[2:0], 1'b0, 1'b1);
        end
        
        // Test 8: No test with various DI values
        for (int i = 0; i < 8; i++) begin
            DI = i[2:0];
            do_bit_test(3'd0, 1'b1, 1'b0);
        end
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
    reg __req_done = 1'b0;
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
    
    // Task to apply reset with proper timing
    task apply_reset();
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        // Hold reset for two clock edges to ensure DO is cleared
        @(posedge Clk);
        @(posedge Clk);
        #2; // Sample after output settles
        // Check reset value while reset is still active
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] reset_active: DO = %02h, expected 00", DO); end
        end
        Rst = 0;
        @(posedge Clk);
        #2;
    endtask
    
    // Task to apply one operation and sample output
    task apply_op(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        // Drive stimulus well before clock edge
        ALU_Op = op;
        DI = di;
        KI = ki;
        CE = ce;
        WE_PSW = we_psw;
        #1; // Ensure stimulus settles before edge
        @(posedge Clk);
        #2; // Sample after output settles
    endtask
    
    // Task to check DO value
    task check_DO(input [7:0] expected, input string scenario);
        if (DO !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: DO = %02h, expected %02h", scenario, DO, expected); end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: Reset active
        apply_reset();
        
        // Test 2: Output addition (D_Sel = 2'b00, ALU_Op[7:6] = 00)
        // Initialize W to known value first
        apply_op(12'b00_0000_0000, 8'h00, 8'h00, 1, 0);
        // Now test addition: DI=0x05, W=0x00, expect DO=0x05
        apply_op(12'b00_0000_0000, 8'h05, 8'h00, 1, 0);
        check_DO(8'h05, "output_addition");
        
        // Test 3: Output logical (D_Sel = 2'b01, ALU_Op[7:6] = 01)
        // Logical AND: DI & W (W=0x05 from previous)
        apply_op(12'b01_0000_0000, 8'h0F, 8'h00, 1, 0);
        check_DO(8'h0F & 8'h05, "output_logical");
        
        // Test 4: Output shift (D_Sel = 2'b10, ALU_Op[7:6] = 10)
        // Shift left: S = W << 1 (W=0x05, expect 0x0A)
        apply_op(12'b10_0000_0000, 8'h00, 8'h00, 1, 0);
        check_DO(8'h0A, "output_shift");
        
        // Test 5: Output bit manipulation (D_Sel = 2'b11, ALU_Op[7:6] = 11)
        // Bit set: U = DI | Msk, where Msk = 1 << Bit
        // Set Bit = 2 (ALU_Op[2:0] = 010), DI = 0x00, expect DO = 0x04
        apply_op(12'b11_0000_0010, 8'h00, 8'h00, 1, 0);
        check_DO(8'h04, "output_bit_manip");
        
        // Additional edge cases
        // Test addition with carry (DI=0xFF, W=0x04, expect 0x03 with carry)
        apply_op(12'b00_0000_0000, 8'hFF, 8'h00, 1, 0);
        check_DO(8'h03, "output_addition_carry");
        
        // Test logical OR (DI=0xF0, W=0x03, expect 0xF3)
        apply_op(12'b01_0000_0001, 8'hF0, 8'h00, 1, 0);
        check_DO(8'hF3, "output_logical_or");
        
        // Test shift right (W=0x03, expect 0x01)
        apply_op(12'b10_0000_0001, 8'h00, 8'h00, 1, 0);
        check_DO(8'h01, "output_shift_right");
        
        // Test bit clear (DI=0xFF, Bit=2, expect 0xFB)
        apply_op(12'b11_0000_0010, 8'hFF, 8'h00, 1, 0);
        check_DO(8'hFB, "output_bit_clear");
        
        // Test CE disabled - DO should hold previous value
        apply_op(12'b00_0000_0000, 8'hAA, 8'h00, 0, 0);
        check_DO(8'hFB, "output_ce_disabled");
        
        // Test WE_PSW disabled - DO still updates
        apply_op(12'b00_0000_0000, 8'h01, 8'h00, 1, 0);
        check_DO(8'hFC, "output_we_psw_disabled");
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_ALU_W_REGISTER_UPDATE =====
module tb_REQ_ALU_W_REGISTER_UPDATE;
    reg __req_done = 1'b0;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst, g;
logic [7:0] W;
logic Z, DC, C;

// Testbench control
logic [7:0] expected_W;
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

// Task to apply stimulus and check W
task apply_and_check(
    input logic rst_val,
    input logic ce_val,
    input logic [11:0] alu_op,
    input logic [7:0] di_val,
    input logic [7:0] ki_val,
    input logic [7:0] expected_w,
    input string test_name
);
begin
    // Apply stimulus away from clock edge
    @(negedge Clk);
    Rst = rst_val;
    CE = ce_val;
    ALU_Op = alu_op;
    DI = di_val;
    KI = ki_val;
    WE_PSW = 0; // Not testing PSW here
    
    // Wait for clock edge and allow DUT to settle
    @(posedge Clk);
    #10; // Delay for DUT settling
    
    // Check W
    if (W !== expected_w) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", test_name, W, expected_w); end
    end
    
    test_count++;
end
endtask

// Task to check reset behavior
task check_reset();
begin
    // Apply reset and hold for multiple clock cycles
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h200; // WE_W = 1 (bit 9)
    DI = 8'hAA;
    KI = 8'h55;
    WE_PSW = 0;
    
    // Hold reset for 2 clock cycles
    @(posedge Clk);
    @(posedge Clk);
    #10;
    
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W); end
    end
    expected_W = 8'h00;
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    #10;
end
endtask

// Task to check write enabled behavior
task check_write_enabled();
begin
    // Test 1: Write enabled, CE high, using ALU_Op that passes DI through
    // ALU_Op[9]=1 (WE_W), ALU_Op[3:0]=0001 (pass DI to DO)
    apply_and_check(0, 1, 12'h201, 8'hAA, 8'h55, 8'hAA, "write_enabled_1");
    expected_W = 8'hAA;
    
    // Test 2: Write enabled with different data
    apply_and_check(0, 1, 12'h201, 8'hBB, 8'h66, 8'hBB, "write_enabled_2");
    expected_W = 8'hBB;
    
    // Test 3: Write enabled with zero data
    apply_and_check(0, 1, 12'h201, 8'h00, 8'h00, 8'h00, "write_enabled_3");
    expected_W = 8'h00;
    
    // Test 4: Write enabled with max data
    apply_and_check(0, 1, 12'h201, 8'hFF, 8'hFF, 8'hFF, "write_enabled_4");
    expected_W = 8'hFF;
    
    // Test 5: Write enabled with KI pass-through operation
    // ALU_Op[9]=1 (WE_W), ALU_Op[3:0]=0010 (pass KI to DO)
    apply_and_check(0, 1, 12'h202, 8'hAA, 8'h55, 8'h55, "write_enabled_ki");
    expected_W = 8'h55;
end
endtask

// Task to check write disabled behavior
task check_write_disabled();
begin
    // Set initial W value
    apply_and_check(0, 1, 12'h201, 8'hAA, 8'h55, 8'hAA, "write_disabled_setup");
    expected_W = 8'hAA;
    
    // Test 1: Write disabled (WE_W = 0), CE high
    apply_and_check(0, 1, 12'h001, 8'hBB, 8'h66, 8'hAA, "write_disabled_1");
    
    // Test 2: Write disabled with different ALU_Op
    apply_and_check(0, 1, 12'h101, 8'hCC, 8'h77, 8'hAA, "write_disabled_2");
    
    // Test 3: Write disabled with WE_W = 0 but other bits set
    apply_and_check(0, 1, 12'h0FF, 8'hDD, 8'h88, 8'hAA, "write_disabled_3");
    
    // Test 4: Write disabled with WE_W = 0 and CE high, different data
    apply_and_check(0, 1, 12'h001, 8'hEE, 8'h99, 8'hAA, "write_disabled_4");
end
endtask

// Task to check clock disabled behavior
task check_clock_disabled();
begin
    // Set initial W value
    apply_and_check(0, 1, 12'h201, 8'hAA, 8'h55, 8'hAA, "clock_disabled_setup");
    expected_W = 8'hAA;
    
    // Test 1: CE low, WE_W high - W should retain
    apply_and_check(0, 0, 12'h201, 8'hBB, 8'h66, 8'hAA, "clock_disabled_1");
    
    // Test 2: CE low, WE_W low - W should retain
    apply_and_check(0, 0, 12'h001, 8'hCC, 8'h77, 8'hAA, "clock_disabled_2");
    
    // Test 3: CE low, WE_W high, different data
    apply_and_check(0, 0, 12'h201, 8'hDD, 8'h88, 8'hAA, "clock_disabled_3");
    
    // Test 4: CE low, WE_W low, different data
    apply_and_check(0, 0, 12'h101, 8'hEE, 8'h99, 8'hAA, "clock_disabled_4");
    
    // Test 5: CE low with reset low
    apply_and_check(0, 0, 12'h201, 8'hFF, 8'hAA, 8'hAA, "clock_disabled_5");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    WE_PSW = 0;
    expected_W = 8'h00;
    
    // Wait for initial reset
    #20;
    
    // Run tests
    check_reset();
    check_write_enabled();
    check_write_disabled();
    check_clock_disabled();
    
    // Additional edge cases
    // Test: Reset while CE low
    @(negedge Clk);
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h201;
    DI = 8'h11;
    KI = 8'h22;
    @(posedge Clk);
    @(posedge Clk);
    #10;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_ce_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Test: Reset while WE_W low
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h001;
    DI = 8'h33;
    KI = 8'h44;
    @(posedge Clk);
    @(posedge Clk);
    #10;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_we_w_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    #10;
    
    // Test: Write enabled after reset
    apply_and_check(0, 1, 12'h201, 8'hAB, 8'hCD, 8'hAB, "post_reset_write");
    expected_W = 8'hAB;
    
    // Test: Write disabled after write enabled
    apply_and_check(0, 1, 12'h001, 8'hEF, 8'h12, 8'hAB, "post_write_disabled");
    
    // Test: CE low after write enabled
    apply_and_check(0, 0, 12'h201, 8'h34, 8'h56, 8'hAB, "post_ce_low");
    
    // Test: Multiple writes in sequence
    apply_and_check(0, 1, 12'h201, 8'h01, 8'h02, 8'h01, "seq_write_1");
    expected_W = 8'h01;
    apply_and_check(0, 1, 12'h201, 8'h03, 8'h04, 8'h03, "seq_write_2");
    expected_W = 8'h03;
    apply_and_check(0, 1, 12'h201, 8'h05, 8'h06, 8'h05, "seq_write_3");
    expected_W = 8'h05;
    
    // Test: Write with all ones and zeros
    apply_and_check(0, 1, 12'h201, 8'h00, 8'hFF, 8'h00, "write_all_zeros");
    expected_W = 8'h00;
    apply_and_check(0, 1, 12'h201, 8'hFF, 8'h00, 8'hFF, "write_all_ones");
    expected_W = 8'hFF;
    
    // Test: Write with alternating pattern
    apply_and_check(0, 1, 12'h201, 8'hAA, 8'h55, 8'hAA, "write_alternating");
    expected_W = 8'hAA;
    
    // Test: CE low with WE_W high after write
    apply_and_check(0, 0, 12'h201, 8'hFF, 8'hFF, 8'hAA, "ce_low_after_write");
    
    // Test: CE high with WE_W low after CE low
    apply_and_check(0, 1, 12'h001, 8'h00, 8'h00, 8'hAA, "ce_high_we_low");
    
    // Test: Reset clears W even with CE low
    @(negedge Clk);
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h201;
    DI = 8'hFF;
    KI = 8'hFF;
    @(posedge Clk);
    @(posedge Clk);
    #10;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_clears_w_ce_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    #10;
    
    // Final check: W should be 0 after reset
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] final_reset_check: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Display summary
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE] All %0d tests passed", test_count);
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Testbench timeout"); end
end

endmodule

// ===== Requirement Group: REQ_ALU_ZERO_FLAG =====
module tb_REQ_ALU_ZERO_FLAG;
    reg __req_done = 1'b0;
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
    
    // Task to wait for clock edge and sample
    task wait_clk();
        @(posedge Clk);
        #1;
    endtask
    
    // Task to set DO to a specific value through ALU operation
    // Uses ALU_Op=0 (likely passes DI through or similar)
    task set_do_value(input logic [7:0] do_value);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h000; // Operation that sets DO from DI
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO was set correctly
        if (DO !== do_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_do_value: Expected DO=%02h, got DO=%02h", do_value, DO); end
        end
    endtask
    
    // Task to set Z flag via DO[2] (WE_PSW=1, Z_Sel=0)
    task set_z_via_do2(input logic [7:0] do_value);
        // First establish DO value
        set_do_value(do_value);
        // Then apply WE_PSW to update Z from DO[2]
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h000; // Z_Sel=0, WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO still has expected value
        if (DO !== do_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_z_via_do2: Expected DO=%02h, got DO=%02h", do_value, DO); end
        end
    endtask
    
    // Task to set Z via Z_Tst (Z_Sel=1)
    task set_z_via_ztst(input logic [7:0] do_value);
        // First establish DO value
        set_do_value(do_value);
        // Then apply Z_Sel to update Z from Z_Tst
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h020; // Z_Sel=1 (bit 5), WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
        // Verify DO still has expected value
        if (DO !== do_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_z_via_ztst: Expected DO=%02h, got DO=%02h", do_value, DO); end
        end
    endtask
    
    // Task to check Z value
    task check_z(input logic expected, input string scenario);
        if (Z !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z=%0b, got Z=%0b", scenario, expected, Z); end
        end
        test_count++;
    endtask
    
    // Task to check Z_Tst
    task check_ztst(input logic expected, input string scenario);
        if (Z_Tst !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z_Tst=%0b, got Z_Tst=%0b", scenario, expected, Z_Tst); end
        end
        test_count++;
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
        
        // Test 1: reset_active
        apply_reset();
        check_z(0, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: psw_write_enabled - set Z via DO[2]
        // First set DO to have bit 2 = 1
        set_z_via_do2(8'h04); // DO[2]=1
        check_z(1, "psw_write_enabled_set");
        
        // Now set DO to have bit 2 = 0
        set_z_via_do2(8'h00); // DO[2]=0
        check_z(0, "psw_write_enabled_clear");
        $display("PASS: psw_write_enabled");
        
        // Test 3: psw_write_disabled - Z retains value
        // Set Z to 1 first
        set_z_via_do2(8'h04);
        check_z(1, "psw_write_disabled_setup");
        
        // Now disable WE_PSW, Z should retain
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h000; // Z_Sel=0
        DI = 8'h00; // DO[2]=0 but WE_PSW=0
        wait_clk();
        check_z(1, "psw_write_disabled_retain");
        $display("PASS: psw_write_disabled");
        
        // Test 4: clock_disabled - Z retains value
        // Set Z to 0 first
        set_z_via_do2(8'h00);
        check_z(0, "clock_disabled_setup");
        
        // Disable clock (CE=0), Z should retain
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'h000;
        DI = 8'h04; // Would set Z=1 if clock enabled
        wait_clk();
        check_z(0, "clock_disabled_retain");
        $display("PASS: clock_disabled");
        
        // Test 5: zero_test_zero_result
        // Set Z via Z_Tst when DO=0
        set_z_via_ztst(8'h00); // DO=0, Z_Tst should be 1
        check_ztst(1, "zero_test_zero_result_ztst");
        check_z(1, "zero_test_zero_result_z");
        $display("PASS: zero_test_zero_result");
        
        // Test 6: zero_test_nonzero_result
        // Set Z via Z_Tst when DO!=0
        set_z_via_ztst(8'h01); // DO=1, Z_Tst should be 0
        check_ztst(0, "zero_test_nonzero_result_ztst");
        check_z(0, "zero_test_nonzero_result_z");
        $display("PASS: zero_test_nonzero_result");
        
        // Additional edge case: Z_Sel=1 but CE=0, Z retains
        // Set Z to 1 first
        set_z_via_do2(8'h04);
        check_z(1, "ztst_ce_disabled_setup");
        
        CE = 0;
        ALU_Op = 12'h020; // Z_Sel=1
        DI = 8'h00; // Would set Z=1 if enabled
        wait_clk();
        check_z(1, "ztst_ce_disabled_retain");
        $display("PASS: ztst_ce_disabled");
        
        // Edge case: Z_Sel=1, WE_PSW=1, but Z_Sel takes priority
        set_z_via_ztst(8'h00); // Z=1 via Z_Tst
        check_z(1, "ztst_priority_setup");
        
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h020; // Z_Sel=1
        DI = 8'h01; // DO=1, Z_Tst=0, but Z_Sel=1 so Z=Z_Tst=0
        wait_clk();
        check_z(0, "ztst_priority");
        $display("PASS: ztst_priority");
        
        // Final check
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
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
            @(negedge Clk);
            Rst = 0;
            @(posedge Clk);
            @(negedge Clk);
        end
    endtask
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle;
        input rst_val;
        input ce_val;
        input we_psw_val;
        input [11:0] alu_op_val;
        input [7:0] di_val;
        input [7:0] ki_val;
        input expected_dc;
        input [255:0] scenario;
        
        reg expected_dc_reg;
        reg [255:0] scenario_reg;
        
        begin
            expected_dc_reg = expected_dc;
            scenario_reg = scenario;
            
            // Set inputs away from clock edge
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            
            // Wait for rising edge and settle
            @(posedge Clk);
            #1;
            
            // Check DC
            if (DC !== expected_dc_reg) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] %0s: DC = %b, expected %b", scenario_reg, DC, expected_dc_reg); end
            end
            
            // Wait for negedge to complete cycle
            @(negedge Clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Scenario: reset_active
        apply_reset();
        if (DC !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] reset_active: DC = %b, expected 0", DC); end
        end
        
        // Scenario: digit_carry_selected
        // Set up addition that produces C3=1 (lower nibble carry)
        // A=0x0F, B=0x01 => lower nibble: 0xF+0x1=0x10, C3=1
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // Use ALU_Op = 12'h030 (bits 4,5 set for DC_Sel, addition operation)
        // First set W to 0x01 using a move operation
        // Use ALU_Op = 12'h001 (move KI to W)
        apply_cycle(0, 1, 0, 12'h001, 8'h00, 8'h01, 0, "setup_W"); // Move KI to W
        
        // Verify W was set correctly
        if (W !== 8'h01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] setup_W: W = %h, expected 01", W); end
        end
        
        // Now test digit carry with C3=1
        // DI=0x0F, W=0x01, addition => 0x10, C3=1
        // DC_Sel=1, so DC should become C3=1
        apply_cycle(0, 1, 0, 12'h030, 8'h0F, 8'h00, 1, "digit_carry_selected_C3_1");
        
        // Test digit carry with C3=0
        // DI=0x0E, W=0x01, addition => 0x0F, C3=0
        apply_cycle(0, 1, 0, 12'h030, 8'h0E, 8'h00, 0, "digit_carry_selected_C3_0");
        
        // Scenario: psw_write_enabled
        // DC_Sel=0, WE_PSW=1, DC should become DO[1]
        // Set up operation where DO[1]=1
        // Use ALU_Op with DC_Sel=0 (bit5=0 or bit4=0), WE_PSW=1
        // ALU_Op = 12'h010 (bit4=1, bit5=0 => DC_Sel=0)
        // Set DI=0x02 so DO[1]=1 (assuming DO=DI for this op)
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "psw_write_enabled_DO1_1");
        
        // Test DO[1]=0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "psw_write_enabled_DO1_0");
        
        // Scenario: psw_write_disabled
        // DC_Sel=0, WE_PSW=0, DC should retain value
        // First set DC to known value (1) via psw_write_enabled
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "setup_DC_1");
        // Now with WE_PSW=0, DC should stay 1
        apply_cycle(0, 1, 0, 12'h010, 8'h00, 8'h00, 1, "psw_write_disabled_retain_1");
        
        // Test retain 0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "setup_DC_0");
        apply_cycle(0, 1, 0, 12'h010, 8'h02, 8'h00, 0, "psw_write_disabled_retain_0");
        
        // Scenario: clock_disabled
        // CE=0, DC should retain value
        // Set DC to 1 first
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "setup_DC_1_ce");
        // Now with CE=0, DC should stay 1 even with DC_Sel=1
        apply_cycle(0, 0, 0, 12'h030, 8'h0F, 8'h00, 1, "clock_disabled_retain_1");
        
        // Test retain 0 with CE=0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "setup_DC_0_ce");
        apply_cycle(0, 0, 0, 12'h030, 8'h0F, 8'h00, 0, "clock_disabled_retain_0");
        
        // Additional edge case: reset during operation
        apply_cycle(1, 1, 1, 12'h030, 8'h0F, 8'h00, 0, "reset_during_op");
        
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_ALU_CARRY_FLAG =====
module tb_REQ_ALU_CARRY_FLAG;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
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
    
    // Helper task to apply stimulus and wait for clock edge
    task apply_and_wait(input logic rst_val, ce_val, we_psw_val,
                        input logic [11:0] alu_op_val,
                        input logic [7:0] di_val, ki_val,
                        output logic c_out);
        begin
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            @(negedge Clk);
            c_out = C;
        end
    endtask
    
    // Helper task to set C flag to known state using PSW write
    // Uses ALU_Op with C_Sel=0 (bit 3=0) and DI passed through to DO
    task set_c_flag(input logic value);
        logic c_out;
        begin
            // Use ALU_Op that passes DI to DO (e.g., move operation)
            // C_Sel=0 (bit 3=0), WE_PSW=1 to load DO[0] into C
            apply_and_wait(0, 1, 1, 12'h000, {7'b0, value}, 8'h00, c_out);
            if (c_out !== value)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C flag to %0d (got %0d)", value, c_out); end
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        logic c_out;
        begin
            // First set C flag to known non-zero state
            set_c_flag(1);
            
            // Now apply reset
            apply_and_wait(1, 1, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C flag (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: carry_from_addition
    task test_carry_from_addition();
        logic c_out;
        begin
            // Test addition with carry: A=0xFF, B=0x01
            // ALU_Op with C_Sel set (bit 3=1) for addition
            apply_and_wait(0, 1, 1, 12'h008, 8'hFF, 8'h01, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not set correctly (got %0d)", c_out); end
            
            // Test no carry case: A=0x01, B=0x01
            apply_and_wait(0, 1, 1, 12'h008, 8'h01, 8'h01, c_out);
            if (c_out !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry incorrectly set (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: psw_write_enabled
    task test_psw_write_enabled();
        logic c_out;
        begin
            // Set C flag via PSW write (DO[0] = 1)
            // ALU_Op with C_Sel=0, WE_PSW=1
            apply_and_wait(0, 1, 1, 12'h000, 8'h01, 8'h00, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not set C flag (got %0d)", c_out); end
            
            // Clear C flag via PSW write (DO[0] = 0)
            apply_and_wait(0, 1, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not clear C flag (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: psw_write_disabled
    task test_psw_write_disabled();
        logic c_out;
        begin
            // First set C flag
            set_c_flag(1);
            
            // Now try to change C with WE_PSW=0, should hold
            apply_and_wait(0, 1, 0, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C flag changed when WE_PSW=0 (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: clock_disabled
    task test_clock_disabled();
        logic c_out;
        begin
            // First set C flag
            set_c_flag(1);
            
            // Now disable clock enable, C should hold
            apply_and_wait(0, 0, 1, 12'h000, 8'h00, 8'h00, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C flag changed when CE=0 (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: carry_from_shift_right
    task test_carry_from_shift_right();
        logic c_out;
        begin
            // Shift right: A[0] should be captured in C
            // S_Dir=0 (bit 4=0) for right shift, C_Sel=1 (bit 3=1)
            // ALU_Op: 12'h008 (C_Sel=1, S_Dir=0)
            apply_and_wait(0, 1, 1, 12'h008, 8'h01, 8'h00, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Right shift carry not captured (got %0d)", c_out); end
            
            // Test with A[0]=0
            apply_and_wait(0, 1, 1, 12'h008, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Right shift carry incorrectly set (got %0d)", c_out); end
        end
    endtask
    
    // Test scenario: carry_from_shift_left
    task test_carry_from_shift_left();
        logic c_out;
        begin
            // Shift left: A[7] should be captured in C
            // S_Dir=1 (bit 4=1) for left shift, C_Sel=1 (bit 3=1)
            // ALU_Op: 12'h018 (C_Sel=1, S_Dir=1)
            apply_and_wait(0, 1, 1, 12'h018, 8'h80, 8'h00, c_out);
            if (c_out !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Left shift carry not captured (got %0d)", c_out); end
            
            // Test with A[7]=0
            apply_and_wait(0, 1, 1, 12'h018, 8'h00, 8'h00, c_out);
            if (c_out !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Left shift carry incorrectly set (got %0d)", c_out); end
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Wait for initial reset
        @(negedge Clk);
        Rst = 1;
        @(posedge Clk);
        @(negedge Clk);
        Rst = 0;
        
        // Run all test scenarios
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
