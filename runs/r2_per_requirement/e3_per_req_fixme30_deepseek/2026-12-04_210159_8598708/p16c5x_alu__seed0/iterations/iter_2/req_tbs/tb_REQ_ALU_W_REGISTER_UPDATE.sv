`timescale 1ns/1ps

module tb_REQ_ALU_W_REGISTER_UPDATE;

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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", test_name, W, expected_w);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_deassert: W = %02h, expected 00", W);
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
    // Use ALU_Op with WE_W=1 (bit 9) and operation that passes KI to DO
    // Based on spec, ALU_Op[9] is WE_W. Use a simple operation that 
    // produces DO = KI (e.g., move immediate to W)
    // We'll use ALU_Op = 12'h200 (WE_W=1) with a known operation encoding
    // that makes DO = KI. Since we don't know exact encoding, we'll
    // use a value that likely passes KI through (e.g., OR with 0)
    // For safety, we'll use ALU_Op = 12'h200 and verify DO first
    @(negedge Clk);
    Rst = 0;
    CE = 1;
    ALU_Op = 12'h200; // WE_W=1
    DI = 8'h00;
    KI = 8'h05;
    WE_PSW = 0;
    @(posedge Clk);
    #1;
    
    // Check that DO is as expected (should be KI for this operation)
    // If DO is not KI, the operation encoding is wrong
    if (DO !== 8'h05) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: DO = %02h, expected 05 (operation encoding may be incorrect)", DO);
    end
    
    // Now check W
    if (W !== 8'h05) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] write_enabled: W = %02h, expected 05", W);
    end
    expected_W = 8'h05;
    test_count++;
    $display("Test 2 (write_enabled) passed");
    
    // Test 3: Write disabled - W retains value
    // ALU_Op[9] = 0, operation = same as before but WE_W=0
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_during_op: W = %02h, expected 00", W);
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
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Testbench timeout");
end

endmodule
