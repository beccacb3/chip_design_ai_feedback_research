`timescale 1ns/1ps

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
    
    // Task to initialize W register through DUT operation
    // Use a simple move operation: W = DI
    // Assuming ALU_Op bit pattern for W write: bit0=1, bit1=0, bit2=0, bit3=0
    // This is a placeholder - actual opcode depends on DUT implementation
    task init_w(input [7:0] value);
        CE = 1;
        WE_PSW = 0;
        DI = value;
        KI = 8'h00;
        ALU_Op = 12'h001; // Assume this writes W = DI
        @(posedge Clk);
        #1;
        CE = 0;
    endtask
    
    // Task to perform addition operation
    // ALU_Op bits: [11:8] control, [7:0] operation
    // For addition: ALU_Op = 12'h001 (assuming bit 0 selects add)
    // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    task perform_add(input [7:0] a_val, input [7:0] b_val, input cin, input [1:0] scenario);
        reg [8:0] sum_temp;
        reg [7:0] expected_X;
        reg expected_C3, expected_C7;
        reg [7:0] expected_DO;
        reg expected_Z, expected_DC, expected_C;
        
        // Set up inputs
        CE = 1;
        WE_PSW = 1;
        DI = a_val;
        KI = b_val;
        
        // Configure ALU_Op for addition
        // Assuming: bit0=add, bit1=carry_in, bits[3:2]=A_Sel, bits[5:4]=B_Sel, bit6=B_Inv
        // For simplicity, use direct control: A=KI, B=W, no invert, carry_in=cin
        ALU_Op = 12'h001 | (cin ? 12'h002 : 12'h000);
        
        // Apply stimulus
        @(posedge Clk);
        #1;
        
        // Calculate expected results
        sum_temp = a_val + b_val + cin;
        expected_X = sum_temp[7:0];
        expected_C7 = sum_temp[8];
        expected_C3 = (a_val[3:0] + b_val[3:0] + cin) > 4'hF;
        
        // Check X (via DO output)
        if (DO !== expected_X) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: X mismatch. Expected %02h, got %02h", scenario, expected_X, DO); end
        end
        
        // Check C7 (carry flag)
        if (C !== expected_C7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: C7 mismatch. Expected %0b, got %0b", scenario, expected_C7, C); end
        end
        
        // Check C3 (digit carry flag)
        if (DC !== expected_C3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: C3 mismatch. Expected %0b, got %0b", scenario, expected_C3, DC); end
        end
        
        // Check Z flag
        expected_Z = (expected_X == 8'h00);
        if (Z !== expected_Z) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: Z flag mismatch. Expected %0b, got %0b", scenario, expected_Z, Z); end
        end
        
        // Check Z_Tst
        if (Z_Tst !== expected_Z) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: Z_Tst mismatch. Expected %0b, got %0b", scenario, expected_Z, Z_Tst); end
        end
        
        CE = 0;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Initialize W register through DUT operation
        init_w(8'h00);
        
        // Scenario 1: lower_nibble_add - simple addition without carry
        // A=0x05, B=0x03, cin=0 -> X=0x08, C3=0, C7=0
        perform_add(8'h05, 8'h03, 1'b0, 1);
        
        // Scenario 2: lower_nibble_carry - addition causing lower nibble carry
        // A=0x0F, B=0x01, cin=0 -> X=0x10, C3=1, C7=0
        perform_add(8'h0F, 8'h01, 1'b0, 2);
        
        // Scenario 3: upper_nibble_add - addition with upper nibble result
        // A=0x30, B=0x20, cin=0 -> X=0x50, C3=0, C7=0
        perform_add(8'h30, 8'h20, 1'b0, 3);
        
        // Scenario 4: upper_nibble_carry - addition causing upper nibble carry
        // A=0xF0, B=0x10, cin=0 -> X=0x00, C3=0, C7=1
        perform_add(8'hF0, 8'h10, 1'b0, 4);
        
        // Scenario 5: carry_in_set - addition with carry-in
        // A=0x01, B=0x01, cin=1 -> X=0x03, C3=0, C7=0
        perform_add(8'h01, 8'h01, 1'b1, 5);
        
        // Additional edge cases
        // Max values with carry-in
        // A=0xFF, B=0xFF, cin=1 -> X=0xFF, C3=1, C7=1
        perform_add(8'hFF, 8'hFF, 1'b1, 6);
        
        // Zero result
        // A=0x00, B=0x00, cin=0 -> X=0x00, C3=0, C7=0, Z=1
        perform_add(8'h00, 8'h00, 1'b0, 7);
        
        // Lower nibble only carry, upper nibble no carry
        // A=0x0F, B=0x0F, cin=0 -> X=0x1E, C3=1, C7=0
        perform_add(8'h0F, 8'h0F, 1'b0, 8);
        
        // Upper nibble only carry, lower nibble no carry
        // A=0xF0, B=0xF0, cin=0 -> X=0xE0, C3=0, C7=1
        perform_add(8'hF0, 8'hF0, 1'b0, 9);
        
        // Both nibbles carry
        // A=0xFF, B=0x01, cin=0 -> X=0x00, C3=1, C7=1
        perform_add(8'hFF, 8'h01, 1'b0, 10);
        
        // Carry-in causing lower nibble carry
        // A=0x0F, B=0x00, cin=1 -> X=0x10, C3=1, C7=0
        perform_add(8'h0F, 8'h00, 1'b1, 11);
        
        // Carry-in causing upper nibble carry
        // A=0xF0, B=0x0F, cin=1 -> X=0x00, C3=1, C7=1
        perform_add(8'hF0, 8'h0F, 1'b1, 12);
        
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
    
    // Task to load W register with a value
    task load_w(input [7:0] value);
        begin
            CE = 1;
            WE_PSW = 0;
            // Use ADD operation with A_Sel=KI, B_Sel=W, WE_W=1
            // ALU_Op[11:8]=4'h1 for ADD, [7:4]=4'hA for A_Sel=KI, B_Sel=W, WE_W=1
            ALU_Op = 12'h1A0;
            KI = value;
            DI = 8'h00;
            @(posedge Clk);
            #1;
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
            // Load W with b_val
            load_w(b_val);
            
            // Perform logical operation
            // ALU_Op[11:8]=4'h2 for logical ops, [7:4]=4'h0, [3:2]=2'b00, [1:0]=lu_op
            // This sets D_Sel to route V to DO
            ALU_Op = {4'h2, 4'h0, 2'b00, lu_op};
            KI = a_val;
            @(posedge Clk);
            #1;
            
            // Check V result (should be in DO)
            if (DO !== expected_v) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b A=%02h B=%02h: Expected DO=%02h, got %02h", 
                       lu_op, a_val, b_val, expected_v, DO); end
            end
            
            // Check W register (should be updated with result if WE_W is set)
            // For logical operations, WE_W is typically set, so W should equal result
            if (W !== expected_v) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected W=%02h, got %02h", 
                       lu_op, expected_v, W); end
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test NOT A (LU_Op = 00)
        // NOT operation: result = ~A
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        
        // Test A OR B (LU_Op = 01)
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h12, 8'h34, 8'h36);
        
        // Test A AND B (LU_Op = 10)
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h12, 8'h34, 8'h10);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        
        // Test A XOR B (LU_Op = 11)
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h12, 8'h34, 8'h26);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        // Test with random values
        check_logical_op(2'b00, 8'hA5, 8'h00, 8'h5A);
        check_logical_op(2'b01, 8'hA5, 8'h5A, 8'hFF);
        check_logical_op(2'b10, 8'hA5, 8'h5A, 8'h00);
        check_logical_op(2'b11, 8'hA5, 8'h5A, 8'hFF);
        
        // Test with all ones and zeros
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_SHIFT_ROTATE =====
module tb_REQ_ALU_SHIFT_ROTATE;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DO = %02h, expected %02h", test_name, DO, expected); end
            end
        end
    endtask
    
    // Task to check W register
    task check_w;
        input [7:0] expected;
        input [127:0] test_name;
        begin
            if (W !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: W = %02h, expected %02h", test_name, W, expected); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: Z = %b, expected %b", test_name, Z, expected_z); end
            end
            if (DC !== expected_dc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: DC = %b, expected %b", test_name, DC, expected_dc); end
            end
            if (C !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %0s: C = %b, expected %b", test_name, C, expected_c); end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: pass_b (S_Sel = 00)
        // Use DI as A operand, W as B operand
        // First establish W through a known operation
        // Use ALU_Op with S_Sel=00 and D_Sel=00 to pass S to DO
        // We'll use a simple pass operation to set W
        // ALU_Op[1:0] = 00 for pass_b, ALU_Op[3:2] = 00 for D_Sel
        // Assume ALU_Op[8] = WE_W (write enable for W)
        // First, set W using a pass operation with DI
        do_operation(12'h100, 8'hA5, 8'h00, 0, 1); // Write W = A5 via pass_b
        check_w(8'hA5, "init_W");
        
        // Now test pass_b: S = B = W = A5
        // ALU_Op[1:0] = 00, D_Sel should select S
        do_operation(12'h000, 8'h00, 8'h00, 0, 1);
        check_do(8'hA5, "pass_b");
        
        // Test 2: swap_nibbles (S_Sel = 01)
        // S = swap nibbles of A = swap(DI)
        // ALU_Op[1:0] = 01
        do_operation(12'h001, 8'h3C, 8'h00, 0, 1);
        check_do(8'hC3, "swap_nibbles");
        
        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C, A[7:1]} - shift right, carry in from C flag
        // First set C flag to 1 using an operation that updates C
        // Use ALU_Op with C_Sel selecting carry from operation
        // We'll use a simple addition to set C
        do_operation(12'h040, 8'hFF, 8'h01, 1, 1); // Add 0xFF + 0x01 = 0x00, C=1
        check_flags(1, 0, 1, "set_C_via_add");
        
        // Now shift right with carry in = 1
        // A = DI = 0x80, C=1, result = {1, 0x80[7:1]} = 0xC0
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'hC0, "shift_right_carry_in");
        
        // Test shift right with carry in = 0
        // Clear C using addition that doesn't generate carry
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Add 0x00 + 0x00 = 0x00, C=0
        check_flags(1, 0, 0, "clear_C_via_add");
        
        // Shift right with C=0: A=0x80, result = {0, 0x80[7:1]} = 0x40
        do_operation(12'h002, 8'h80, 8'h00, 0, 1);
        check_do(8'h40, "shift_right_no_carry");
        
        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {A[6:0], C} - shift left, carry in from C flag
        // Set C=1
        do_operation(12'h040, 8'hFF, 8'h01, 1, 1); // Add 0xFF + 0x01 = 0x00, C=1
        check_flags(1, 0, 1, "set_C_again");
        
        // Shift left with C=1: A=0x01, result = {0x01[6:0], 1} = 0x03
        do_operation(12'h003, 8'h01, 8'h00, 0, 1);
        check_do(8'h03, "shift_left_carry_in");
        
        // Shift left with C=0
        do_operation(12'h040, 8'h00, 8'h00, 1, 1); // Add 0x00 + 0x00 = 0x00, C=0
        check_flags(1, 0, 0, "clear_C_again");
        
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
        do_operation(12'h040, 8'hFF, 8'h01, 1, 1); // Set C=1
        do_operation(12'h002, 8'hFF, 8'h00, 0, 1);
        check_do(8'hFF, "shift_right_FF"); // {1, 0xFF[7:1]} = 0xFF
        
        // Test shift left with all ones
        do_operation(12'h040, 8'hFF, 8'h01, 1, 1); // Set C=1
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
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
logic [7:0] expected_DO;
logic expected_g;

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
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    end
endtask

// Task to perform bit manipulation operation
// Set = ALU_Op[3], Bit = ALU_Op[2:0]
task test_bit_manip(input logic set, input logic [2:0] bit_sel, input logic [7:0] di_value);
    begin
        logic [7:0] mask;
        logic [7:0] expected_U;
        
        // Compute expected mask and result
        mask = 8'b00000001 << bit_sel;
        if (set)
            expected_U = di_value | mask;
        else
            expected_U = di_value & ~mask;
        
        // Set up ALU operation
        ALU_Op = {8'h00, set, bit_sel}; // ALU_Op[3] = set, ALU_Op[2:0] = bit_sel
        DI = di_value;
        CE = 1;
        WE_PSW = 0;
        
        // Wait for operation to complete - allow multiple clock cycles
        @(posedge Clk);
        #1;
        @(posedge Clk);
        #1;
        
        // Check DO equals expected_U
        if (DO !== expected_U) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for set=%0d bit=%0d DI=%02h: expected %02h, got %02h", 
                   set, bit_sel, di_value, expected_U, DO); end
        end
        
        // Check g output (bit test result)
        expected_g = di_value[bit_sel];
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, expected_g, g); end
        end
        
        // Check Z_Tst (zero test on DO)
        if (Z_Tst !== (expected_U == 8'h00)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Z_Tst mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, (expected_U == 8'h00), Z_Tst); end
        end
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
    
    // Test all bit masks (set operation)
    // Test bit0_mask
    test_bit_manip(1, 3'd0, 8'h00);
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(1, 3'd0, 8'h55);
    
    // Test bit1_mask
    test_bit_manip(1, 3'd1, 8'h00);
    test_bit_manip(1, 3'd1, 8'hFF);
    test_bit_manip(1, 3'd1, 8'hAA);
    
    // Test bit2_mask
    test_bit_manip(1, 3'd2, 8'h00);
    test_bit_manip(1, 3'd2, 8'hFF);
    test_bit_manip(1, 3'd2, 8'h33);
    
    // Test bit3_mask
    test_bit_manip(1, 3'd3, 8'h00);
    test_bit_manip(1, 3'd3, 8'hFF);
    test_bit_manip(1, 3'd3, 8'h0F);
    
    // Test bit4_mask
    test_bit_manip(1, 3'd4, 8'h00);
    test_bit_manip(1, 3'd4, 8'hFF);
    test_bit_manip(1, 3'd4, 8'hF0);
    
    // Test bit5_mask
    test_bit_manip(1, 3'd5, 8'h00);
    test_bit_manip(1, 3'd5, 8'hFF);
    test_bit_manip(1, 3'd5, 8'h0F);
    
    // Test bit6_mask
    test_bit_manip(1, 3'd6, 8'h00);
    test_bit_manip(1, 3'd6, 8'hFF);
    test_bit_manip(1, 3'd6, 8'hAA);
    
    // Test bit7_mask
    test_bit_manip(1, 3'd7, 8'h00);
    test_bit_manip(1, 3'd7, 8'hFF);
    test_bit_manip(1, 3'd7, 8'h55);
    
    // Test clear operation (set = 0)
    // Test bit0_mask clear
    test_bit_manip(0, 3'd0, 8'h00);
    test_bit_manip(0, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'h55);
    
    // Test bit1_mask clear
    test_bit_manip(0, 3'd1, 8'h00);
    test_bit_manip(0, 3'd1, 8'hFF);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test bit2_mask clear
    test_bit_manip(0, 3'd2, 8'h00);
    test_bit_manip(0, 3'd2, 8'hFF);
    test_bit_manip(0, 3'd2, 8'h33);
    
    // Test bit3_mask clear
    test_bit_manip(0, 3'd3, 8'h00);
    test_bit_manip(0, 3'd3, 8'hFF);
    test_bit_manip(0, 3'd3, 8'h0F);
    
    // Test bit4_mask clear
    test_bit_manip(0, 3'd4, 8'h00);
    test_bit_manip(0, 3'd4, 8'hFF);
    test_bit_manip(0, 3'd4, 8'hF0);
    
    // Test bit5_mask clear
    test_bit_manip(0, 3'd5, 8'h00);
    test_bit_manip(0, 3'd5, 8'hFF);
    test_bit_manip(0, 3'd5, 8'h0F);
    
    // Test bit6_mask clear
    test_bit_manip(0, 3'd6, 8'h00);
    test_bit_manip(0, 3'd6, 8'hFF);
    test_bit_manip(0, 3'd6, 8'hAA);
    
    // Test bit7_mask clear
    test_bit_manip(0, 3'd7, 8'h00);
    test_bit_manip(0, 3'd7, 8'hFF);
    test_bit_manip(0, 3'd7, 8'h55);
    
    // Additional edge cases
    // Test with all bits set
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'hFF);
    
    // Test with alternating patterns
    test_bit_manip(1, 3'd1, 8'hAA);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test with random patterns
    test_bit_manip(1, 3'd5, 8'h3C);
    test_bit_manip(0, 3'd5, 8'h3C);
    
    // Disable CE and verify no change
    CE = 0;
    ALU_Op = {8'h00, 1'b1, 3'd0};
    DI = 8'h00;
    @(posedge Clk);
    #1;
    @(posedge Clk);
    #1;
    if (DO !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0"); end
    end
    
    $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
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
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Task to perform bit test operation
    // bit_num: 0-7, set: 1 for set test, 0 for clear test
    // tst_en: 1 to enable test, 0 for no test
    // bit_present: 1 if the bit is set in DI, 0 if clear
    task test_bit(input [2:0] bit_num, input set, input tst_en, input bit_present);
        logic [7:0] mask;
        logic expected_g;
        
        // Build mask
        mask = 8'h01 << bit_num;
        
        // Set up ALU_Op for bit test
        // ALU_Op[8] = Tst, ALU_Op[7] = Set
        // Bit select field is ALU_Op[6:4] (based on typical PIC ALU encoding)
        ALU_Op = 12'h000;
        ALU_Op[8] = tst_en;
        ALU_Op[7] = set;
        ALU_Op[6:4] = bit_num;
        
        // Set DI with test pattern
        if (bit_present)
            DI = mask; // Set the bit being tested
        else
            DI = ~mask; // Clear the bit being tested
        
        // Calculate expected g
        if (tst_en) begin
            if (set)
                expected_g = bit_present; // Test if bit is set
            else
                expected_g = ~bit_present; // Test if bit is clear
        end else begin
            expected_g = 1'b0; // No test, g should be 0
        end
        
        // Apply stimulus
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        
        // Check g output
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch: expected %b, got %b (bit=%0d, set=%0b, tst=%0b, present=%0b)", 
                   expected_g, g, bit_num, set, tst_en, bit_present); end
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
        
        // Apply reset
        apply_reset();
        
        // Test all scenarios for all bits
        for (int i = 0; i < 8; i++) begin
            // test_set_bit_present
            test_bit(i[2:0], 1'b1, 1'b1, 1'b1);
            
            // test_set_bit_absent
            test_bit(i[2:0], 1'b1, 1'b1, 1'b0);
            
            // test_clear_bit_present
            test_bit(i[2:0], 1'b0, 1'b1, 1'b1);
            
            // test_clear_bit_absent
            test_bit(i[2:0], 1'b0, 1'b1, 1'b0);
            
            // no_test with bit present
            test_bit(i[2:0], 1'b1, 1'b0, 1'b1);
            
            // no_test with bit absent
            test_bit(i[2:0], 1'b0, 1'b0, 1'b0);
        end
        
        // Additional edge cases
        // Test with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0 (ALU_Op[6:4]=000)
        CE = 1;
        @(posedge Clk);
        #1;
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits set"); end
        end
        
        // Test with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h080; // Tst=1, Set=1, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch with all bits clear"); end
        end
        
        // Test clear with all bits set
        DI = 8'hFF;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits set"); end
        end
        
        // Test clear with all bits clear
        DI = 8'h00;
        ALU_Op = 12'h040; // Tst=1, Set=0, bit=0
        @(posedge Clk);
        #1;
        if (g !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g mismatch clear test with all bits clear"); end
        end
        
        // Test no_test with various DI values
        for (int i = 0; i < 8; i++) begin
            DI = 8'h01 << i;
            ALU_Op = 12'h000; // Tst=0
            @(posedge Clk);
            #1;
            if (g !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g should be 0 when Tst=0 (DI=%02h)", DI); end
            end
        end
        
        // Disable CE and verify no change
        CE = 0;
        DI = 8'hFF;
        ALU_Op = 12'h080;
        @(posedge Clk);
        #1;
        // g should remain at last value (0 from previous test)
        if (g !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] g changed when CE=0"); end
        end
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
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
    
    // Task to apply reset with proper synchronization
    task apply_reset();
        begin
            // Deassert all control signals
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            
            // Assert reset at negedge
            @(negedge Clk);
            Rst = 1;
            
            // Wait for two clock edges to ensure reset is registered
            @(posedge Clk);
            @(posedge Clk);
            
            // Deassert reset at negedge
            @(negedge Clk);
            Rst = 0;
            
            // Wait for one more posedge to allow DO to be cleared
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to apply stimulus and wait for output
    task apply_stimulus(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = di;
            KI = ki;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: Reset clears DO
    task test_reset_active();
        begin
            apply_reset();
            if (DO !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO. Expected 0x00, got 0x%02h", DO); end
            end
            $display("  Reset test passed");
        end
    endtask
    
    // Test 2: Output addition result (D_Sel = 2'b00)
    task test_output_addition();
        begin
            // Setup: A = KI, B = W, addition operation
            // ALU_Op[7:6] = 00 for X output
            apply_reset();
            
            // Write W = 0x05 using AND operation with W write enable
            // ALU_Op = 12'b0001_00_00_00 (AND, D_Sel=00)
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h05, 1'b1, 1'b0);
            if (W !== 8'h05) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x05. Got 0x%02h", W); end
            end
            
            // Perform addition: A = KI = 0x03, B = W = 0x05, result = 0x08
            // ALU_Op[11:8] = 4'b0010 for ADD, D_Sel = 00
            apply_stimulus(12'b0010_00_00_00, 8'h00, 8'h03, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output mismatch. Expected 0x08, got 0x%02h", DO); end
            end
            $display("  Addition output test passed");
        end
    endtask
    
    // Test 3: Output logical result (D_Sel = 2'b01)
    task test_output_logical();
        begin
            apply_reset();
            
            // Setup W = 0x0F
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h0F, 1'b1, 1'b0);
            if (W !== 8'h0F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x0F. Got 0x%02h", W); end
            end
            
            // Perform AND: A = KI = 0x33, B = W = 0x0F, result = 0x03
            // ALU_Op[11:8] = 4'b0001 (AND), D_Sel = 01
            apply_stimulus(12'b0001_01_00_00, 8'h00, 8'h33, 1'b1, 1'b0);
            if (DO !== 8'h03) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output mismatch. Expected 0x03, got 0x%02h", DO); end
            end
            $display("  Logical output test passed");
        end
    endtask
    
    // Test 4: Output shift result (D_Sel = 2'b10)
    task test_output_shift();
        begin
            apply_reset();
            
            // Setup W = 0x01
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h01, 1'b1, 1'b0);
            if (W !== 8'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x01. Got 0x%02h", W); end
            end
            
            // Perform shift left: A = KI = 0x00, B = W = 0x01, result = 0x02
            // ALU_Op[11:8] = 4'b0100 (shift), D_Sel = 10, S_Dir = 0 (left)
            apply_stimulus(12'b0100_10_00_00, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h02) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output mismatch. Expected 0x02, got 0x%02h", DO); end
            end
            $display("  Shift output test passed");
        end
    endtask
    
    // Test 5: Output bit manipulation result (D_Sel = 2'b11)
    task test_output_bit_manip();
        begin
            apply_reset();
            
            // Setup DI = 0x00, set bit 3
            // ALU_Op[11:8] = 4'b1000 (bit set), D_Sel = 11, Bit = 3
            apply_stimulus(12'b1000_11_00_11, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output mismatch. Expected 0x08, got 0x%02h", DO); end
            end
            $display("  Bit manipulation output test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ALU_OUTPUT_SELECTION tests...");
        
        test_reset_active();
        test_output_addition();
        test_output_logical();
        test_output_shift();
        test_output_bit_manip();
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test timeout"); end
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
    // Drive inputs away from clock edge
    @(negedge Clk);
    Rst = rst_val;
    CE = ce_val;
    ALU_Op = alu_op;
    DI = di_val;
    KI = ki_val;
    WE_PSW = 0; // Not testing PSW flags
    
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

// Task to reset the DUT with proper timing
task reset_dut;
begin
    // Drive reset at negedge
    @(negedge Clk);
    Rst = 1;
    CE = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    WE_PSW = 0;
    
    // Hold reset for multiple clock cycles
    repeat (3) @(posedge Clk);
    #1;
    
    // Check W while reset is still active
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W); end
    end
    test_count++;
    
    // Deassert reset at negedge
    @(negedge Clk);
    Rst = 0;
    expected_W = 8'h00;
    
    // Wait for one more clock edge to settle
    @(posedge Clk);
    #1;
    
    // Verify W remains cleared after reset deassertion
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_deassert: W = %02h, expected 00", W); end
    end
    test_count++;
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
    
    // Wait for initial stabilization
    #20;
    
    // Test 1: Reset clears W
    reset_dut();
    $display("Test 1 (reset_active) passed");
    
    // Test 2: Write enabled - W updates to DO
    // ALU_Op[9] = 1 (WE_W), operation = ADD (0x200)
    // With A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    // Result = KI + W + 0
    expected_W = 8'h00;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h05, 8'h05, "write_enabled");
    expected_W = 8'h05;
    $display("Test 2 (write_enabled) passed");
    
    // Test 3: Write disabled - W retains value
    // ALU_Op[9] = 0, operation = ADD
    // Even though DO changes, W should not update
    apply_and_check(0, 1, 12'h000, 8'h00, 8'h0A, expected_W, "write_disabled");
    $display("Test 3 (write_disabled) passed");
    
    // Test 4: Clock disabled (CE=0) - W retains value
    // Even with WE_W=1, CE=0 means no update
    apply_and_check(0, 0, 12'h200, 8'h00, 8'h0F, expected_W, "clock_disabled");
    $display("Test 4 (clock_disabled) passed");
    
    // Test 5: Write enabled again to verify W can still update
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h07, 8'h07, "write_enabled_again");
    expected_W = 8'h07;
    $display("Test 5 (write_enabled_again) passed");
    
    // Test 6: Reset during operation clears W
    @(negedge Clk);
    Rst = 1;
    CE = 1;
    ALU_Op = 12'h200;
    DI = 8'h00;
    KI = 8'h55;
    repeat (3) @(posedge Clk);
    #1;
    if (W !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_during_op: W = %02h, expected 00", W); end
    end
    test_count++;
    @(negedge Clk);
    Rst = 0;
    expected_W = 8'h00;
    @(posedge Clk);
    #1;
    $display("Test 6 (reset_during_op) passed");
    
    // Test 7: CE low with WE_W high - W retains
    apply_and_check(0, 0, 12'h200, 8'h00, 8'h33, expected_W, "ce_low_we_high");
    $display("Test 7 (ce_low_we_high) passed");
    
    // Test 8: CE high with WE_W low - W retains
    apply_and_check(0, 1, 12'h000, 8'h00, 8'h44, expected_W, "ce_high_we_low");
    $display("Test 8 (ce_high_we_low) passed");
    
    // Test 9: Multiple writes in sequence
    expected_W = 8'h00;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h11, 8'h11, "seq_write_1");
    expected_W = 8'h11;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h22, 8'h22, "seq_write_2");
    expected_W = 8'h22;
    apply_and_check(0, 1, 12'h200, 8'h00, 8'h33, 8'h33, "seq_write_3");
    expected_W = 8'h33;
    $display("Test 9 (sequential_writes) passed");
    
    // Test 10: Reset after sequence
    reset_dut();
    $display("Test 10 (reset_after_sequence) passed");
    
    // All tests passed
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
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
    
    // Test control
    int test_count = 0;
    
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
    
    // Task to set DO to a specific value using Z_Sel path
    // This establishes DO through the DUT's own operation
    task set_do_value(input logic [7:0] do_value);
        // First, set Z to a known state using Z_Sel
        // This ensures DO is updated through the DUT
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        DI = do_value;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        // Now Z should reflect whether DO is zero
        // But we need to ensure DO is actually set to do_value
        // Use the Z_Sel path to verify DO value through Z_Tst
        if (do_value == 8'h00) begin
            if (Z_Tst !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 1 for zero DO"); end
            end
        end else begin
            if (Z_Tst !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 0 for nonzero DO"); end
            end
        end
    endtask
    
    // Task to set Z via WE_PSW (Z = DO[2])
    // Assumes DO is already set to desired value
    task set_z_psw(input logic [7:0] do_value);
        // Set DO to desired value first
        set_do_value(do_value);
        // Now set Z via WE_PSW
        ALU_Op = 12'b000000_000000; // Z_Sel=0
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        WE_PSW = 0;
    endtask
    
    // Test 1: reset_active
    task test_reset_active();
        apply_reset();
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not cleared after reset"); end
        end
        test_count++;
    endtask
    
    // Test 2: psw_write_enabled
    task test_psw_write_enabled();
        apply_reset();
        // Set DO[2] = 1 (DO = 0x04)
        set_z_psw(8'h04);
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=1 when WE_PSW=1"); end
        end
        // Set DO[2] = 0 (DO = 0x00)
        set_z_psw(8'h00);
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to DO[2]=0 when WE_PSW=1"); end
        end
        test_count++;
    endtask
    
    // Test 3: psw_write_disabled
    task test_psw_write_disabled();
        apply_reset();
        // Set Z to known value first (Z = 1 via DO[2]=1)
        set_z_psw(8'h04);
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 1 initially"); end
        end
        // Now disable WE_PSW and try to change Z
        // Set DO[2] = 0 but WE_PSW = 0
        set_do_value(8'h00);
        ALU_Op = 12'b000000_000000; // Z_Sel=0
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when WE_PSW=0"); end
        end
        test_count++;
    endtask
    
    // Test 4: clock_disabled
    task test_clock_disabled();
        apply_reset();
        // Set Z to known value (Z = 1)
        set_z_psw(8'h04);
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 1 initially"); end
        end
        // Disable clock enable
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        DI = 8'h00; // Would set Z=0 if enabled
        @(posedge Clk);
        #1;
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when CE=0"); end
        end
        test_count++;
    endtask
    
    // Test 5: zero_test_zero_result
    task test_zero_test_zero_result();
        apply_reset();
        // Set DO = 0
        set_do_value(8'h00);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 1 for zero result"); end
        end
        if (Z !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 1 when Z_Tst=1"); end
        end
        test_count++;
    endtask
    
    // Test 6: zero_test_nonzero_result
    task test_zero_test_nonzero_result();
        apply_reset();
        // Set DO = 1
        set_do_value(8'h01);
        // Now check Z_Tst and Z update
        ALU_Op = 12'b000000_100000; // Z_Sel=1
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Tst not 0 for nonzero result"); end
        end
        if (Z !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z not set to 0 when Z_Tst=0"); end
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
        
        // Run tests
        test_reset_active();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_zero_test_zero_result();
        test_zero_test_nonzero_result();
        
        // All tests passed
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
    
    // Task to apply reset properly
    task apply_reset();
        @(negedge Clk);
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset did not clear DC"); end
        @(negedge Clk);
        Rst = 0;
    endtask
    
    // Task to wait for clock edge and sample
    task wait_and_sample();
        @(posedge Clk);
        #1;
    endtask
    
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: Reset active (initial reset)
        apply_reset();
        
        // Test 2: Digit carry selected (DC_Sel = ALU_Op[5] & ALU_Op[4])
        // Setup: CE=1, DC_Sel=1, WE_PSW=0
        // Need to set C3 via addition operation
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1, ADD operation
        DI = 8'h0F; // Lower nibble = 0xF
        KI = 8'h01; // Add 1 to lower nibble -> carry from bit 3
        wait_and_sample();
        // Expected DC = C3 = 1 (0xF + 1 = 0x10, carry from bit 3)
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not set to C3"); end
        
        // Test 3: PSW write enabled (DC_Sel=0, WE_PSW=1)
        // DC should be set to DO[1]
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0, operation that sets DO[1]
        DI = 8'h02; // DO[1] = 1
        KI = 8'h00;
        wait_and_sample();
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not set to DO[1]"); end
        
        // Test 4: PSW write disabled (DC_Sel=0, WE_PSW=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0
        DI = 8'h00; // DO[1] = 0, but should not affect DC
        KI = 8'h00;
        wait_and_sample();
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW disabled: DC changed"); end
        
        // Test 5: Clock disabled (CE=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1
        DI = 8'h0F;
        KI = 8'h01;
        wait_and_sample();
        if (DC !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] CE=0: DC changed"); end
        
        // Test 6: DC_Sel=0, WE_PSW=1, DO[1]=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010;
        DI = 8'h00; // DO[1] = 0
        KI = 8'h00;
        wait_and_sample();
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not cleared when DO[1]=0"); end
        
        // Test 7: DC_Sel=1, C3=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0011_0001;
        DI = 8'h01; // Lower nibble = 1
        KI = 8'h01; // 1+1 = 2, no carry
        wait_and_sample();
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not cleared when C3=0"); end
        
        // Test 8: Reset clears DC even when CE=1
        @(negedge Clk);
        Rst = 1;
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0011_0001;
        DI = 8'h0F;
        KI = 8'h01;
        @(posedge Clk);
        #1;
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset with CE=1 did not clear DC"); end
        @(negedge Clk);
        Rst = 0;
        
        // Test 9: Verify DC retains value after reset deassertion with CE=0
        @(negedge Clk);
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0011_0001;
        DI = 8'h0F;
        KI = 8'h01;
        wait_and_sample();
        if (DC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed after reset deassertion with CE=0"); end
        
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
    
    // Task to apply stimulus and check
    task apply_and_check(
        input logic rst_val,
        input logic ce_val,
        input logic we_psw_val,
        input logic [11:0] alu_op_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val,
        input logic expected_c,
        input string test_name
    );
        begin
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            #1;
            if (C !== expected_c) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s: Expected C=%b, got C=%b", test_name, expected_c, C); end
            end
        end
    endtask
    
    // Task to initialize DUT
    task initialize_dut;
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(negedge Clk);
            @(posedge Clk);
            #1;
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to set W register to a specific value
    task set_w_register(
        input logic [7:0] value
    );
        begin
            // Use ALU_Op with WE_W set (bit 11) and operation to load W from DI
            // Assuming ALU_Op[11] = WE_W, ALU_Op[10:6] = operation select
            // Operation 0x00 = load W from DI
            apply_and_check(0, 1, 0, 12'b100000_000000, value, 8'h00, 0, "set_w");
            // Verify W was set
            if (W !== value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] set_w: Expected W=%h, got W=%h", value, W); end
            end
        end
    endtask
    
    // Task to set DO register to a specific value
    task set_do_register(
        input logic [7:0] value
    );
        begin
            // Use ALU_Op with D_Sel set to load DO from DI
            // Assuming ALU_Op[10] = D_Sel, operation to load DO from DI
            apply_and_check(0, 1, 0, 12'b010000_000000, value, 8'h00, 0, "set_do");
            // Verify DO was set
            if (DO !== value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] set_do: Expected DO=%h, got DO=%h", value, DO); end
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        initialize_dut();
        
        // Test 1: reset_active - Reset clears C
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "reset_active");
        
        // Test 2: carry_from_addition - Addition with carry out
        // Set W to 1 first
        set_w_register(8'h01);
        
        // Now add 0xFF + 0x01 = 0x100, carry out
        // Use ALU_Op with C_Sel=1 (bit 5), addition operation
        // A = DI, B = W, addition with carry-in
        apply_and_check(0, 1, 0, 12'b000001_000001, 8'hFF, 8'h00, 1, "carry_from_addition");
        
        // Test 3: psw_write_enabled - WE_PSW loads DO[0] when C_Sel=0
        // Set DO[0]=1 via some operation
        set_do_register(8'h01);
        
        // Now load C from DO[0] with WE_PSW=1, C_Sel=0
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_enabled");
        
        // Test 4: psw_write_disabled - C holds when WE_PSW=0 and C_Sel=0
        // C should remain 1 from previous test
        apply_and_check(0, 1, 0, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_disabled");
        
        // Test 5: clock_disabled - C holds when CE=0
        // Set C to 0 first
        set_do_register(8'h00);
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clear_c");
        
        // Now with CE=0, C should hold
        apply_and_check(0, 0, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clock_disabled");
        
        // Test 6: carry_from_shift_right - S_Dir=0 selects A[0]
        // Shift right: S_Dir=0 (bit 4), C_Sel=1 (bit 5)
        // Set A[0]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h01, 8'h00, 1, "carry_from_shift_right");
        
        // Test 7: carry_from_shift_left - S_Dir=1 selects A[7]
        // Shift left: S_Dir=1 (bit 4), C_Sel=1 (bit 5)
        // Set A[7]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h80, 8'h00, 1, "carry_from_shift_left");
        
        // Additional check: shift right with A[0]=0
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h00, 8'h00, 0, "shift_right_zero");
        
        // Additional check: shift left with A[7]=0
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h00, 8'h00, 0, "shift_left_zero");
        
        // Test: C holds when CE=0 with C_Sel=1
        // Set C to 1 first
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h01, 8'h00, 1, "set_c_shift");
        
        // Now with CE=0, C should hold even with C_Sel=1
        apply_and_check(0, 0, 0, 12'b000011_000000, 8'h00, 8'h00, 1, "clock_disabled_csel");
        
        // Test: WE_PSW=0 with C_Sel=0 and CE=1, C holds
        apply_and_check(0, 1, 0, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_disabled_hold");
        
        // Final reset check
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "final_reset");
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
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
        wait (u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
