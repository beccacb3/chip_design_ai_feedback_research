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
    
    // Task to check operand selection for ADD operation (opcode 0x001)
    // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0
    task check_a_sel_immediate();
        logic [7:0] expected;
        begin
            // Initialize W to known value
            apply_reset();
            // Set W to 0x10 using a simple move operation (opcode 0x00A - MOVWF)
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            if (W !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W initialization failed"); end
            
            // Test A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0
            // ADD W + KI: W=0x10, KI=0x20 => 0x30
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
            // Set W to 0x10
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            // Test A_Sel=1 (DI), B_Sel=0 (W), B_Inv=0
            // ADD W + DI: W=0x10, DI=0x20 => 0x30
            do_operation(12'h011, 8'h20, 8'h00, 1, 1);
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
            // Set W to 0x10
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            // Test B_Sel=0 (W), A_Sel=0 (KI)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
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
            // Set W to 0x10
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            // Test B_Sel=1 (0), A_Sel=0 (KI)
            // ADD KI + 0: KI=0x20 => 0x20
            do_operation(12'h009, 8'h00, 8'h20, 1, 1);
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
            // Set W to 0x10
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            // Test B_Inv=1, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + ~W: KI=0x20, ~W=0xEF => 0x20 + 0xEF = 0x10F, lower 8 bits = 0x0F
            do_operation(12'h005, 8'h00, 8'h20, 1, 1);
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
            // Set W to 0x10
            do_operation(12'h00A, 8'h10, 8'h00, 1, 0);
            // Test B_Inv=0, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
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
    reg [7:0] expected_W;
    reg expected_Z, expected_DC, expected_C;
    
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
    
    // Task to perform bit manipulation operation
    task do_bit_op;
        input [2:0] bit_pos;
        input set_clear; // 1=set, 0=clear
        input [7:0] data_in;
        begin
            // Setup ALU_Op for bit manipulation
            // ALU_Op[2:0] = bit position
            // ALU_Op[3] = set/clear (1=set, 0=clear)
            // ALU_Op[11:4] = operation code for bit manipulation
            ALU_Op = {8'hA0, set_clear, bit_pos}; // Using 0xA0 as operation code prefix
            DI = data_in;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #1;
            
            // Calculate expected results
            if (set_clear)
                expected_DO = data_in | (8'h01 << bit_pos);
            else
                expected_DO = data_in & ~(8'h01 << bit_pos);
            
            expected_g = (data_in >> bit_pos) & 1'b1;
            
            // Check outputs
            if (DO !== expected_DO) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for bit %0d %s: expected %02h, got %02h", 
                       bit_pos, set_clear ? "set" : "clear", expected_DO, DO); end
            end
            
            if (g !== expected_g) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for bit %0d: expected %0b, got %0b",
                       bit_pos, expected_g, g); end
            end
            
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
        
        // Test all bit positions with set operation
        do_bit_op(3'd0, 1'b1, 8'h00); // bit0_mask, set_bit
        do_bit_op(3'd1, 1'b1, 8'h00); // bit1_mask, set_bit
        do_bit_op(3'd2, 1'b1, 8'h00); // bit2_mask, set_bit
        do_bit_op(3'd3, 1'b1, 8'h00); // bit3_mask, set_bit
        do_bit_op(3'd4, 1'b1, 8'h00); // bit4_mask, set_bit
        do_bit_op(3'd5, 1'b1, 8'h00); // bit5_mask, set_bit
        do_bit_op(3'd6, 1'b1, 8'h00); // bit6_mask, set_bit
        do_bit_op(3'd7, 1'b1, 8'h00); // bit7_mask, set_bit
        
        // Test all bit positions with clear operation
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
        
        // Disable CE and verify no update
        CE = 0;
        ALU_Op = {8'hA0, 1'b1, 3'd3};
        DI = 8'h00;
        @(posedge Clk);
        #1;
        // DO should not change
        if (DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0"); end
        end
        
        // Test with WE_PSW=0 (flags should not update)
        CE = 1;
        WE_PSW = 0;
        ALU_Op = {8'hA0, 1'b1, 3'd1};
        DI = 8'h00;
        @(posedge Clk);
        #1;
        // DO should still update
        if (DO !== 8'h02) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch with WE_PSW=0: expected 02, got %02h", DO); end
        end
        
        // Test reset behavior
        apply_reset();
        if (DO !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO not reset to 0"); end
        end
        
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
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
            
            mask = 8'h01 << bit_num;
            test_data = DI;
            
            // Set ALU_Op for bit test operation
            // Based on spec: ALU_Op[8] is Tst, ALU_Op[7] is Set
            ALU_Op = 12'h000;
            ALU_Op[8] = tst;
            ALU_Op[7] = set;
            // Set bit select in ALU_Op[2:0]
            ALU_Op[2:0] = bit_num;
            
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
    
    // Task to apply reset
    task apply_reset();
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to apply one operation and sample output
    task apply_op(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        ALU_Op = op;
        DI = di;
        KI = ki;
        CE = ce;
        WE_PSW = we_psw;
        @(posedge Clk);
        #1; // Sample after clock edge
    endtask
    
    // Task to check DO value
    task check_DO(input [7:0] expected, input string scenario);
        if (DO !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: DO = %02h, expected %02h", scenario, DO, expected); end
        end
    endtask
    
    // Task to check reset condition
    task check_reset();
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        check_DO(8'h00, "reset_active");
        Rst = 0;
        @(posedge Clk);
        #1;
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
        check_reset();
        
        // Test 2: Output addition (D_Sel = 2'b00, ALU_Op[7:6] = 00)
        // Addition: A = DI, B = W, Y = B, X = A + Y + C_In
        // Set W to known value first
        apply_op(12'b00_0000_0000, 8'h00, 8'h00, 1, 0); // Initialize W
        // Now test addition: DI=0x05, W=0x03, expect DO=0x08
        apply_op(12'b00_0000_0000, 8'h05, 8'h00, 1, 0);
        check_DO(8'h08, "output_addition");
        
        // Test 3: Output logical (D_Sel = 2'b01, ALU_Op[7:6] = 01)
        // Logical AND: DI & W
        apply_op(12'b01_0000_0000, 8'h0F, 8'h00, 1, 0);
        check_DO(8'h0F & 8'h08, "output_logical");
        
        // Test 4: Output shift (D_Sel = 2'b10, ALU_Op[7:6] = 10)
        // Shift left: S = W << 1
        apply_op(12'b10_0000_0000, 8'h00, 8'h00, 1, 0);
        check_DO(8'h10, "output_shift");
        
        // Test 5: Output bit manipulation (D_Sel = 2'b11, ALU_Op[7:6] = 11)
        // Bit set: U = DI | Msk, where Msk = 1 << Bit
        // Set Bit = 2 (ALU_Op[2:0] = 010), DI = 0x00, expect DO = 0x04
        apply_op(12'b11_0000_0010, 8'h00, 8'h00, 1, 0);
        check_DO(8'h04, "output_bit_manip");
        
        // Additional edge cases
        // Test addition with carry
        apply_op(12'b00_0000_0000, 8'hFF, 8'h00, 1, 0);
        check_DO(8'h07, "output_addition_carry");
        
        // Test logical OR
        apply_op(12'b01_0000_0001, 8'hF0, 8'h00, 1, 0);
        check_DO(8'hF7, "output_logical_or");
        
        // Test shift right
        apply_op(12'b10_0000_0001, 8'h00, 8'h00, 1, 0);
        check_DO(8'h03, "output_shift_right");
        
        // Test bit clear
        apply_op(12'b11_0000_0010, 8'hFF, 8'h00, 1, 0);
        check_DO(8'hFB, "output_bit_clear");
        
        // Test CE disabled - DO should hold previous value
        apply_op(12'b00_0000_0000, 8'hAA, 8'h00, 0, 0);
        check_DO(8'hFB, "output_ce_disabled");
        
        // Test WE_PSW disabled - flags not updated but DO still updates
        apply_op(12'b00_0000_0000, 8'h01, 8'h00, 1, 0);
        check_DO(8'hFC, "output_we_psw_disabled");
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected X values
    always @(posedge Clk) begin
        if (Rst === 1'bx || Clk === 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Unknown value on control signals"); end
        end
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
    
    // Wait for clock edge
    @(posedge Clk);
    #1; // Sample after edge
    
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
    // Apply reset
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h200; // WE_W = 1 (bit 9)
    DI = 8'hAA;
    KI = 8'h55;
    WE_PSW = 0;
    
    @(posedge Clk);
    #1;
    
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W); end
    end
    expected_W = 8'h00;
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
end
endtask

// Task to check write enabled behavior
task check_write_enabled();
begin
    // Test 1: Write enabled, CE high
    apply_and_check(0, 1, 12'h200, 8'hAA, 8'h55, 8'h55, "write_enabled_1");
    expected_W = 8'h55;
    
    // Test 2: Write enabled with different data
    apply_and_check(0, 1, 12'h200, 8'hBB, 8'h66, 8'h66, "write_enabled_2");
    expected_W = 8'h66;
    
    // Test 3: Write enabled with zero data
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h00, 8'h00, "write_enabled_3");
    expected_W = 8'h00;
    
    // Test 4: Write enabled with max data
    apply_and_check(0, 1, 12'h200, 8'hFF, 8'hFF, 8'hFF, "write_enabled_4");
    expected_W = 8'hFF;
end
endtask

// Task to check write disabled behavior
task check_write_disabled();
begin
    // Set initial W value
    apply_and_check(0, 1, 12'h200, 8'hAA, 8'h55, 8'h55, "write_disabled_setup");
    expected_W = 8'h55;
    
    // Test 1: Write disabled (WE_W = 0), CE high
    apply_and_check(0, 1, 12'h000, 8'hBB, 8'h66, 8'h55, "write_disabled_1");
    
    // Test 2: Write disabled with different ALU_Op
    apply_and_check(0, 1, 12'h100, 8'hCC, 8'h77, 8'h55, "write_disabled_2");
    
    // Test 3: Write disabled with WE_W = 0 but other bits set
    apply_and_check(0, 1, 12'h0FF, 8'hDD, 8'h88, 8'h55, "write_disabled_3");
    
    // Test 4: Write disabled with WE_W = 0 and CE high, different data
    apply_and_check(0, 1, 12'h001, 8'hEE, 8'h99, 8'h55, "write_disabled_4");
end
endtask

// Task to check clock disabled behavior
task check_clock_disabled();
begin
    // Set initial W value
    apply_and_check(0, 1, 12'h200, 8'hAA, 8'h55, 8'h55, "clock_disabled_setup");
    expected_W = 8'h55;
    
    // Test 1: CE low, WE_W high - W should retain
    apply_and_check(0, 0, 12'h200, 8'hBB, 8'h66, 8'h55, "clock_disabled_1");
    
    // Test 2: CE low, WE_W low - W should retain
    apply_and_check(0, 0, 12'h000, 8'hCC, 8'h77, 8'h55, "clock_disabled_2");
    
    // Test 3: CE low, WE_W high, different data
    apply_and_check(0, 0, 12'h200, 8'hDD, 8'h88, 8'h55, "clock_disabled_3");
    
    // Test 4: CE low, WE_W low, different data
    apply_and_check(0, 0, 12'h100, 8'hEE, 8'h99, 8'h55, "clock_disabled_4");
    
    // Test 5: CE low with reset low
    apply_and_check(0, 0, 12'h200, 8'hFF, 8'hAA, 8'h55, "clock_disabled_5");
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
    ALU_Op = 12'h200;
    DI = 8'h11;
    KI = 8'h22;
    @(posedge Clk);
    #1;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_ce_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Test: Reset while WE_W low
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h000;
    DI = 8'h33;
    KI = 8'h44;
    @(posedge Clk);
    #1;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_we_w_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    
    // Test: Write enabled after reset
    apply_and_check(0, 1, 12'h200, 8'hAB, 8'hCD, 8'hCD, "post_reset_write");
    expected_W = 8'hCD;
    
    // Test: Write disabled after write enabled
    apply_and_check(0, 1, 12'h000, 8'hEF, 8'h12, 8'hCD, "post_write_disabled");
    
    // Test: CE low after write enabled
    apply_and_check(0, 0, 12'h200, 8'h34, 8'h56, 8'hCD, "post_ce_low");
    
    // Test: Multiple writes in sequence
    apply_and_check(0, 1, 12'h200, 8'h01, 8'h02, 8'h02, "seq_write_1");
    expected_W = 8'h02;
    apply_and_check(0, 1, 12'h200, 8'h03, 8'h04, 8'h04, "seq_write_2");
    expected_W = 8'h04;
    apply_and_check(0, 1, 12'h200, 8'h05, 8'h06, 8'h06, "seq_write_3");
    expected_W = 8'h06;
    
    // Test: Write with all ones and zeros
    apply_and_check(0, 1, 12'h200, 8'h00, 8'hFF, 8'hFF, "write_all_ones");
    expected_W = 8'hFF;
    apply_and_check(0, 1, 12'h200, 8'hFF, 8'h00, 8'h00, "write_all_zeros");
    expected_W = 8'h00;
    
    // Test: Write with alternating pattern
    apply_and_check(0, 1, 12'h200, 8'hAA, 8'h55, 8'h55, "write_alternating");
    expected_W = 8'h55;
    
    // Test: CE low with WE_W high after write
    apply_and_check(0, 0, 12'h200, 8'hFF, 8'hFF, 8'h55, "ce_low_after_write");
    
    // Test: CE high with WE_W low after CE low
    apply_and_check(0, 1, 12'h000, 8'h00, 8'h00, 8'h55, "ce_high_we_low");
    
    // Test: Reset clears W even with CE low
    @(negedge Clk);
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h200;
    DI = 8'hFF;
    KI = 8'hFF;
    @(posedge Clk);
    #1;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_clears_w_ce_low: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    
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
    
    // Task to set Z flag via DO[2] (WE_PSW=1, Z_Sel=0)
    task set_z_via_do2(input logic [7:0] do_value);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h000; // Z_Sel=0, WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
    endtask
    
    // Task to set Z via Z_Tst (Z_Sel=1)
    task set_z_via_ztst(input logic [7:0] do_value);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h020; // Z_Sel=1 (bit 5), WE_W=0
        DI = do_value;
        KI = 8'h00;
        wait_clk();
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

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
