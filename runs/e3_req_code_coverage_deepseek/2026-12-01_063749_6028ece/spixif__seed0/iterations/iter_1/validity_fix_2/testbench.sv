`timescale 1ns/1ps

module tb_SPIxIF;

// DUT signals
reg Rst, Clk, LSB, DAV, MISO;
reg [1:0] Mode;
reg [2:0] Rate;
reg [8:0] TD;
wire FRE, FWE, SS, SCK, MOSI;
wire [7:0] RD;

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
integer errors = 0;
reg [7:0] expected_RD;
reg expected_SS, expected_FRE, expected_FWE;
reg [8:0] test_td;
reg [7:0] test_miso_data;
integer i, j;

// Task: Reset DUT with proper settling time
task reset_dut;
begin
    Rst = 1;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 0;
    TD = 9'b0;
    MISO = 0;
    // Hold reset for multiple cycles
    repeat(10) @(posedge Clk);
    #1;
    Rst = 0;
    // Allow time for outputs to settle
    repeat(10) @(posedge Clk);
    #1;
end
endtask

// Task: Wait for SS to go low (transfer start)
task wait_for_transfer_start;
begin
    wait (SS == 0);
    #1;
end
endtask

// Task: Wait for SS to go high (transfer end)
task wait_for_transfer_end;
begin
    wait (SS == 1);
    #1;
end
endtask

// Task: Perform a full SPI transfer
task spi_transfer;
    input [8:0] td_data;
    input [7:0] miso_data;
    input [1:0] mode;
    input [2:0] rate;
    input lsb;
    output [7:0] rd_data;
begin
    // Configure
    LSB = lsb;
    Mode = mode;
    Rate = rate;
    TD = td_data;
    MISO = miso_data[0]; // Start with LSB
    
    // Assert DAV to start transfer
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    // Wait for transfer to complete (SS goes high)
    wait_for_transfer_end();
    
    // Capture RD
    rd_data = RD;
    #1;
end
endtask

// Test 1: [REQ_RESET_INIT] Reset active
task test_reset_init;
begin
    $display("Test [REQ_RESET_INIT]: Reset initialization");
    reset_dut();
    
    // Check reset values after proper settling
    if (SS !== 1'b1) $fatal(1, "FAIL [REQ_RESET_INIT]: SS not high after reset");
    if (SCK !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: SCK not low after reset");
    if (FRE !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: FRE not low after reset");
    if (FWE !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: FWE not low after reset");
    if (RD !== 8'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: RD not zero after reset");
    if (MOSI !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: MOSI not zero after reset");
    
    $display("  [REQ_RESET_INIT] PASSED");
end
endtask

// Test 2: [REQ_CONFIG_CAPTURE] Configuration capture
task test_config_capture;
begin
    $display("Test [REQ_CONFIG_CAPTURE]: Configuration capture");
    
    // Test LSB first
    reset_dut();
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    // Start transfer and check LSB behavior
    TD = 9'b000000001; // LSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_for_transfer_start();
    
    // Check MOSI for LSB first (should be TD[0] = 1)
    if (MOSI !== 1'b1) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [lsb_first_selected]: MOSI not LSB first");
    
    wait_for_transfer_end();
    
    // Test MSB first
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    TD = 9'b100000000; // MSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_for_transfer_start();
    
    // Check MOSI for MSB first (should be TD[8] = 1)
    if (MOSI !== 1'b1) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [msb_first_selected]: MOSI not MSB first");
    
    wait_for_transfer_end();
    
    // Test Mode 0 (CPOL=0, CPHA=0)
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    // Check SCK idle level for mode 0
    if (SCK !== 1'b0) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [mode_zero]: SCK idle not low for mode 0");
    
    // Test Mode 3 (CPOL=1, CPHA=1)
    reset_dut();
    LSB = 0;
    Mode = 2'b11;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    // Check SCK idle level for mode 3
    if (SCK !== 1'b1) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [mode_three]: SCK idle not high for mode 3");
    
    // Test Mode 1 (CPOL=0, CPHA=1)
    reset_dut();
    LSB = 0;
    Mode = 2'b01;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    if (SCK !== 1'b0) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [mode_one]: SCK idle not low for mode 1");
    
    // Test Mode 2 (CPOL=1, CPHA=0)
    reset_dut();
    LSB = 0;
    Mode = 2'b10;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    
    if (SCK !== 1'b1) $fatal(1, "FAIL [REQ_CONFIG_CAPTURE] [mode_two]: SCK idle not high for mode 2");
    
    // Test Rate max
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b111;
    @(posedge Clk);
    #1;
    
    // Start transfer and verify it completes (rate affects timing)
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_for_transfer_start();
    wait_for_transfer_end();
    
    $display("  [REQ_CONFIG_CAPTURE] PASSED");
end
endtask

// Test 3: [REQ_LOAD_AND_START] Load and start transfer
task test_load_and_start;
begin
    $display("Test [REQ_LOAD_AND_START]: Load and start");
    
    // Test new data available
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b101010101;
    DAV = 1;
    @(posedge Clk);
    #1;
    
    // Check SS goes low
    if (SS !== 1'b0) $fatal(1, "FAIL [REQ_LOAD_AND_START] [new_data_available]: SS not low after DAV");
    
    // Check MOSI for first bit (MSB first, TD[8]=1)
    if (MOSI !== 1'b1) $fatal(1, "FAIL [REQ_LOAD_AND_START] [load_with_read_bit]: MOSI not TD[8]");
    
    DAV = 0;
    wait_for_transfer_end();
    
    // Test write bit (TD[8]=0)
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b001010101;
    DAV = 1;
    @(posedge Clk);
    #1;
    
    if (MOSI !== 1'b0) $fatal(1, "FAIL [REQ_LOAD_AND_START] [load_with_write_bit]: MOSI not TD[8]");
    
    DAV = 0;
    wait_for_transfer_end();
    
    // Test idle without data
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    if (SS !== 1'b1) $fatal(1, "FAIL [REQ_LOAD_AND_START] [idle_without_data]: SS not high when idle");
    
    $display("  [REQ_LOAD_AND_START] PASSED");
end
endtask

// Test 4: [REQ_CLOCK_DIVIDER] Clock divider
task test_clock_divider;
begin
    $display("Test [REQ_CLOCK_DIVIDER]: Clock divider");
    
    // Test rate zero
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    // Transfer should complete with rate 0
    wait_for_transfer_end();
    
    // Test rate max
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b111;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    // Transfer should complete with rate max
    wait_for_transfer_end();
    
    // Test counter behavior - verify SCK toggles
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b001;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    
    // Check SCK toggles during transfer
    @(posedge Clk);
    #1;
    if (SCK !== 1'b0) $fatal(1, "FAIL [REQ_CLOCK_DIVIDER] [counter_decrementing]: SCK not toggling");
    
    wait_for_transfer_end();
    
    $display("  [REQ_CLOCK_DIVIDER] PASSED");
end
endtask

// Test 5: [REQ_SCK_GENERATION] SCK generation
task test_sck_generation;
    reg sck_val1, sck_val2;
begin
    $display("Test [REQ_SCK_GENERATION]: SCK generation");
    
    // Test mode 0 idle level
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    if (SCK !== 1'b0) $fatal(1, "FAIL [REQ_SCK_GENERATION] [sck_idle_level]: SCK idle not low for mode 0");
    
    // Test mode 3 idle level (inverted)
    reset_dut();
    LSB = 0;
    Mode = 2'b11;
    Rate = 3'b000;
    @(posedge Clk);
    #1;
    if (SCK !== 1'b1) $fatal(1, "FAIL [REQ_SCK_GENERATION] [sck_inverted_idle]: SCK idle not high for mode 3");
    
    // Test SCK toggles during transfer
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    
    // Capture SCK values during transfer
    @(posedge Clk);
    #1;
    sck_val1 = SCK;
    @(posedge Clk);
    #1;
    sck_val2 = SCK;
    
    if (sck_val1 === sck_val2) $fatal(1, "FAIL [REQ_SCK_GENERATION] [sck_toggle_event]: SCK not toggling");
    
    wait_for_transfer_end();
    
    $display("  [REQ_SCK_GENERATION] PASSED");
end
endtask

// Test 6: [REQ_DATA_SHIFT_OUT] Data shift out
task test_data_shift_out;
begin
    $display("Test [REQ_DATA_SHIFT_OUT]: Data shift out");
    
    // Test LSB first shift
    reset_dut();
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b000000001; // LSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    if (MOSI !== 1'b1) $fatal(1, "FAIL [REQ_DATA_SHIFT_OUT] [lsb_first_shift]: MOSI not LSB first");
    wait_for_transfer_end();
    
    // Test MSB first shift
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b100000000; // MSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    if (MOSI !== 1'b1) $fatal(1, "FAIL [REQ_DATA_SHIFT_OUT] [msb_first_shift]: MOSI not MSB first");
    wait_for_transfer_end();
    
    // Test LSB zero output
    reset_dut();
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b000000000;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    if (MOSI !== 1'b0) $fatal(1, "FAIL [REQ_DATA_SHIFT_OUT] [mosi_lsb_zero]: MOSI not zero for LSB");
    wait_for_transfer_end();
    
    // Test MSB zero output
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b000000000;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    if (MOSI !== 1'b0) $fatal(1, "FAIL [REQ_DATA_SHIFT_OUT] [mosi_msb_zero]: MOSI not zero for MSB");
    wait_for_transfer_end();
    
    $display("  [REQ_DATA_SHIFT_OUT] PASSED");
end
endtask

// Test 7: [REQ_DATA_SHIFT_IN] Data shift in
task test_data_shift_in;
begin
    $display("Test [REQ_DATA_SHIFT_IN]: Data shift in");
    
    // Test LSB first capture
    reset_dut();
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 1; // LSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_end();
    
    // Check RD LSB
    if (RD[0] !== 1'b1) $fatal(1, "FAIL [REQ_DATA_SHIFT_IN] [lsb_first_capture]: RD[0] not captured");
    
    // Test MSB first capture
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 1; // MSB = 1
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_end();
    
    // Check RD MSB
    if (RD[7] !== 1'b1) $fatal(1, "FAIL [REQ_DATA_SHIFT_IN] [msb_first_capture]: RD[7] not captured");
    
    // Test MISO low capture
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_end();
    
    if (RD !== 8'b0) $fatal(1, "FAIL [REQ_DATA_SHIFT_IN] [miso_captured_low]: RD not zero for MISO low");
    
    $display("  [REQ_DATA_SHIFT_IN] PASSED");
end
endtask

// Test 8: [REQ_BIT_COUNTING] Bit counting
task test_bit_counting;
begin
    $display("Test [REQ_BIT_COUNTING]: Bit counting");
    
    // Test bit counter reset and decrement
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_start();
    
    // Transfer should complete after 8 bits
    wait_for_transfer_end();
    
    // Verify FRE is asserted at end (if DAV was high)
    // Note: DAV is low here, so FRE should not be asserted
    if (FRE !== 1'b0) $fatal(1, "FAIL [REQ_BIT_COUNTING] [terminal_count_reached]: FRE not low when DAV low");
    
    $display("  [REQ_BIT_COUNTING] PASSED");
end
endtask

// Test 9: [REQ_FRAME_COMPLETION] Frame completion
task test_frame_completion;
begin
    $display("Test [REQ_FRAME_COMPLETION]: Frame completion");
    
    // Test frame complete with data
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_end();
    
    // Check SS deasserted
    if (SS !== 1'b1) $fatal(1, "FAIL [REQ_FRAME_COMPLETION] [ss_deasserted]: SS not high after transfer");
    
    // Test frame complete with DAV high at end
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    DAV = 1;
    @(posedge Clk);
    #1;
    
    // Keep DAV high through transfer
    wait_for_transfer_end();
    
    // FRE should be asserted
    if (FRE !== 1'b1) $fatal(1, "FAIL [REQ_FRAME_COMPLETION] [frame_complete_with_data]: FRE not asserted");
    
    DAV = 0;
    
    $display("  [REQ_FRAME_COMPLETION] PASSED");
end
endtask

// Test 10: [REQ_FIFO_WRITE_ENABLE] FIFO write enable
task test_fifo_write_enable;
begin
    $display("Test [REQ_FIFO_WRITE_ENABLE]: FIFO write enable");
    
    // Test FIFO write ready
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 1;
    DAV = 1;
    @(posedge Clk);
    #1;
    DAV = 0;
    
    wait_for_transfer_end();
    
    // FWE should be asserted after receiving data
    if (FWE !== 1'b1) $fatal(1, "FAIL [REQ_FIFO_WRITE_ENABLE] [fifo_write_ready]: FWE not asserted");
    
    // Test FIFO write not ready (no transfer)
    reset_dut();
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    if (FWE !== 1'b0) $fatal(1, "FAIL [REQ_FIFO_WRITE_ENABLE] [fifo_write_not_ready]: FWE asserted when idle");
    
    $display("  [REQ_FIFO_WRITE_ENABLE] PASSED");
end
endtask

// Main test sequence
initial begin
    $display("Starting SPIxIF Testbench");
    
    // Run all tests
    test_reset_init();
    test_config_capture();
    test_load_and_start();
    test_clock_divider();
    test_sck_generation();
    test_data_shift_out();
    test_data_shift_in();
    test_bit_counting();
    test_frame_completion();
    test_fifo_write_enable();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $display("TIMEOUT: Testbench did not complete");
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
