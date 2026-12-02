`timescale 1ns/1ps

module tb_SPIxIF;

// DUT signals
logic Rst, Clk, LSB, DAV, MISO;
logic [1:0] Mode;
logic [2:0] Rate;
logic [8:0] TD;
logic FRE, FWE, SS, SCK, MOSI;
logic [7:0] RD;

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// DUT instantiation
SPIxIF dut (
    .Rst(Rst),
    .Clk(Clk),
    .LSB(LSB),
    .Mode(Mode),
    .Rate(Rate),
    .DAV(DAV),
    .FRE(FRE),
    .TD(TD),
    .FWE(FWE),
    .RD(RD),
    .SS(SS),
    .SCK(SCK),
    .MOSI(MOSI),
    .MISO(MISO)
);

// Testbench local variables
logic [8:0] expected_osr;
logic [7:0] expected_isr;
logic [2:0] expected_bitcnt;
logic [7:0] expected_ce_cntr;
logic expected_ss, expected_sck, expected_fre, expected_fwe;
logic [7:0] expected_rd;
integer errors = 0;

// Task: reset DUT with proper settling time
task reset_dut();
begin
    Rst = 1;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 0;
    TD = 9'b0;
    MISO = 0;
    repeat(10) @(posedge Clk);  // Allow reset to fully propagate
    #1;
    // Check reset values after reset has fully propagated
    if (FRE !== 0) $fatal(1, "[REQ_RESET_INIT] FRE not reset to 0");
    if (FWE !== 0) $fatal(1, "[REQ_RESET_INIT] FWE not reset to 0");
    if (SS !== 1) $fatal(1, "[REQ_RESET_INIT] SS not reset to 1");
    if (SCK !== 0) $fatal(1, "[REQ_RESET_INIT] SCK not reset to 0");
    if (RD !== 8'b0) $fatal(1, "[REQ_RESET_INIT] RD not reset to 0");
    if (MOSI !== 0) $fatal(1, "[REQ_RESET_INIT] MOSI not reset to 0");
    Rst = 0;
    repeat(5) @(posedge Clk);  // Allow reset to fully deassert
    #1;
    // Verify SS remains high after reset deassertion
    if (SS !== 1) $fatal(1, "[REQ_RESET_INIT] SS not high after reset deassertion");
end
endtask

// Task: wait for a specific number of clock cycles
task wait_clks(int n);
begin
    repeat(n) @(posedge Clk);
    #1;
end
endtask

// Task: check configuration capture [REQ_CONFIG_CAPTURE]
task check_config_capture();
begin
    // Test LSB=1, Mode=3, Rate=7
    reset_dut();
    LSB = 1; Mode = 2'b11; Rate = 3'b111;
    @(posedge Clk);
    #1;
    // Verify internal state via behavior: start transfer and check direction
    DAV = 1; TD = 9'b1_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check MOSI first bit should be LSB (bit 0) = 0
    if (MOSI !== 0) $fatal(1, "[REQ_CONFIG_CAPTURE] LSB-first not captured");
    // Wait for transfer to complete
    wait_clks(200);
    
    // Test LSB=0, Mode=0, Rate=0
    reset_dut();
    LSB = 0; Mode = 2'b00; Rate = 3'b000;
    @(posedge Clk);
    #1;
    DAV = 1; TD = 9'b0_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check MOSI first bit should be MSB (bit 7) = 1
    if (MOSI !== 1) $fatal(1, "[REQ_CONFIG_CAPTURE] MSB-first not captured");
    wait_clks(200);
    
    // Test Mode 1
    reset_dut();
    LSB = 0; Mode = 2'b01; Rate = 3'b001;
    @(posedge Clk);
    #1;
    DAV = 1; TD = 9'b0_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (MOSI !== 1) $fatal(1, "[REQ_CONFIG_CAPTURE] Mode 1 MSB-first not captured");
    wait_clks(200);
    
    // Test Mode 2
    reset_dut();
    LSB = 1; Mode = 2'b10; Rate = 3'b010;
    @(posedge Clk);
    #1;
    DAV = 1; TD = 9'b1_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (MOSI !== 0) $fatal(1, "[REQ_CONFIG_CAPTURE] Mode 2 LSB-first not captured");
    wait_clks(200);
end
endtask

// Task: check load and start [REQ_LOAD_AND_START]
task check_load_start();
begin
    reset_dut();
    // Test new data available with read bit
    LSB = 1;
    DAV = 1; TD = 9'b1_10101010;
    @(posedge Clk);
    #1;
    if (SS !== 0) $fatal(1, "[REQ_LOAD_AND_START] SS not asserted low");
    // Check first MOSI bit for LSB-first with read bit (TD[8]=1)
    if (MOSI !== 0) $fatal(1, "[REQ_LOAD_AND_START] LSB-first read bit not loaded");
    DAV = 0;
    wait_clks(200);
    
    reset_dut();
    // Test write bit (TD[8]=0)
    LSB = 0;
    DAV = 1; TD = 9'b0_10101010;
    @(posedge Clk);
    #1;
    if (SS !== 0) $fatal(1, "[REQ_LOAD_AND_START] SS not asserted low for write");
    if (MOSI !== 1) $fatal(1, "[REQ_LOAD_AND_START] MSB-first write bit not loaded");
    DAV = 0;
    wait_clks(200);
    
    reset_dut();
    // Test idle without data
    DAV = 0;
    @(posedge Clk);
    #1;
    if (SS !== 1) $fatal(1, "[REQ_LOAD_AND_START] SS should be high when idle");
end
endtask

// Task: check clock divider [REQ_CLOCK_DIVIDER]
task check_clock_divider();
begin
    reset_dut();
    // Test rate 0 (fastest)
    Rate = 3'b000;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check SCK toggles quickly
    wait_clks(10);
    if (SCK === 0) $fatal(1, "[REQ_CLOCK_DIVIDER] SCK not toggling for rate 0");
    wait_clks(200);
    
    reset_dut();
    // Test rate 7 (slowest)
    Rate = 3'b111;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check SCK toggles slowly
    wait_clks(10);
    if (SCK !== 0) $fatal(1, "[REQ_CLOCK_DIVIDER] SCK toggling too fast for rate 7");
    wait_clks(300);
    
    reset_dut();
    // Test rate 3 (middle)
    Rate = 3'b011;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(10);
    if (SCK === 0) $fatal(1, "[REQ_CLOCK_DIVIDER] SCK not toggling for rate 3");
    wait_clks(200);
end
endtask

// Task: check SCK generation [REQ_SCK_GENERATION]
task check_sck_generation();
begin
    reset_dut();
    // Test mode 0: CPOL=0, CPHA=0 -> idle low
    Mode = 2'b00;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check SCK idle level (should be low for mode 0)
    if (SCK !== 0) $fatal(1, "[REQ_SCK_GENERATION] SCK idle not low for mode 0");
    wait_clks(200);
    
    reset_dut();
    // Test mode 3: CPOL=1, CPHA=1 -> idle high
    Mode = 2'b11;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check SCK idle level (should be high for mode 3)
    if (SCK !== 1) $fatal(1, "[REQ_SCK_GENERATION] SCK idle not high for mode 3");
    wait_clks(200);
    
    reset_dut();
    // Test mode 1: CPOL=0, CPHA=1 -> idle low
    Mode = 2'b01;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (SCK !== 0) $fatal(1, "[REQ_SCK_GENERATION] SCK idle not low for mode 1");
    wait_clks(200);
    
    reset_dut();
    // Test mode 2: CPOL=1, CPHA=0 -> idle high
    Mode = 2'b10;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (SCK !== 1) $fatal(1, "[REQ_SCK_GENERATION] SCK idle not high for mode 2");
    wait_clks(200);
end
endtask

// Task: check data shift out [REQ_DATA_SHIFT_OUT]
task check_shift_out();
begin
    reset_dut();
    // LSB-first test
    LSB = 1;
    DAV = 1; TD = 9'b0_10110010; // data = 10110010, LSB first
    @(posedge Clk);
    #1;
    DAV = 0;
    // First bit should be LSB (bit 0) = 0
    if (MOSI !== 0) $fatal(1, "[REQ_DATA_SHIFT_OUT] LSB-first first bit wrong");
    wait_clks(20);
    // Second bit should be bit 1 = 1
    if (MOSI !== 1) $fatal(1, "[REQ_DATA_SHIFT_OUT] LSB-first second bit wrong");
    wait_clks(200);
    
    reset_dut();
    // MSB-first test
    LSB = 0;
    DAV = 1; TD = 9'b0_10110010; // data = 10110010, MSB first
    @(posedge Clk);
    #1;
    DAV = 0;
    // First bit should be MSB (bit 7) = 1
    if (MOSI !== 1) $fatal(1, "[REQ_DATA_SHIFT_OUT] MSB-first first bit wrong");
    wait_clks(20);
    // Second bit should be bit 6 = 0
    if (MOSI !== 0) $fatal(1, "[REQ_DATA_SHIFT_OUT] MSB-first second bit wrong");
    wait_clks(200);
    
    reset_dut();
    // Test all zeros LSB-first
    LSB = 1;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (MOSI !== 0) $fatal(1, "[REQ_DATA_SHIFT_OUT] LSB-first zero bit wrong");
    wait_clks(200);
    
    reset_dut();
    // Test all zeros MSB-first
    LSB = 0;
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    if (MOSI !== 0) $fatal(1, "[REQ_DATA_SHIFT_OUT] MSB-first zero bit wrong");
    wait_clks(200);
end
endtask

// Task: check data shift in [REQ_DATA_SHIFT_IN]
task check_shift_in();
begin
    reset_dut();
    // LSB-first capture
    LSB = 1;
    DAV = 1; TD = 9'b0_00000000;
    MISO = 1; // First bit high
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(20);
    MISO = 0; // Second bit low
    wait_clks(200);
    // After full transfer, check RD
    if (RD[0] !== 1) $fatal(1, "[REQ_DATA_SHIFT_IN] LSB-first capture bit 0 wrong");
    if (RD[1] !== 0) $fatal(1, "[REQ_DATA_SHIFT_IN] LSB-first capture bit 1 wrong");
    
    reset_dut();
    // MSB-first capture
    LSB = 0;
    DAV = 1; TD = 9'b0_00000000;
    MISO = 1; // First bit high
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(20);
    MISO = 0; // Second bit low
    wait_clks(200);
    // After full transfer, check RD
    if (RD[7] !== 1) $fatal(1, "[REQ_DATA_SHIFT_IN] MSB-first capture bit 7 wrong");
    if (RD[6] !== 0) $fatal(1, "[REQ_DATA_SHIFT_IN] MSB-first capture bit 6 wrong");
    
    reset_dut();
    // Test all ones capture
    LSB = 1;
    DAV = 1; TD = 9'b0_00000000;
    MISO = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(200);
    if (RD !== 8'hFF) $fatal(1, "[REQ_DATA_SHIFT_IN] All ones capture wrong");
    
    reset_dut();
    // Test all zeros capture
    LSB = 0;
    DAV = 1; TD = 9'b0_00000000;
    MISO = 0;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(200);
    if (RD !== 8'h00) $fatal(1, "[REQ_DATA_SHIFT_IN] All zeros capture wrong");
end
endtask

// Task: check bit counting [REQ_BIT_COUNTING]
task check_bit_counting();
begin
    reset_dut();
    // Start transfer
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    // Check that transfer completes (FWE asserted) after 8 bits
    wait_clks(300);
    if (FWE !== 1) $fatal(1, "[REQ_BIT_COUNTING] FWE not asserted after 8 bits");
    // Check FRE
    if (FRE !== 1) $fatal(1, "[REQ_BIT_COUNTING] FRE not asserted after 8 bits");
    
    reset_dut();
    // Test bit counter reset on new transfer
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(10);
    // Start another transfer immediately
    DAV = 1; TD = 9'b0_11111111;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(300);
    if (FWE !== 1) $fatal(1, "[REQ_BIT_COUNTING] FWE not asserted after second transfer");
end
endtask

// Task: check frame completion [REQ_FRAME_COMPLETION]
task check_frame_completion();
begin
    reset_dut();
    // Test with data available
    DAV = 1; TD = 9'b0_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(300);
    if (FRE !== 1) $fatal(1, "[REQ_FRAME_COMPLETION] FRE not asserted with data");
    if (SS !== 1) $fatal(1, "[REQ_FRAME_COMPLETION] SS not deasserted after transfer");
    
    reset_dut();
    // Test without data (DAV low)
    DAV = 0;
    @(posedge Clk);
    #1;
    if (FRE !== 0) $fatal(1, "[REQ_FRAME_COMPLETION] FRE should be 0 without data");
    if (SS !== 1) $fatal(1, "[REQ_FRAME_COMPLETION] SS should be high without data");
    
    reset_dut();
    // Test frame completion with DAV high at end
    DAV = 1; TD = 9'b0_10101010;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(100);
    // Set DAV high before frame completes
    DAV = 1;
    wait_clks(200);
    if (FRE !== 1) $fatal(1, "[REQ_FRAME_COMPLETION] FRE not asserted with DAV high");
    DAV = 0;
end
endtask

// Task: check FIFO write enable [REQ_FIFO_WRITE_ENABLE]
task check_fifo_write();
begin
    reset_dut();
    // Start transfer with read bit set
    DAV = 1; TD = 9'b1_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(300);
    if (FWE !== 1) $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FWE not asserted after read transfer");
    
    reset_dut();
    // Start transfer with write bit (no read)
    DAV = 1; TD = 9'b0_00000000;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_clks(300);
    if (FWE !== 1) $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FWE should be asserted for write too");
    
    reset_dut();
    // Test FWE not asserted when no transfer
    DAV = 0;
    @(posedge Clk);
    #1;
    if (FWE !== 0) $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FWE should be 0 without transfer");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0; LSB = 0; Mode = 2'b00; Rate = 3'b000; DAV = 0; TD = 9'b0; MISO = 0;
    
    // Test 1: Reset [REQ_RESET_INIT]
    reset_dut();
    $display("Reset test passed");
    
    // Test 2: Configuration capture [REQ_CONFIG_CAPTURE]
    check_config_capture();
    $display("Config capture test passed");
    
    // Test 3: Load and start [REQ_LOAD_AND_START]
    check_load_start();
    $display("Load and start test passed");
    
    // Test 4: Clock divider [REQ_CLOCK_DIVIDER]
    check_clock_divider();
    $display("Clock divider test passed");
    
    // Test 5: SCK generation [REQ_SCK_GENERATION]
    check_sck_generation();
    $display("SCK generation test passed");
    
    // Test 6: Data shift out [REQ_DATA_SHIFT_OUT]
    check_shift_out();
    $display("Data shift out test passed");
    
    // Test 7: Data shift in [REQ_DATA_SHIFT_IN]
    check_shift_in();
    $display("Data shift in test passed");
    
    // Test 8: Bit counting [REQ_BIT_COUNTING]
    check_bit_counting();
    $display("Bit counting test passed");
    
    // Test 9: Frame completion [REQ_FRAME_COMPLETION]
    check_frame_completion();
    $display("Frame completion test passed");
    
    // Test 10: FIFO write enable [REQ_FIFO_WRITE_ENABLE]
    check_fifo_write();
    $display("FIFO write enable test passed");
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "Simulation timeout");
end

endmodule
