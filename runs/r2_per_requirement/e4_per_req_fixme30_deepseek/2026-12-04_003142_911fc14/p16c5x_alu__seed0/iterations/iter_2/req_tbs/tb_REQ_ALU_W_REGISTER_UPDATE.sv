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
logic [7:0] sampled_DO;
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
    // Sample DO after the clock edge settles
    #1;
    sampled_DO = DO;
endtask

// Task to check W register
task check_W(input logic [7:0] expected, input string scenario);
    if (W !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", scenario, W, expected);
    end
    test_count++;
endtask

// Task to check W equals DO when write enabled
task check_W_equals_DO(input string scenario);
    if (W !== sampled_DO) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, DO = %02h", scenario, W, sampled_DO);
    end
    test_count++;
endtask

// Task to check W retains value when write disabled or CE low
task check_W_retains(input logic [7:0] expected, input string scenario);
    if (W !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", scenario, W, expected);
    end
    test_count++;
endtask

// Main test sequence
initial begin
    // Test 1: reset_active - W should be cleared
    apply_reset();
    expected_W = 8'h00;
    check_W(expected_W, "reset_active");
    
    // Test 2: write_enabled - W updates to DO (use CLRF opcode 0x100)
    apply_cycle(1, 12'h100, 8'h55, 8'h00);
    // CLRF should produce DO=0, so W should equal DO
    check_W_equals_DO("write_enabled_clrf");
    expected_W = W; // Track actual W value
    
    // Test 3: write_enabled with different opcode - W updates to DO
    apply_cycle(1, 12'h200, 8'hAA, 8'h00);
    // W should equal whatever DO is after this operation
    check_W_equals_DO("write_enabled_movwf");
    expected_W = W; // Track actual W value
    
    // Test 4: write_disabled - W retains value (opcode without bit 9)
    apply_cycle(1, 12'h000, 8'h33, 8'h00);
    check_W_retains(expected_W, "write_disabled");
    
    // Test 5: write_disabled with different DI - W still retains
    apply_cycle(1, 12'h000, 8'h77, 8'h00);
    check_W_retains(expected_W, "write_disabled_2");
    
    // Test 6: clock_disabled - CE low, W retains value even with WE_W set
    apply_cycle(0, 12'h200, 8'h99, 8'h00);
    check_W_retains(expected_W, "clock_disabled");
    
    // Test 7: clock_disabled with different DI - W still retains
    apply_cycle(0, 12'h200, 8'hBB, 8'h00);
    check_W_retains(expected_W, "clock_disabled_2");
    
    // Test 8: Re-enable and verify W updates again
    apply_cycle(1, 12'h200, 8'hCC, 8'h00);
    check_W_equals_DO("re_enabled");
    expected_W = W; // Track actual W value
    
    // Test 9: Reset again to verify clear
    apply_reset();
    expected_W = 8'h00;
    check_W(expected_W, "reset_after_operations");
    
    // Test 10: Write with immediate value - W updates to DO
    apply_cycle(1, 12'h300, 8'h00, 8'h5A);
    check_W_equals_DO("write_immediate");
    expected_W = W; // Track actual W value
    
    // Test 11: Write disabled with immediate - W retains
    apply_cycle(1, 12'h200, 8'h00, 8'h3C);
    check_W_retains(expected_W, "write_disabled_immediate");
    
    // Test 12: CE low with immediate - W retains
    apply_cycle(0, 12'h300, 8'h00, 8'hA5);
    check_W_retains(expected_W, "clock_disabled_immediate");
    
    // Test 13: Verify W equals DO when write enabled
    apply_cycle(1, 12'h200, 8'hDE, 8'h00);
    check_W_equals_DO("write_enabled_equals_DO");
    expected_W = W; // Track actual W value
    
    // Test 14: Verify W retains when CE low even if DO changes
    apply_cycle(0, 12'h200, 8'hFF, 8'h00);
    check_W_retains(expected_W, "clock_disabled_retains");
    
    // Test 15: Verify W retains when write disabled even if DO changes
    apply_cycle(1, 12'h000, 8'h12, 8'h00);
    check_W_retains(expected_W, "write_disabled_retains");
    
    // Test 16: Verify W updates after write disabled period
    apply_cycle(1, 12'h200, 8'h34, 8'h00);
    check_W_equals_DO("write_enabled_after_disabled");
    
    $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
    $finish;
end

endmodule
