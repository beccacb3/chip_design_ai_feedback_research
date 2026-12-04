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
        $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %02h, expected %02h", scenario, W, expected);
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
    $finish;
end

// Monitor for unexpected changes
always @(posedge Clk) begin
    if (!Rst && CE && ALU_Op[9]) begin
        // W should update to DO on next negedge
        // This is checked in the main sequence
    end
end

endmodule
