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
    
    // Task to perform addition operation
    // ALU_Op bits for addition: [11:8]=4'h1 (ADD), [7:4]=4'h0, [3:0]=4'h0
    // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    task perform_addition(input [7:0] a_val, input [7:0] b_val, input cin, 
                          output [7:0] result, output logic z_flag, 
                          output logic dc_flag, output logic c_flag);
        // Set up operands
        KI = a_val;
        // Initialize W register with b_val
        // First write W register
        ALU_Op = 12'h000; // NOP to allow W write
        CE = 1;
        WE_PSW = 0;
        // Write W register using a simple move operation
        // Use ALU_Op = 12'h100 (MOVWF) to load W from DI
        ALU_Op = 12'h100;
        DI = b_val;
        @(posedge Clk);
        #1;
        
        // Now perform addition
        // ALU_Op for ADDWF: [11:8]=4'h1, [7:4]=4'h0, [3:0]=4'h0
        // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=cin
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
        if (result !== 8'h08) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x08, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag); end
        
        // Test 2: 0x0A + 0x05 = 0x0F, no carry
        perform_addition(8'h0A, 8'h05, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h0F) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x0F, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag); end
        
        // Test 3: 0x00 + 0x00 = 0x00, zero flag
        perform_addition(8'h00, 8'h00, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected 0x00, got 0x%02h", result); end
        if (z_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected Z=1, got %b", z_flag); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add: expected C=0, got %b", c_flag); end
    endtask
    
    // Test scenario: lower_nibble_carry
    task test_lower_nibble_carry();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x0F + 0x01 = 0x10, DC=1, C=0
        perform_addition(8'h0F, 8'h01, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x10, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag); end
        
        // Test 2: 0x0A + 0x06 = 0x10, DC=1
        perform_addition(8'h0A, 8'h06, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x10, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag); end
        
        // Test 3: 0x0F + 0x0F = 0x1E, DC=1
        perform_addition(8'h0F, 8'h0F, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h1E) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected 0x1E, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry: expected C=0, got %b", c_flag); end
    endtask
    
    // Test scenario: upper_nibble_add
    task test_upper_nibble_add();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x10 + 0x20 = 0x30, no carry
        perform_addition(8'h10, 8'h20, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h30) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x30, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag); end
        
        // Test 2: 0x50 + 0x30 = 0x80, no carry
        perform_addition(8'h50, 8'h30, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h80) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x80, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag); end
        
        // Test 3: 0x70 + 0x10 = 0x80, no carry
        perform_addition(8'h70, 8'h10, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h80) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected 0x80, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add: expected C=0, got %b", c_flag); end
    endtask
    
    // Test scenario: upper_nibble_carry
    task test_upper_nibble_carry();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0xF0 + 0x10 = 0x00, C=1
        perform_addition(8'hF0, 8'h10, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag); end
        
        // Test 2: 0x80 + 0x80 = 0x00, C=1
        perform_addition(8'h80, 8'h80, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag); end
        
        // Test 3: 0xFF + 0x01 = 0x00, C=1, DC=1
        perform_addition(8'hFF, 8'h01, 0, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected 0x00, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry: expected C=1, got %b", c_flag); end
    endtask
    
    // Test scenario: carry_in_set
    task test_carry_in_set();
        logic [7:0] result;
        logic z_flag, dc_flag, c_flag;
        
        // Test 1: 0x01 + 0x01 with C_In=1 = 0x03
        perform_addition(8'h01, 8'h01, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h03) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x03, got 0x%02h", result); end
        if (dc_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=0, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=0, got %b", c_flag); end
        
        // Test 2: 0x0F + 0x00 with C_In=1 = 0x10, DC=1
        perform_addition(8'h0F, 8'h00, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x10, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=0, got %b", c_flag); end
        
        // Test 3: 0xFF + 0x00 with C_In=1 = 0x00, C=1, DC=1
        perform_addition(8'hFF, 8'h00, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x00, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=1, got %b", c_flag); end
        
        // Test 4: 0x80 + 0x7F with C_In=1 = 0x00, C=1
        perform_addition(8'h80, 8'h7F, 1, result, z_flag, dc_flag, c_flag);
        if (result !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected 0x00, got 0x%02h", result); end
        if (dc_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected DC=1, got %b", dc_flag); end
        if (c_flag !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set: expected C=1, got %b", c_flag); end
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
    WE_PSW = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    @(negedge Clk);
    Rst = 0;
    @(negedge Clk);
end
endtask

// Task to perform one operation and check S result via DO
// ALU_Op[1:0] = S_Sel, ALU_Op[3:2] = D_Sel (assume 2'b00 for S output)
// ALU_Op[5:4] = LU_Op, ALU_Op[6] = B_Inv, ALU_Op[7] = A_Sel, ALU_Op[8] = C_In
// ALU_Op[11:9] = WE_W and other controls (set WE_W=1 for W update)
task run_shift_rotate(input [1:0] s_sel, input [7:0] a_val, input [7:0] b_val, 
                      input c_in, input [7:0] expected_s, input [7:0] expected_w,
                      input expected_z, input expected_dc, input expected_c);
begin
    // Setup inputs
    CE = 1;
    WE_PSW = 1;
    // A_Sel=1 (use KI), B_Sel=0 (use W), B_Inv=0, C_In=c_in
    ALU_Op = {3'b001, c_in, 1'b1, 1'b0, 2'b00, 2'b00, s_sel};
    KI = a_val;
    DI = 8'h00; // not used for these ops
    // Set W register to b_val via a pass operation first
    // Use S_Sel=00 (pass B) to load W
    @(negedge Clk);
    ALU_Op = {3'b001, 1'b0, 1'b1, 1'b0, 2'b00, 2'b00, 2'b00};
    KI = 8'h00;
    DI = b_val;
    @(negedge Clk);
    // Now W should be b_val
    // Perform the actual operation
    ALU_Op = {3'b001, c_in, 1'b1, 1'b0, 2'b00, 2'b00, s_sel};
    KI = a_val;
    @(negedge Clk);
    // Check outputs
    if (DO !== expected_s) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: DO=%02h, expected=%02h", s_sel, DO, expected_s); end
    end
    if (W !== expected_w) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: W=%02h, expected=%02h", s_sel, W, expected_w); end
    end
    if (Z !== expected_z) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: Z=%0b, expected=%0b", s_sel, Z, expected_z); end
    end
    if (DC !== expected_dc) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: DC=%0b, expected=%0b", s_sel, DC, expected_dc); end
    end
    if (C !== expected_c) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: C=%0b, expected=%0b", s_sel, C, expected_c); end
    end
end
endtask

// Test scenarios
initial begin
    // Initialize
    apply_reset();
    
    // Test 1: pass_b (S_Sel=00)
    // A=0x5A, B=0x3C, C_In=0 -> S=0x3C, W=0x3C, Z=0, DC=0, C=0
    run_shift_rotate(2'b00, 8'h5A, 8'h3C, 1'b0, 8'h3C, 8'h3C, 1'b0, 1'b0, 1'b0);
    
    // Test 2: pass_b with zero result
    // A=0xFF, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=0
    run_shift_rotate(2'b00, 8'hFF, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    
    // Test 3: swap_nibbles (S_Sel=01)
    // A=0xAB, B=0x00, C_In=0 -> S=0xBA, W=0xBA, Z=0, DC=0, C=0
    run_shift_rotate(2'b01, 8'hAB, 8'h00, 1'b0, 8'hBA, 8'hBA, 1'b0, 1'b0, 1'b0);
    
    // Test 4: swap_nibbles with equal nibbles
    // A=0x55, B=0x00, C_In=0 -> S=0x55, W=0x55, Z=0, DC=0, C=0
    run_shift_rotate(2'b01, 8'h55, 8'h00, 1'b0, 8'h55, 8'h55, 1'b0, 1'b0, 1'b0);
    
    // Test 5: shift_right with carry (S_Sel=10)
    // A=0x81, B=0x00, C_In=1 -> S={C_In, A[7:1]}=0xC0, W=0xC0, Z=0, DC=0, C=A[0]=1
    run_shift_rotate(2'b10, 8'h81, 8'h00, 1'b1, 8'hC0, 8'hC0, 1'b0, 1'b0, 1'b1);
    
    // Test 6: shift_right with carry, LSB=0
    // A=0x02, B=0x00, C_In=0 -> S={0, A[7:1]}=0x01, W=0x01, Z=0, DC=0, C=A[0]=0
    run_shift_rotate(2'b10, 8'h02, 8'h00, 1'b0, 8'h01, 8'h01, 1'b0, 1'b0, 1'b0);
    
    // Test 7: shift_left with carry (S_Sel=11)
    // A=0x81, B=0x00, C_In=0 -> S={A[6:0], C_In}=0x02, W=0x02, Z=0, DC=0, C=A[7]=1
    run_shift_rotate(2'b11, 8'h81, 8'h00, 1'b0, 8'h02, 8'h02, 1'b0, 1'b0, 1'b1);
    
    // Test 8: shift_left with carry, MSB=0
    // A=0x40, B=0x00, C_In=1 -> S={A[6:0], 1}=0x81, W=0x81, Z=0, DC=0, C=A[7]=0
    run_shift_rotate(2'b11, 8'h40, 8'h00, 1'b1, 8'h81, 8'h81, 1'b0, 1'b0, 1'b0);
    
    // Test 9: shift_right resulting in zero
    // A=0x00, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=0
    run_shift_rotate(2'b10, 8'h00, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    
    // Test 10: shift_left resulting in zero
    // A=0x00, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=0
    run_shift_rotate(2'b11, 8'h00, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    
    // Test 11: swap_nibbles with zero result
    // A=0x00, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=0
    run_shift_rotate(2'b01, 8'h00, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    
    // Test 12: pass_b with carry in (should not affect pass)
    // A=0x5A, B=0x3C, C_In=1 -> S=0x3C, W=0x3C, Z=0, DC=0, C=0
    run_shift_rotate(2'b00, 8'h5A, 8'h3C, 1'b1, 8'h3C, 8'h3C, 1'b0, 1'b0, 1'b0);
    
    // Test 13: shift_right with all ones
    // A=0xFF, B=0x00, C_In=1 -> S={1, 0x7F}=0xFF, W=0xFF, Z=0, DC=0, C=1
    run_shift_rotate(2'b10, 8'hFF, 8'h00, 1'b1, 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    
    // Test 14: shift_left with all ones
    // A=0xFF, B=0x00, C_In=1 -> S={0xFE, 1}=0xFF, W=0xFF, Z=0, DC=0, C=1
    run_shift_rotate(2'b11, 8'hFF, 8'h00, 1'b1, 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    
    // Test 15: swap_nibbles with all ones
    // A=0xFF, B=0x00, C_In=0 -> S=0xFF, W=0xFF, Z=0, DC=0, C=0
    run_shift_rotate(2'b01, 8'hFF, 8'h00, 1'b0, 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    
    // Test 16: pass_b with all ones
    // A=0x00, B=0xFF, C_In=0 -> S=0xFF, W=0xFF, Z=0, DC=0, C=0
    run_shift_rotate(2'b00, 8'h00, 8'hFF, 1'b0, 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    
    // Test 17: shift_right with carry, check C flag from LSB
    // A=0x01, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=1
    run_shift_rotate(2'b10, 8'h01, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    
    // Test 18: shift_left with carry, check C flag from MSB
    // A=0x80, B=0x00, C_In=0 -> S=0x00, W=0x00, Z=1, DC=0, C=1
    run_shift_rotate(2'b11, 8'h80, 8'h00, 1'b0, 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    
    // Test 19: swap_nibbles with different values
    // A=0x12, B=0x00, C_In=0 -> S=0x21, W=0x21, Z=0, DC=0, C=0
    run_shift_rotate(2'b01, 8'h12, 8'h00, 1'b0, 8'h21, 8'h21, 1'b0, 1'b0, 1'b0);
    
    // Test 20: pass_b with non-zero B and zero A
    // A=0x00, B=0x5A, C_In=0 -> S=0x5A, W=0x5A, Z=0, DC=0, C=0
    run_shift_rotate(2'b00, 8'h00, 8'h5A, 1'b0, 8'h5A, 8'h5A, 1'b0, 1'b0, 1'b0);
    
    $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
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
integer test_num = 0;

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

// Task to perform a single ALU operation
task do_operation(input [11:0] op, input [7:0] data_in, input [7:0] imm);
    begin
        @(negedge Clk);
        ALU_Op = op;
        DI = data_in;
        KI = imm;
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        CE = 0;
        WE_PSW = 0;
    end
endtask

// Task to check bit mask generation
task check_bit_mask(input [2:0] bit_sel, input [7:0] data_in, input set_bit_val);
    reg [7:0] expected_U;
    reg [7:0] expected_T;
    reg [7:0] mask;
    reg [7:0] actual_U;
    reg [7:0] actual_T;
    begin
        test_num++;
        mask = 8'h01 << bit_sel;
        if (set_bit_val)
            expected_U = data_in | mask;
        else
            expected_U = data_in & ~mask;
        expected_T = mask;
        
        // Set ALU_Op for bit manipulation: [3]=Set, [2:0]=Bit
        ALU_Op = {8'h00, set_bit_val, bit_sel};
        do_operation(ALU_Op, data_in, 8'h00);
        
        // Check U (via DO output) and T (via g output)
        actual_U = DO;
        actual_T = g ? 8'hFF : 8'h00; // g indicates bit test result
        
        if (actual_U !== expected_U) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Test %0d: U mismatch for bit %0d set=%0b data=%02h. Expected %02h, got %02h", 
                   test_num, bit_sel, set_bit_val, data_in, expected_U, actual_U); end
        end
        
        if (set_bit_val && (actual_T !== expected_T)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Test %0d: T mismatch for bit %0d set=%0b. Expected %02h, got %02h", 
                   test_num, bit_sel, set_bit_val, expected_T, actual_T); end
        end
        
        $display("INFO: Test %0d passed: bit=%0d set=%0b data=%02h -> U=%02h", 
                 test_num, bit_sel, set_bit_val, data_in, actual_U);
    end
endtask

// Main test sequence
initial begin
    // Initialize
    apply_reset();
    
    // Test all bit masks (bit0 through bit7)
    // Test set operations
    check_bit_mask(3'd0, 8'h00, 1'b1);  // bit0 set
    check_bit_mask(3'd1, 8'h00, 1'b1);  // bit1 set
    check_bit_mask(3'd2, 8'h00, 1'b1);  // bit2 set
    check_bit_mask(3'd3, 8'h00, 1'b1);  // bit3 set
    check_bit_mask(3'd4, 8'h00, 1'b1);  // bit4 set
    check_bit_mask(3'd5, 8'h00, 1'b1);  // bit5 set
    check_bit_mask(3'd6, 8'h00, 1'b1);  // bit6 set
    check_bit_mask(3'd7, 8'h00, 1'b1);  // bit7 set
    
    // Test clear operations
    check_bit_mask(3'd0, 8'hFF, 1'b0);  // bit0 clear
    check_bit_mask(3'd1, 8'hFF, 1'b0);  // bit1 clear
    check_bit_mask(3'd2, 8'hFF, 1'b0);  // bit2 clear
    check_bit_mask(3'd3, 8'hFF, 1'b0);  // bit3 clear
    check_bit_mask(3'd4, 8'hFF, 1'b0);  // bit4 clear
    check_bit_mask(3'd5, 8'hFF, 1'b0);  // bit5 clear
    check_bit_mask(3'd6, 8'hFF, 1'b0);  // bit6 clear
    check_bit_mask(3'd7, 8'hFF, 1'b0);  // bit7 clear
    
    // Test with mixed data patterns
    check_bit_mask(3'd2, 8'hA5, 1'b1);  // set bit2 in 0xA5
    check_bit_mask(3'd5, 8'h5A, 1'b0);  // clear bit5 in 0x5A
    check_bit_mask(3'd0, 8'h01, 1'b1);  // set bit0 in 0x01
    check_bit_mask(3'd7, 8'h80, 1'b0);  // clear bit7 in 0x80
    
    // Test edge cases
    check_bit_mask(3'd0, 8'hFF, 1'b1);  // set bit0 in all ones
    check_bit_mask(3'd7, 8'h00, 1'b0);  // clear bit7 in all zeros
    check_bit_mask(3'd3, 8'h08, 1'b1);  // set bit3 when already set
    check_bit_mask(3'd4, 8'hEF, 1'b0);  // clear bit4 when already clear
    
    // All tests passed
    $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #10000;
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
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to apply stimulus and check g output
    task automatic check_bit_test(
        input [7:0] di_value,
        input [2:0] bit_pos,
        input set_high,      // 1 = test for set, 0 = test for clear
        input tst_enable,    // 1 = test enabled, 0 = no test
        input [7:0] expected_mask,
        input string test_name
    );
        logic expected_g;
        logic [7:0] mask;
        logic [11:0] op;
        
        // Build ALU_Op for bit test
        // ALU_Op[8] = Tst, ALU_Op[7] = Set, ALU_Op[2:0] = Bit
        op = 12'b0;
        op[8] = tst_enable;
        op[7] = set_high;
        op[2:0] = bit_pos;
        
        // Compute expected g
        mask = 8'b1 << bit_pos;
        if (tst_enable) begin
            if (set_high)
                expected_g = (di_value & mask) != 0;
            else
                expected_g = (di_value & mask) == 0;
        end else begin
            expected_g = 0;
        end
        
        // Apply stimulus
        @(negedge Clk);
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        ALU_Op = op;
        DI = di_value;
        KI = 8'b0;
        
        // Wait for combinational logic to settle
        #1;
        
        // Check g output
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] %s: g = %b, expected %b (DI=%02h, bit=%0d, set=%b, tst=%b)",
                   test_name, g, expected_g, di_value, bit_pos, set_high, tst_enable); end
        end
        
        // Check Z_Tst (should be 1 if DO is zero, but DO may not be updated yet)
        // We'll check DO after clock edge
        @(posedge Clk);
        #1;
        
        // Check DO is zero for bit test operations (per spec, DO not specified for bit test)
        // Just verify no crash and g remains stable
        if (g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] %s: g changed after clock edge", test_name); end
        end
        
        $display("INFO: [REQ_ALU_BIT_TEST] %s passed (g=%b)", test_name, g);
    endtask
    
    // Reset task
    task automatic reset_dut();
        @(negedge Clk);
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(negedge Clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;
        WE_PSW = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: test_set_bit_present - Set bit 3, test for set, bit is present
        check_bit_test(8'b00001000, 3, 1, 1, 8'b00001000, "test_set_bit_present");
        
        // Test 2: test_set_bit_absent - Set bit 3, test for set, bit is absent
        check_bit_test(8'b00000000, 3, 1, 1, 8'b00001000, "test_set_bit_absent");
        
        // Test 3: test_clear_bit_present - Set bit 5, test for clear, bit is present
        check_bit_test(8'b00100000, 5, 0, 1, 8'b00100000, "test_clear_bit_present");
        
        // Test 4: test_clear_bit_absent - Clear bit 5, test for clear, bit is absent
        check_bit_test(8'b00000000, 5, 0, 1, 8'b00100000, "test_clear_bit_absent");
        
        // Test 5: no_test - Tst=0, g should be 0 regardless of bit value
        check_bit_test(8'b00001000, 3, 1, 0, 8'b00001000, "no_test_set");
        check_bit_test(8'b00000000, 3, 1, 0, 8'b00001000, "no_test_clear");
        
        // Additional corner cases
        // Test all bit positions
        for (int i = 0; i < 8; i++) begin
            // Test set with bit present
            check_bit_test(8'b1 << i, i, 1, 1, 8'b1 << i, $sformatf("set_bit_pos_%0d_present", i));
            // Test set with bit absent
            check_bit_test(8'b0, i, 1, 1, 8'b1 << i, $sformatf("set_bit_pos_%0d_absent", i));
            // Test clear with bit present
            check_bit_test(8'b1 << i, i, 0, 1, 8'b1 << i, $sformatf("clear_bit_pos_%0d_present", i));
            // Test clear with bit absent
            check_bit_test(8'b0, i, 0, 1, 8'b1 << i, $sformatf("clear_bit_pos_%0d_absent", i));
            // Test no_test
            check_bit_test(8'b1 << i, i, 1, 0, 8'b1 << i, $sformatf("no_test_pos_%0d", i));
        end
        
        // Test with multiple bits set
        check_bit_test(8'b10101010, 0, 1, 1, 8'b00000001, "multi_bit_set_lsb");
        check_bit_test(8'b10101010, 1, 1, 1, 8'b00000010, "multi_bit_set_bit1");
        check_bit_test(8'b10101010, 7, 1, 1, 8'b10000000, "multi_bit_set_msb");
        check_bit_test(8'b10101010, 0, 0, 1, 8'b00000001, "multi_bit_clear_lsb");
        check_bit_test(8'b10101010, 1, 0, 1, 8'b00000010, "multi_bit_clear_bit1");
        check_bit_test(8'b10101010, 7, 0, 1, 8'b10000000, "multi_bit_clear_msb");
        
        // Test with all bits set
        check_bit_test(8'b11111111, 4, 1, 1, 8'b00010000, "all_bits_set_test");
        check_bit_test(8'b11111111, 4, 0, 1, 8'b00010000, "all_bits_clear_test");
        
        // Test with all bits clear
        check_bit_test(8'b00000000, 2, 1, 1, 8'b00000100, "all_bits_clear_set_test");
        check_bit_test(8'b00000000, 2, 0, 1, 8'b00000100, "all_bits_clear_clear_test");
        
        // Test no_test with various DI values
        check_bit_test(8'b11111111, 0, 1, 0, 8'b00000001, "no_test_all_ones");
        check_bit_test(8'b00000000, 0, 1, 0, 8'b00000001, "no_test_all_zeros");
        check_bit_test(8'b10101010, 3, 0, 0, 8'b00001000, "no_test_mixed");
        
        $display("PASS: [REQ_ALU_BIT_TEST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_OUTPUT_SELECTION =====
module tb_REQ_ALU_OUTPUT_SELECTION;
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
    
    // Instantiate DUT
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
        end
    endtask
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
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
    
    // Task to check DO value
    task check_DO(input [7:0] expected, input string test_name);
        begin
            if (DO !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s - DO mismatch: expected %02h, got %02h", test_name, expected, DO); end
            end
        end
    endtask
    
    // Test scenarios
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
        check_DO(8'h00, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: output_addition (D_Sel = 2'b00, ALU_Op[7:6] = 00)
        // Addition: A = DI, B = W, no carry in
        // Set W to known value first
        apply_cycle(12'h000, 8'h00, 8'h00, 1, 0); // Initialize
        apply_cycle(12'h000, 8'h05, 8'h00, 1, 0); // W = 5 (through some operation)
        // Now test addition: DI + W = 0x0A + 0x05 = 0x0F
        apply_cycle(12'h000, 8'h0A, 8'h00, 1, 0);
        check_DO(8'h0F, "output_addition");
        $display("PASS: output_addition");
        
        // Test 3: output_logical (D_Sel = 2'b01, ALU_Op[7:6] = 01)
        // Logical AND: DI & W
        // Set W = 0x0F
        apply_cycle(12'h000, 8'h0F, 8'h00, 1, 0);
        // AND operation: DI=0x0A, W=0x0F => 0x0A
        apply_cycle(12'h040, 8'h0A, 8'h00, 1, 0);
        check_DO(8'h0A, "output_logical");
        $display("PASS: output_logical");
        
        // Test 4: output_shift (D_Sel = 2'b10, ALU_Op[7:6] = 10)
        // Shift left: W << 1
        // Set W = 0x01
        apply_cycle(12'h000, 8'h01, 8'h00, 1, 0);
        // Shift left operation
        apply_cycle(12'h080, 8'h00, 8'h00, 1, 0);
        check_DO(8'h02, "output_shift");
        $display("PASS: output_shift");
        
        // Test 5: output_bit_manip (D_Sel = 2'b11, ALU_Op[7:6] = 11)
        // Bit set: set bit 3 of DI
        apply_cycle(12'h0C0, 8'h00, 8'h00, 1, 0);
        check_DO(8'h08, "output_bit_manip");
        $display("PASS: output_bit_manip");
        
        // Additional corner cases
        // Test addition with carry
        apply_cycle(12'h000, 8'hFF, 8'h00, 1, 0); // W = 0xFF
        apply_cycle(12'h000, 8'h01, 8'h00, 1, 0); // 0xFF + 0x01 = 0x00 with carry
        check_DO(8'h00, "addition_carry_out");
        $display("PASS: addition_carry_out");
        
        // Test logical OR
        apply_cycle(12'h000, 8'hF0, 8'h00, 1, 0); // W = 0xF0
        apply_cycle(12'h040, 8'h0F, 8'h00, 1, 0); // OR: 0xF0 | 0x0F = 0xFF
        check_DO(8'hFF, "logical_or");
        $display("PASS: logical_or");
        
        // Test shift right
        apply_cycle(12'h000, 8'h80, 8'h00, 1, 0); // W = 0x80
        apply_cycle(12'h080, 8'h00, 8'h00, 1, 0); // Shift right
        check_DO(8'h40, "shift_right");
        $display("PASS: shift_right");
        
        // Test bit clear
        apply_cycle(12'h0C0, 8'hFF, 8'h00, 1, 0); // Clear bit 0
        check_DO(8'hFE, "bit_clear");
        $display("PASS: bit_clear");
        
        // Test CE disabled - DO should not change
        apply_cycle(12'h000, 8'h00, 8'h00, 0, 0); // CE=0
        check_DO(8'hFE, "ce_disabled");
        $display("PASS: ce_disabled");
        
        // Test reset during operation
        apply_cycle(12'h000, 8'h55, 8'h00, 1, 0);
        Rst = 1;
        @(posedge Clk);
        #1;
        check_DO(8'h00, "reset_during_op");
        Rst = 0;
        $display("PASS: reset_during_op");
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Testbench timeout"); end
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
    @(negedge Clk);
    @(negedge Clk);
    Rst = 0;
    @(negedge Clk);
endtask

// Task to apply one clock cycle with given inputs
task apply_cycle(input logic ce, input logic [11:0] alu_op, input logic [7:0] di, input logic [7:0] ki);
    CE = ce;
    ALU_Op = alu_op;
    DI = di;
    KI = ki;
    @(negedge Clk);
endtask

// Task to check W register
task check_W(input logic [7:0] expected, input string scenario);
    if (W !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", scenario, W, expected); end
    end
    test_count++;
endtask

// Main test sequence
initial begin
    // Test 1: reset_active
    apply_reset();
    expected_W = 8'h00;
    check_W(expected_W, "reset_active");
    
    // Test 2: write_enabled - W updates to DO
    // Use ALU_Op with WE_W (bit 9) set, e.g., ADDWF (0x100) with DI=0x55
    apply_cycle(1, 12'h100, 8'h55, 8'h00);
    expected_W = 8'h55; // W = DI for ADDWF
    check_W(expected_W, "write_enabled");
    
    // Test 3: write_enabled with different value
    apply_cycle(1, 12'h100, 8'hAA, 8'h00);
    expected_W = 8'hAA;
    check_W(expected_W, "write_enabled_2");
    
    // Test 4: write_disabled - W retains value
    // Use ALU_Op without WE_W bit (bit 9 = 0), e.g., MOVF (0x000)
    apply_cycle(1, 12'h000, 8'h33, 8'h00);
    expected_W = 8'hAA; // W should retain previous value
    check_W(expected_W, "write_disabled");
    
    // Test 5: write_disabled with different DI
    apply_cycle(1, 12'h000, 8'h77, 8'h00);
    expected_W = 8'hAA; // Still retains
    check_W(expected_W, "write_disabled_2");
    
    // Test 6: clock_disabled - CE low, W retains value
    apply_cycle(0, 12'h100, 8'h99, 8'h00);
    expected_W = 8'hAA; // CE low, no update
    check_W(expected_W, "clock_disabled");
    
    // Test 7: clock_disabled with write enable set
    apply_cycle(0, 12'h100, 8'hBB, 8'h00);
    expected_W = 8'hAA; // Still retains
    check_W(expected_W, "clock_disabled_2");
    
    // Test 8: Re-enable and verify W updates again
    apply_cycle(1, 12'h100, 8'hCC, 8'h00);
    expected_W = 8'hCC;
    check_W(expected_W, "re_enabled");
    
    // Test 9: Reset again to verify clear
    apply_reset();
    expected_W = 8'h00;
    check_W(expected_W, "reset_after_operations");
    
    // Test 10: Write with immediate value (KI)
    // Use MOVLW (0x300) - moves immediate to W
    apply_cycle(1, 12'h300, 8'h00, 8'h5A);
    expected_W = 8'h5A;
    check_W(expected_W, "write_immediate");
    
    // Test 11: Write disabled with immediate
    apply_cycle(1, 12'h200, 8'h00, 8'h3C);
    expected_W = 8'h5A; // Retains
    check_W(expected_W, "write_disabled_immediate");
    
    // Test 12: CE low with immediate
    apply_cycle(0, 12'h300, 8'h00, 8'hA5);
    expected_W = 8'h5A; // Retains
    check_W(expected_W, "clock_disabled_immediate");
    
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Monitor for unexpected changes
always @(posedge Clk) begin
    if (!Rst && CE && ALU_Op[9]) begin
        // W should update to DO on next negedge
        // This is checked in the main sequence
    end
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
    
    // Task to set Z via Z_Sel (ALU_Op[5]=1) with specific DO value
    task set_z_via_zsel(input [7:0] do_value);
        begin
            // Set up operation to make DO = do_value and Z_Sel=1
            // Use ALU_Op with bit 5 set, and appropriate op to pass DI to DO
            // For simplicity, use op that sets DO = DI (e.g., ALU_Op = 12'h020 | 12'h001)
            // We'll use ALU_Op[5]=1 and ALU_Op[0]=1 (assuming this selects DO=DI)
            ALU_Op = 12'h021; // Z_Sel=1, and some op that makes DO=DI
            DI = do_value;
            CE = 1;
            WE_PSW = 0; // WE_PSW not needed for Z_Sel path
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to set Z via WE_PSW (Z = DO[2])
    task set_z_via_psw(input [7:0] do_value);
        begin
            // Set up operation to make DO = do_value and Z_Sel=0, WE_PSW=1
            ALU_Op = 12'h001; // Z_Sel=0, op that makes DO=DI
            DI = do_value;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check Z value
    task check_z(input expected_z, input string scenario);
        begin
            if (Z !== expected_z) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z=%0b, got Z=%0b", scenario, expected_z, Z); end
            end
        end
    endtask
    
    // Test scenarios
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
        check_z(1'b0, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: zero_test_zero_result (Z_Sel=1, DO=0)
        set_z_via_zsel(8'h00);
        check_z(1'b1, "zero_test_zero_result");
        $display("PASS: zero_test_zero_result");
        
        // Test 3: zero_test_nonzero_result (Z_Sel=1, DO!=0)
        set_z_via_zsel(8'h01);
        check_z(1'b0, "zero_test_nonzero_result");
        $display("PASS: zero_test_nonzero_result");
        
        // Test 4: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=1)
        set_z_via_psw(8'h04); // DO[2]=1
        check_z(1'b1, "psw_write_enabled DO[2]=1");
        $display("PASS: psw_write_enabled DO[2]=1");
        
        // Test 5: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=0)
        set_z_via_psw(8'h00); // DO[2]=0
        check_z(1'b0, "psw_write_enabled DO[2]=0");
        $display("PASS: psw_write_enabled DO[2]=0");
        
        // Test 6: psw_write_disabled (WE_PSW=0, Z_Sel=0, Z retains)
        // First set Z to known value
        set_z_via_psw(8'h04); // Z=1
        // Now disable WE_PSW and change DO
        ALU_Op = 12'h001; // Z_Sel=0
        DI = 8'h00; // DO=0, but WE_PSW=0 so Z should retain
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        check_z(1'b1, "psw_write_disabled retains Z=1");
        $display("PASS: psw_write_disabled retains Z=1");
        
        // Test 7: clock_disabled (CE=0, Z retains)
        // Set Z to known value
        set_z_via_psw(8'h00); // Z=0
        // Now disable CE
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'h001;
        DI = 8'h04; // Would set Z=1 if CE were high
        @(posedge Clk);
        #1;
        check_z(1'b0, "clock_disabled retains Z=0");
        $display("PASS: clock_disabled retains Z=0");
        
        // Test 8: Additional check - Z_Sel takes priority over WE_PSW
        // Set Z_Sel=1, WE_PSW=1, DO=0 -> Z should be 1 (from Z_Tst)
        ALU_Op = 12'h021; // Z_Sel=1
        DI = 8'h00;
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        check_z(1'b1, "Z_Sel priority over WE_PSW");
        $display("PASS: Z_Sel priority over WE_PSW");
        
        // Test 9: Reset clears Z even when CE=1
        Rst = 1;
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h021;
        DI = 8'h00;
        @(posedge Clk);
        #1;
        check_z(1'b0, "reset clears Z");
        $display("PASS: reset clears Z");
        Rst = 0;
        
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
    
    // Task to wait for clock edge and sample
    task wait_and_sample();
        begin
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to set up addition operation with specific carry
    task setup_addition(input [7:0] a_val, input [7:0] b_val, input cin);
        begin
            // Set ALU_Op for addition with DC_Sel = 1 (ALU_Op[5:4] = 2'b11)
            ALU_Op = 12'b0000_1100_0000; // Addition operation with DC_Sel set
            DI = a_val;
            KI = b_val;
            // Note: The actual addition operands depend on internal selection
            // We'll use DI and KI as operands
            CE = 1;
            WE_PSW = 0;
        end
    endtask
    
    // Test 1: Reset clears DC
    task test_reset_active();
        begin
            $display("Testing reset_active...");
            apply_reset();
            if (DC !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared after reset"); end
            end
        end
    endtask
    
    // Test 2: DC_Sel set - DC gets C3 (carry from lower nibble addition)
    task test_digit_carry_selected();
        reg [7:0] a_val, b_val;
        reg expected_c3;
        begin
            $display("Testing digit_carry_selected...");
            apply_reset();
            
            // Test case 1: Lower nibble addition produces carry (e.g., 0x0F + 0x01)
            a_val = 8'h0F;
            b_val = 8'h01;
            setup_addition(a_val, b_val, 0);
            wait_and_sample();
            // Expected C3 = carry from bit 3 addition = 1 (0xF + 0x1 = 0x10)
            expected_c3 = 1;
            if (DC !== expected_c3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to C3 when DC_Sel=1, expected %0d got %0d", expected_c3, DC); end
            end
            
            // Test case 2: Lower nibble addition without carry (e.g., 0x05 + 0x02)
            a_val = 8'h05;
            b_val = 8'h02;
            setup_addition(a_val, b_val, 0);
            wait_and_sample();
            expected_c3 = 0;
            if (DC !== expected_c3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to C3 when DC_Sel=1, expected %0d got %0d", expected_c3, DC); end
            end
        end
    endtask
    
    // Test 3: WE_PSW set - DC gets DO[1]
    task test_psw_write_enabled();
        reg [7:0] do_val;
        begin
            $display("Testing psw_write_enabled...");
            apply_reset();
            
            // Set up operation where DC_Sel = 0 and WE_PSW = 1
            // Use a simple move operation or logical operation
            ALU_Op = 12'b0000_0000_0000; // DC_Sel = 0
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // DO[1] = 1
            KI = 8'h00;
            wait_and_sample();
            
            // Expected DC = DO[1] = 1
            if (DC !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to DO[1] when WE_PSW=1, expected 1 got %0d", DC); end
            end
            
            // Test with DO[1] = 0
            apply_reset();
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h00; // DO[1] = 0
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set to DO[1] when WE_PSW=1, expected 0 got %0d", DC); end
            end
        end
    endtask
    
    // Test 4: WE_PSW disabled - DC retains value
    task test_psw_write_disabled();
        begin
            $display("Testing psw_write_disabled...");
            apply_reset();
            
            // First set DC to known value
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // Set DC = 1
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Failed to initialize DC to 1"); end
            end
            
            // Now disable WE_PSW and change DO[1]
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 0;
            DI = 8'h00; // DO[1] = 0, but should not affect DC
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when WE_PSW=0, expected 1 got %0d", DC); end
            end
        end
    endtask
    
    // Test 5: CE low - DC retains value
    task test_clock_disabled();
        begin
            $display("Testing clock_disabled...");
            apply_reset();
            
            // Set DC to known value
            ALU_Op = 12'b0000_0000_0000;
            CE = 1;
            WE_PSW = 1;
            DI = 8'h02; // Set DC = 1
            KI = 8'h00;
            wait_and_sample();
            
            if (DC !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Failed to initialize DC to 1"); end
            end
            
            // Disable CE and try to change DC
            CE = 0;
            WE_PSW = 1;
            DI = 8'h00; // Would set DC = 0 if enabled
            ALU_Op = 12'b0000_1100_0000; // DC_Sel = 1
            wait_and_sample();
            
            if (DC !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when CE=0, expected 1 got %0d", DC); end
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
        
        // Run tests
        test_reset_active();
        test_digit_carry_selected();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        
        // All tests passed
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Testbench timeout"); end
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
        end
    endtask
    
    // Task to perform one clock cycle with given inputs
    task run_cycle(input logic rst_val, input logic ce_val, input logic we_psw_val,
                   input logic [11:0] alu_op_val, input logic [7:0] di_val, input logic [7:0] ki_val);
        begin
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            #1; // Sample after settling
        end
    endtask
    
    // Test 1: reset_active
    task test_reset_active();
        begin
            // First set C to 1 through a known operation
            apply_reset();
            // Set C via addition that produces carry
            run_cycle(0, 1, 1, 12'h001, 8'hFF, 8'h01); // Addition: 0xFF + 0x01 = 0x100, C=1
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C not set to 1 before reset test"); end
            end
            // Now apply reset
            run_cycle(1, 0, 0, 12'h000, 8'h00, 8'h00);
            if (C !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C"); end
            end
        end
    endtask
    
    // Test 2: carry_from_addition
    task test_carry_from_addition();
        begin
            apply_reset();
            // Addition with carry out: 0xFF + 0x01 = 0x100
            run_cycle(0, 1, 1, 12'h001, 8'hFF, 8'h01);
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not set (expected 1, got %0d)", C); end
            end
            // Addition without carry: 0x0F + 0x01 = 0x10
            run_cycle(0, 1, 1, 12'h001, 8'h0F, 8'h01);
            if (C !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition carry not cleared (expected 0, got %0d)", C); end
            end
        end
    endtask
    
    // Test 3: psw_write_enabled
    task test_psw_write_enabled();
        begin
            apply_reset();
            // Set C to 1 via addition
            run_cycle(0, 1, 1, 12'h001, 8'hFF, 8'h01);
            // Now test PSW write with DO[0]=0
            run_cycle(0, 1, 1, 12'h002, 8'h00, 8'h00); // C_Sel=0, WE_PSW=1, DO[0]=0
            if (C !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not load DO[0]=0 into C"); end
            end
            // Test with DO[0]=1
            run_cycle(0, 1, 1, 12'h002, 8'h01, 8'h00); // C_Sel=0, WE_PSW=1, DO[0]=1
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write did not load DO[0]=1 into C"); end
            end
        end
    endtask
    
    // Test 4: psw_write_disabled
    task test_psw_write_disabled();
        begin
            apply_reset();
            // Set C to 1 via addition
            run_cycle(0, 1, 1, 12'h001, 8'hFF, 8'h01);
            // Now try to change C with WE_PSW=0
            run_cycle(0, 1, 0, 12'h002, 8'h00, 8'h00); // C_Sel=0, WE_PSW=0, DO[0]=0
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C changed when WE_PSW=0"); end
            end
        end
    endtask
    
    // Test 5: clock_disabled
    task test_clock_disabled();
        begin
            apply_reset();
            // Set C to 1 via addition
            run_cycle(0, 1, 1, 12'h001, 8'hFF, 8'h01);
            // Now try to change C with CE=0
            run_cycle(0, 0, 1, 12'h002, 8'h00, 8'h00); // CE=0, WE_PSW=1, DO[0]=0
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] C changed when CE=0"); end
            end
        end
    endtask
    
    // Test 6: carry_from_shift_right
    task test_carry_from_shift_right();
        begin
            apply_reset();
            // Shift right: A[0] goes to C, S_Dir=0 (right shift)
            // Set W to 0x01 (A[0]=1)
            run_cycle(0, 1, 1, 12'h003, 8'h00, 8'h01); // Load W with 0x01
            // Now shift right with S_Dir=0
            run_cycle(0, 1, 1, 12'h004, 8'h00, 8'h00); // Shift right, A[0]=1
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right did not set C from A[0]"); end
            end
            // Test with A[0]=0
            run_cycle(0, 1, 1, 12'h003, 8'h00, 8'h00); // Load W with 0x00
            run_cycle(0, 1, 1, 12'h004, 8'h00, 8'h00); // Shift right, A[0]=0
            if (C !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right did not clear C from A[0]"); end
            end
        end
    endtask
    
    // Test 7: carry_from_shift_left
    task test_carry_from_shift_left();
        begin
            apply_reset();
            // Shift left: A[7] goes to C, S_Dir=1 (left shift)
            // Set W to 0x80 (A[7]=1)
            run_cycle(0, 1, 1, 12'h003, 8'h00, 8'h80); // Load W with 0x80
            // Now shift left with S_Dir=1
            run_cycle(0, 1, 1, 12'h005, 8'h00, 8'h00); // Shift left, A[7]=1
            if (C !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left did not set C from A[7]"); end
            end
            // Test with A[7]=0
            run_cycle(0, 1, 1, 12'h003, 8'h00, 8'h00); // Load W with 0x00
            run_cycle(0, 1, 1, 12'h005, 8'h00, 8'h00); // Shift left, A[7]=0
            if (C !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left did not clear C from A[7]"); end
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
        
        // Run all tests
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();
        
        // All tests passed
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
    tb_REQ_ALU_ADDITION u_REQ_ALU_ADDITION();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_BIT_TEST u_REQ_ALU_BIT_TEST();
    tb_REQ_ALU_OUTPUT_SELECTION u_REQ_ALU_OUTPUT_SELECTION();
    tb_REQ_ALU_W_REGISTER_UPDATE u_REQ_ALU_W_REGISTER_UPDATE();
    tb_REQ_ALU_ZERO_FLAG u_REQ_ALU_ZERO_FLAG();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_ADDITION.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_BIT_TEST.__req_done && u_REQ_ALU_OUTPUT_SELECTION.__req_done && u_REQ_ALU_W_REGISTER_UPDATE.__req_done && u_REQ_ALU_ZERO_FLAG.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
