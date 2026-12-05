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
    
    // Task to write W register using a legal operation
    // Use ALU_Op bits to select W write: [11:8]=4'h2 (MOVWF), [7:4]=4'h0, [3:0]=4'h0
    task write_W(input [7:0] value);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'h200; // MOVWF operation
        DI = value;
        @(posedge Clk);
        #1;
        CE = 0;
        // Verify W was written correctly
        if (W !== value) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] write_W: expected W=0x%02h, got 0x%02h", value, W);
        end
    endtask
    
    // Task to perform addition operation
    // ALU_Op encoding for ADDWF: [11:8]=4'h1 (ADD), [7:4]=4'h0, [3:0]=4'h0
    // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In controlled by ALU_Op[0]
    task perform_addition(input [7:0] a_val, input [7:0] b_val, input cin, 
                          output [7:0] result, output logic z_flag, 
                          output logic dc_flag, output logic c_flag);
        // Set up operands
        KI = a_val;
        // Write W register with b_val
        write_W(b_val);
        
        // Perform addition
        // ALU_Op: [11:8]=4'h1 (ADD), [7:4]=4'h0, [3:0]=4'h0
        // C_In is bit 0 of ALU_Op
        ALU_Op = {4'h1, 4'h0, 4'h0, 4'h0};
        if (cin) ALU_Op[0] = 1; // Set C_In bit
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        
        // Capture results
        result = DO;
        z_flag = Z;
        dc_flag = DC;
        c_flag = C;
        
        // Reset control signals
        CE = 0;
        WE_PSW = 0;
    endtask
    
    // Test scenario: lower_nibble_add
    task test_lower_nibble_add();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x05 + 0x03 = 0x08, no carry
        perform_addition(8'h05, 8'h03, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h08) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x08, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag);
        
        // Test 2: 0x0A + 0x05 = 0x0F, no carry
        perform_addition(8'h0A, 8'h05, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h0F) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x0F, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag);
        
        // Test 3: 0x00 + 0x00 = 0x00, zero flag
        perform_addition(8'h00, 8'h00, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x00, got 0x%02h", result);
        if (z_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected Z=1, got %b", z_flag);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag);
    endtask
    
    // Test scenario: lower_nibble_carry
    task test_lower_nibble_carry();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x0F + 0x01 = 0x10, DC=1, C=0
        perform_addition(8'h0F, 8'h01, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x10, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag);
        
        // Test 2: 0x0A + 0x06 = 0x10, DC=1
        perform_addition(8'h0A, 8'h06, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x10, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag);
        
        // Test 3: 0x0F + 0x0F = 0x1E, DC=1
        perform_addition(8'h0F, 8'h0F, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h1E) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x1E, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag);
    endtask
    
    // Test scenario: upper_nibble_add
    task test_upper_nibble_add();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x10 + 0x20 = 0x30, no carry
        perform_addition(8'h10, 8'h20, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h30) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x30, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag);
        
        // Test 2: 0x50 + 0x30 = 0x80, no carry
        perform_addition(8'h50, 8'h30, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h80) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x80, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag);
        
        // Test 3: 0x70 + 0x10 = 0x80, no carry
        perform_addition(8'h70, 8'h10, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h80) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x80, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag);
    endtask
    
    // Test scenario: upper_nibble_carry
    task test_upper_nibble_carry();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0xF0 + 0x10 = 0x00, C=1
        perform_addition(8'hF0, 8'h10, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=0, got %b", dc_flag);
        if (c_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag);
        
        // Test 2: 0x80 + 0x80 = 0x00, C=1
        perform_addition(8'h80, 8'h80, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=0, got %b", dc_flag);
        if (c_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag);
        
        // Test 3: 0xFF + 0x01 = 0x00, C=1, DC=1
        perform_addition(8'hFF, 8'h01, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=1, got %b", dc_flag);
        if (c_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag);
    endtask
    
    // Test scenario: carry_in_set
    task test_carry_in_set();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x01 + 0x01 with C_In=1 = 0x03
        perform_addition(8'h01, 8'h01, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h03) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x03, got 0x%02h", result);
        if (dc_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=0, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=0, got %b", c_flag);
        
        // Test 2: 0x0F + 0x00 with C_In=1 = 0x10, DC=1
        perform_addition(8'h0F, 8'h00, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x10, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag);
        if (c_flag !== 0) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=0, got %b", c_flag);
        
        // Test 3: 0xFF + 0x00 with C_In=1 = 0x00, C=1, DC=1
        perform_addition(8'hFF, 8'h00, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x00, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag);
        if (c_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=1, got %b", c_flag);
        
        // Test 4: 0x80 + 0x7F with C_In=1 = 0x00, C=1
        perform_addition(8'h80, 8'h7F, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x00, got 0x%02h", result);
        if (dc_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag);
        if (c_flag !== 1) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=1, got %b", c_flag);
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
        
        // Run test scenarios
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
