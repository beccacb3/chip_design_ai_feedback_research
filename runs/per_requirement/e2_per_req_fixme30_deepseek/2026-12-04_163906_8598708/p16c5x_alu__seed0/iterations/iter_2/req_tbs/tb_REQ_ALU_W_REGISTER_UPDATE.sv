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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", test_name, W, expected_w);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %02h, expected 00", W);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_ce_low: W = %02h, expected 00", W);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_with_we_w_low: W = %02h, expected 00", W);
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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_clears_w_ce_low: W = %02h, expected 00", W);
    end
    test_count++;
    
    // Release reset
    @(negedge Clk);
    Rst = 0;
    #10;
    
    // Final check: W should be 0 after reset
    if (W !== 8'h00) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] final_reset_check: W = %02h, expected 00", W);
    end
    test_count++;
    
    // Display summary
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE] All %0d tests passed", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Testbench timeout");
end

endmodule
