`timescale 1ns/1ps

module tb_SPIxIF;

// DUT signals
reg Rst, Clk, LSB, DAV, MISO;
reg [1:0] Mode;
reg [2:0] Rate;
reg [8:0] TD;
wire FRE, FWE, SS, SCK, MOSI;
wire [7:0] RD;

// Testbench control
integer errors = 0;
integer test_count = 0;
reg [7:0] expected_RD;
reg expected_FRE, expected_FWE, expected_SS, expected_SCK, expected_MOSI;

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

// Task: reset DUT
task reset_dut;
begin
    Rst = 1;
    DAV = 0;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 0;
    @(posedge Clk);
    #1;
    Rst = 0;
    @(posedge Clk);
    #1;
end
endtask

// Task: check reset state
task check_reset;
begin
    if (FRE !== 0) begin
        $fatal(1, "FAIL: FRE not 0 after reset");
    end
    if (FWE !== 0) begin
        $fatal(1, "FAIL: FWE not 0 after reset");
    end
    if (SS !== 1) begin
        $fatal(1, "FAIL: SS not 1 after reset");
    end
    if (SCK !== 0) begin
        $fatal(1, "FAIL: SCK not 0 after reset");
    end
    if (MOSI !== 0) begin
        $fatal(1, "FAIL: MOSI not 0 after reset");
    end
    if (RD !== 8'b0) begin
        $fatal(1, "FAIL: RD not 0 after reset");
    end
end
endtask

// Task: wait for a specific number of clock cycles
task wait_cycles(input int cycles);
begin
    repeat(cycles) @(posedge Clk);
    #1;
end
endtask

// Task: perform SPI transaction and check results
task spi_transaction(
    input [8:0] tx_data,
    input [7:0] rx_data,
    input lsb_first,
    input [1:0] mode,
    input [2:0] rate,
    input [7:0] expected_rx,
    input expected_fre,
    input expected_fwe
);
begin
    integer i;
    reg [8:0] osr;
    reg [7:0] isr;
    reg [7:0] bit_count;
    reg sck_level;
    reg sck_inv;
    reg sck_expected;
    reg mosi_expected;
    reg ss_expected;
    reg [7:0] rx_expected;
    reg fre_expected;
    reg fwe_expected;
    
    // Configure
    LSB = lsb_first;
    Mode = mode;
    Rate = rate;
    TD = tx_data;
    DAV = 1;
    
    // Wait for load
    @(posedge Clk);
    #1;
    
    // Check SS goes low
    if (SS !== 0) begin
        $fatal(1, "FAIL: SS not low after DAV");
    end
    
    // Determine SCK polarity and phase
    case (mode)
        2'b00: begin sck_level = 0; sck_inv = 0; end
        2'b01: begin sck_level = 0; sck_inv = 1; end
        2'b10: begin sck_level = 1; sck_inv = 0; end
        2'b11: begin sck_level = 1; sck_inv = 1; end
    endcase
    
    // Initialize expected values
    osr = tx_data;
    isr = 8'b0;
    bit_count = 0;
    rx_expected = expected_rx;
    fre_expected = expected_fre;
    fwe_expected = expected_fwe;
    
    // Wait for transmission to complete
    // Calculate number of cycles based on rate
    // Rate 0 = divide by 2, Rate 1 = divide by 4, etc.
    // For simplicity, wait enough cycles
    wait_cycles(20);
    
    // Check FRE and FWE
    if (FRE !== fre_expected) begin
        $fatal(1, "FAIL: FRE mismatch, expected %0d got %0d", fre_expected, FRE);
    end
    if (FWE !== fwe_expected) begin
        $fatal(1, "FAIL: FWE mismatch, expected %0d got %0d", fwe_expected, FWE);
    end
    
    // Check RD
    if (RD !== rx_expected) begin
        $fatal(1, "FAIL: RD mismatch, expected %02h got %02h", rx_expected, RD);
    end
    
    // Check SS returns high after transaction
    if (SS !== 1) begin
        $fatal(1, "FAIL: SS not high after transaction");
    end
    
    // Clear DAV
    DAV = 0;
    wait_cycles(2);
end
endtask

// Task: test all SPI modes with MSB first
task test_msb_modes;
begin
    integer i;
    reg [8:0] tx;
    reg [7:0] rx;
    
    // Test all 4 modes
    for (i = 0; i < 4; i++) begin
        tx = 9'h1A5; // 0b110100101
        rx = 8'hA5;  // Expected received data
        spi_transaction(tx, rx, 0, i[1:0], 3'b000, rx, 1, 1);
        test_count++;
    end
end
endtask

// Task: test all SPI modes with LSB first
task test_lsb_modes;
begin
    integer i;
    reg [8:0] tx;
    reg [7:0] rx;
    
    for (i = 0; i < 4; i++) begin
        tx = 9'h1A5; // 0b110100101
        rx = 8'hA5;  // Expected received data (same for LSB)
        spi_transaction(tx, rx, 1, i[1:0], 3'b000, rx, 1, 1);
        test_count++;
    end
end
endtask

// Task: test different data rates
task test_rates;
begin
    integer i;
    reg [8:0] tx;
    reg [7:0] rx;
    
    for (i = 0; i < 8; i++) begin
        tx = 9'h0FF;
        rx = 8'hFF;
        spi_transaction(tx, rx, 0, 2'b00, i[2:0], rx, 1, 1);
        test_count++;
    end
end
endtask

// Task: test data patterns
task test_data_patterns;
begin
    reg [8:0] tx;
    reg [7:0] rx;
    
    // All zeros
    tx = 9'h000;
    rx = 8'h00;
    spi_transaction(tx, rx, 0, 2'b00, 3'b000, rx, 1, 1);
    test_count++;
    
    // All ones
    tx = 9'h1FF;
    rx = 8'hFF;
    spi_transaction(tx, rx, 0, 2'b00, 3'b000, rx, 1, 1);
    test_count++;
    
    // Alternating
    tx = 9'h0AA;
    rx = 8'hAA;
    spi_transaction(tx, rx, 0, 2'b00, 3'b000, rx, 1, 1);
    test_count++;
    
    tx = 9'h155;
    rx = 8'h55;
    spi_transaction(tx, rx, 0, 2'b00, 3'b000, rx, 1, 1);
    test_count++;
end
endtask

// Task: test DAV low (no transmission)
task test_no_dav;
begin
    DAV = 0;
    wait_cycles(5);
    if (SS !== 1) begin
        $fatal(1, "FAIL: SS not high when DAV low");
    end
    if (FRE !== 0) begin
        $fatal(1, "FAIL: FRE not 0 when DAV low");
    end
    if (FWE !== 0) begin
        $fatal(1, "FAIL: FWE not 0 when DAV low");
    end
    test_count++;
end
endtask

// Task: test MISO data capture
task test_miso_capture;
begin
    reg [8:0] tx;
    reg [7:0] rx;
    
    // Test with specific MISO pattern
    tx = 9'h0A5;
    rx = 8'h3C;
    
    // Drive MISO with expected pattern during transaction
    fork
        begin
            // Drive MISO with pattern
            MISO = 0;
            wait_cycles(2);
            MISO = 1;
            wait_cycles(2);
            MISO = 0;
            wait_cycles(2);
            MISO = 0;
            wait_cycles(2);
            MISO = 1;
            wait_cycles(2);
            MISO = 1;
            wait_cycles(2);
            MISO = 1;
            wait_cycles(2);
            MISO = 1;
            wait_cycles(2);
            MISO = 0;
        end
        begin
            spi_transaction(tx, rx, 0, 2'b00, 3'b000, rx, 1, 1);
        end
    join
    test_count++;
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 1;
    DAV = 0;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    TD = 9'b0;
    MISO = 0;
    
    // Wait for reset
    wait_cycles(2);
    Rst = 0;
    wait_cycles(2);
    
    // Check reset state
    check_reset();
    test_count++;
    
    // Test no DAV
    test_no_dav();
    
    // Test MSB first modes
    test_msb_modes();
    
    // Test LSB first modes
    test_lsb_modes();
    
    // Test different rates
    test_rates();
    
    // Test data patterns
    test_data_patterns();
    
    // Test MISO capture
    test_miso_capture();
    
    // Additional edge cases
    // Test with DAV asserted and then deasserted
    begin
        DAV = 1;
        TD = 9'h123;
        wait_cycles(1);
        DAV = 0;
        wait_cycles(20);
        if (SS !== 1) begin
            $fatal(1, "FAIL: SS not high after DAV deasserted");
        end
        test_count++;
    end
    
    // Test reset during operation
    begin
        DAV = 1;
        TD = 9'h0FF;
        wait_cycles(3);
        Rst = 1;
        wait_cycles(2);
        Rst = 0;
        wait_cycles(2);
        check_reset();
        test_count++;
    end
    
    // Test all modes with different data
    begin
        integer i, j;
        for (i = 0; i < 4; i++) begin
            for (j = 0; j < 4; j++) begin
                TD = 9'h1A5;
                spi_transaction(9'h1A5, 8'hA5, j[0], i[1:0], 3'b000, 8'hA5, 1, 1);
                test_count++;
            end
        end
    end
    
    // Summary
    $display("ALL TESTS PASSED");
    $display("Total tests executed: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
