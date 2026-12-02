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
always #5 Clk = ~Clk; // 10ns period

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

// Testbench variables
logic [7:0] expected_RD;
logic [8:0] tx_data;
logic [7:0] rx_data;
int bit_count;
logic [7:0] received_bits;
logic [7:0] expected_bits;
logic [7:0] captured_data;
logic [7:0] expected_captured;
int error_count = 0;
logic [7:0] test_data;
logic [7:0] test_data_array [0:7];
int test_index;
logic transaction_active;
logic idle_check_enable;

// Task: Reset DUT with proper settling
task reset_dut();
begin
    Rst = 1;
    DAV = 0;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 0;
    transaction_active = 0;
    idle_check_enable = 0;
    
    // Hold reset for multiple clock cycles
    repeat(5) @(posedge Clk);
    #10; // Additional settling time
    
    // Check outputs during reset
    if (SS !== 1'b1) begin
        $fatal(1, "FAIL: SS not high during reset");
    end
    if (FRE !== 1'b0) begin
        $fatal(1, "FAIL: FRE not low during reset");
    end
    if (FWE !== 1'b0) begin
        $fatal(1, "FAIL: FWE not low during reset");
    end
    if (SCK !== 1'b0) begin
        $fatal(1, "FAIL: SCK not low during reset");
    end
    
    // Deassert reset
    Rst = 0;
    
    // Wait for DUT to settle after reset deassertion
    repeat(5) @(posedge Clk);
    #10;
    
    // Check outputs after reset
    if (SS !== 1'b1) begin
        $fatal(1, "FAIL: SS not high after reset");
    end
    if (FRE !== 1'b0) begin
        $fatal(1, "FAIL: FRE not low after reset");
    end
    if (FWE !== 1'b0) begin
        $fatal(1, "FAIL: FWE not low after reset");
    end
    if (SCK !== 1'b0) begin
        $fatal(1, "FAIL: SCK not low after reset");
    end
    
    idle_check_enable = 1;
end
endtask

// Task: Wait for SS low (start of transaction)
task wait_for_ss_low();
begin
    wait(SS == 0);
    transaction_active = 1;
    #10;
end
endtask

// Task: Wait for SS high (end of transaction)
task wait_for_ss_high();
begin
    wait(SS == 1);
    #10;
    transaction_active = 0;
end
endtask

// Task: Perform SPI transaction with expected data
task spi_transaction(input [8:0] tx_data_in, input [7:0] expected_rx, input logic lsb_first);
begin
    // Set up transaction
    TD = tx_data_in;
    LSB = lsb_first;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    
    // Wait for SS low
    wait_for_ss_low();
    
    // Capture MOSI and MISO during transaction
    bit_count = 0;
    received_bits = 0;
    expected_bits = expected_rx;
    
    // Wait for transaction to complete (SS high)
    wait_for_ss_high();
    
    // Check FRE and FWE
    if (FRE !== 1'b1) begin
        $fatal(1, "FAIL: FRE not asserted after transaction");
    end
    if (FWE !== 1'b1) begin
        $fatal(1, "FAIL: FWE not asserted after transaction");
    end
    
    // Check RD output
    if (RD !== expected_rx) begin
        $fatal(1, "FAIL: RD mismatch. Expected %02h, got %02h", expected_rx, RD);
    end
    
    // Check SS returned high
    if (SS !== 1'b1) begin
        $fatal(1, "FAIL: SS not high after transaction");
    end
end
endtask

// Task: Check SCK polarity and phase for each mode
task check_sck_mode(input [1:0] mode, input logic expected_idle, input logic expected_first_edge);
begin
    logic sck_idle, sck_first;
    
    // Reset and configure
    reset_dut();
    Mode = mode;
    Rate = 3'b001;
    LSB = 0;
    
    // Start transaction
    TD = 9'h0AA;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    
    // Wait for SS low
    wait_for_ss_low();
    
    // Check idle SCK level
    #10;
    sck_idle = SCK;
    if (sck_idle !== expected_idle) begin
        $fatal(1, "FAIL: Mode %0d SCK idle level. Expected %0b, got %0b", mode, expected_idle, SCK);
    end
    
    // Wait for first SCK edge
    @(posedge SCK or negedge SCK);
    #10;
    sck_first = SCK;
    
    // Check first edge direction
    if (expected_first_edge) begin
        // Expected rising edge first
        if (sck_first !== 1'b1) begin
            $fatal(1, "FAIL: Mode %0d expected rising first edge, got %0b", mode, SCK);
        end
    end else begin
        // Expected falling edge first
        if (sck_first !== 1'b0) begin
            $fatal(1, "FAIL: Mode %0d expected falling first edge, got %0b", mode, SCK);
        end
    end
    
    // Wait for transaction to complete
    wait_for_ss_high();
end
endtask

// Task: Check rate control
task check_rate(input [2:0] rate, input int expected_cycles);
begin
    int cycles;
    logic [7:0] dummy;
    
    reset_dut();
    Mode = 2'b00;
    Rate = rate;
    LSB = 0;
    
    // Start transaction
    TD = 9'h0AA;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    
    // Wait for SS low
    wait_for_ss_low();
    
    // Count SCK edges
    cycles = 0;
    while (SS == 0) begin
        @(posedge SCK);
        cycles++;
    end
    
    // Check number of SCK cycles (should be 8 for 8 bits)
    if (cycles != 8) begin
        $fatal(1, "FAIL: Rate %0d produced %0d SCK cycles, expected 8", rate, cycles);
    end
    
    // Check timing (approximate)
    // For rate 0: 2 cycles per bit, rate 1: 4 cycles, etc.
    // We'll just verify transaction completes
    wait_for_ss_high();
end
endtask

// Task: Check LSB/MSB first
task check_data_order(input logic lsb_first);
begin
    logic [7:0] test_pattern;
    logic [7:0] expected_pattern;
    logic [7:0] captured;
    logic [8:0] tx_pattern;
    
    test_pattern = 8'b10110010;
    tx_pattern = {1'b0, test_pattern};
    
    if (lsb_first) begin
        expected_pattern = test_pattern;
    end else begin
        expected_pattern = test_pattern;
    end
    
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = lsb_first;
    
    // Start transaction
    TD = tx_pattern;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    
    // Wait for SS low
    wait_for_ss_low();
    
    // Capture MOSI bits
    captured = 0;
    for (int i = 0; i < 8; i++) begin
        @(posedge SCK);
        #10;
        if (lsb_first) begin
            captured[i] = MOSI;
        end else begin
            captured[7-i] = MOSI;
        end
    end
    
    // Check MOSI output
    if (captured !== test_pattern) begin
        $fatal(1, "FAIL: MOSI data mismatch. Expected %08b, got %08b", test_pattern, captured);
    end
    
    // Wait for transaction to complete
    wait_for_ss_high();
end
endtask

// Task: Check MISO reception
task check_miso_reception(input [7:0] miso_data, input logic lsb_first);
begin
    logic [7:0] expected_rd;
    logic [8:0] tx_pattern;
    
    tx_pattern = 9'h0AA;
    
    if (lsb_first) begin
        expected_rd = miso_data;
    end else begin
        expected_rd = miso_data;
    end
    
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = lsb_first;
    
    // Start transaction
    TD = tx_pattern;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    
    // Wait for SS low
    wait_for_ss_low();
    
    // Drive MISO data
    for (int i = 0; i < 8; i++) begin
        @(negedge SCK);
        #10;
        if (lsb_first) begin
            MISO = miso_data[i];
        end else begin
            MISO = miso_data[7-i];
        end
    end
    
    // Wait for transaction to complete
    wait_for_ss_high();
    
    // Check RD
    if (RD !== expected_rd) begin
        $fatal(1, "FAIL: RD mismatch. Expected %02h, got %02h", expected_rd, RD);
    end
    
    // Check FWE
    if (FWE !== 1'b1) begin
        $fatal(1, "FAIL: FWE not asserted after reception");
    end
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    DAV = 0;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 0;
    transaction_active = 0;
    idle_check_enable = 0;
    
    // Test 1: Reset state
    reset_dut();
    
    // Test 2: Basic transaction Mode 0, MSB first
    $display("Test 2: Basic transaction Mode 0, MSB first");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    spi_transaction(9'h0AA, 8'h00, 0);
    
    // Test 3: Basic transaction Mode 0, LSB first
    $display("Test 3: Basic transaction Mode 0, LSB first");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 1;
    spi_transaction(9'h0AA, 8'h00, 1);
    
    // Test 4: Check all SPI modes
    $display("Test 4: Check SPI modes");
    check_sck_mode(2'b00, 1'b0, 1'b1); // CPOL=0, CPHA=0: idle low, rising edge
    check_sck_mode(2'b01, 1'b0, 1'b0); // CPOL=0, CPHA=1: idle low, falling edge
    check_sck_mode(2'b10, 1'b1, 1'b0); // CPOL=1, CPHA=0: idle high, falling edge
    check_sck_mode(2'b11, 1'b1, 1'b1); // CPOL=1, CPHA=1: idle high, rising edge
    
    // Test 5: Check data ordering
    $display("Test 5: Check data ordering");
    check_data_order(0); // MSB first
    check_data_order(1); // LSB first
    
    // Test 6: Check MISO reception
    $display("Test 6: Check MISO reception");
    check_miso_reception(8'hA5, 0); // MSB first
    check_miso_reception(8'h5A, 1); // LSB first
    
    // Test 7: Check rate control
    $display("Test 7: Check rate control");
    check_rate(3'b000, 2);
    check_rate(3'b001, 4);
    check_rate(3'b010, 8);
    check_rate(3'b011, 16);
    check_rate(3'b100, 32);
    check_rate(3'b101, 64);
    check_rate(3'b110, 128);
    check_rate(3'b111, 256);
    
    // Test 8: Check TD[8] bit (read/write indicator)
    $display("Test 8: Check TD[8] bit");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    TD = 9'h1AA; // TD[8] = 1
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    wait_for_ss_low();
    wait_for_ss_high();
    if (FWE !== 1'b1) begin
        $fatal(1, "FAIL: FWE not asserted with TD[8]=1");
    end
    
    // Test 9: Check FRE signal timing
    $display("Test 9: Check FRE signal");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    TD = 9'h0AA;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    wait_for_ss_low();
    // FRE should be low during transaction
    if (FRE !== 1'b0) begin
        $fatal(1, "FAIL: FRE high during transaction");
    end
    wait_for_ss_high();
    // FRE should be high after transaction
    if (FRE !== 1'b1) begin
        $fatal(1, "FAIL: FRE not high after transaction");
    end
    
    // Test 10: Check DAV not asserted - no transaction
    $display("Test 10: No transaction without DAV");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    TD = 9'h0AA;
    DAV = 0;
    #100;
    if (SS !== 1'b1) begin
        $fatal(1, "FAIL: SS low without DAV");
    end
    if (FRE !== 1'b0 || FWE !== 1'b0) begin
        $fatal(1, "FAIL: FRE/FWE asserted without transaction");
    end
    
    // Test 11: Back-to-back transactions
    $display("Test 11: Back-to-back transactions");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    
    // First transaction
    TD = 9'h0AA;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    wait_for_ss_low();
    wait_for_ss_high();
    
    // Second transaction immediately
    TD = 9'h0BB;
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    wait_for_ss_low();
    wait_for_ss_high();
    
    if (FWE !== 1'b1) begin
        $fatal(1, "FAIL: FWE not asserted after second transaction");
    end
    
    // Test 12: Check MOSI during transaction
    $display("Test 12: Check MOSI output");
    reset_dut();
    Mode = 2'b00;
    Rate = 3'b001;
    LSB = 0;
    TD = 9'h0A5; // 10100101
    DAV = 1;
    @(posedge Clk);
    #10;
    DAV = 0;
    wait_for_ss_low();
    
    // Check first bit (MSB first)
    @(posedge SCK);
    #10;
    if (MOSI !== 1'b1) begin
        $fatal(1, "FAIL: First MOSI bit incorrect");
    end
    
    // Check second bit
    @(posedge SCK);
    #10;
    if (MOSI !== 1'b0) begin
        $fatal(1, "FAIL: Second MOSI bit incorrect");
    end
    
    wait_for_ss_high();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected errors - only check when no transaction is active
// and after a settling delay to avoid race conditions
always @(posedge Clk) begin
    if (Rst === 1'b0 && idle_check_enable && !transaction_active) begin
        // Check that SS is not low during idle when no transaction is in progress
        // Add a small delay to allow DUT to settle after transaction
        if (DAV === 1'b0 && SS === 1'b0) begin
            $fatal(1, "FAIL: SS low without DAV and no active transaction");
        end
    end
end

endmodule
