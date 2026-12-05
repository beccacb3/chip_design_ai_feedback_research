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

// Task to load W register with a value
// Uses pass B operation (S_Sel=00) with B from DI
task load_w(input [7:0] value);
begin
    CE = 1;
    WE_PSW = 0;
    // Set ALU_Op for pass B: S_Sel=00, D_Sel=00, LU_Op=00, B_Inv=0, A_Sel=0, C_In=0
    // WE_W=1 (bit 11), other control bits as needed
    ALU_Op = 12'b100_0_0_0_00_00_00;
    DI = value;
    KI = 8'h00;
    @(negedge Clk);
end
endtask

// Task to perform one operation and check S result via DO
// ALU_Op[1:0] = S_Sel, ALU_Op[3:2] = D_Sel (2'b00 for S output)
// ALU_Op[5:4] = LU_Op, ALU_Op[6] = B_Inv, ALU_Op[7] = A_Sel, ALU_Op[8] = C_In
// ALU_Op[11:9] = WE_W and other controls (set WE_W=1 for W update)
task run_shift_rotate(input [1:0] s_sel, input [7:0] a_val, input [7:0] b_val, 
                      input c_in, input [7:0] expected_s, input [7:0] expected_w,
                      input expected_z, input expected_dc, input expected_c);
begin
    // Load W register with b_val
    load_w(b_val);
    
    // Setup inputs for the actual operation
    CE = 1;
    WE_PSW = 1;
    // A_Sel=1 (use KI), B_Sel=0 (use W), B_Inv=0, C_In=c_in
    // WE_W=1 (bit 11), D_Sel=00, LU_Op=00
    ALU_Op = {3'b100, c_in, 1'b1, 1'b0, 2'b00, 2'b00, s_sel};
    KI = a_val;
    DI = 8'h00; // not used for these ops
    @(negedge Clk);
    
    // Check outputs
    if (DO !== expected_s) begin
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: DO=%02h, expected=%02h", s_sel, DO, expected_s);
    end
    if (W !== expected_w) begin
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: W=%02h, expected=%02h", s_sel, W, expected_w);
    end
    if (Z !== expected_z) begin
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: Z=%0b, expected=%0b", s_sel, Z, expected_z);
    end
    if (DC !== expected_dc) begin
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: DC=%0b, expected=%0b", s_sel, DC, expected_dc);
    end
    if (C !== expected_c) begin
        $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] S_Sel=%0d: C=%0b, expected=%0b", s_sel, C, expected_c);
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
    $finish;
end

endmodule
