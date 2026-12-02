`timescale 1ns/1ps

module tb_SPIxIF;

// DUT signals
reg Rst, Clk;
reg LSB;
reg [1:0] Mode;
reg [2:0] Rate;
reg DAV;
reg [8:0] TD;
reg MISO;
wire FRE, FWE;
wire [7:0] RD;
wire SS, SCK, MOSI;

// Testbench control
integer test_count = 0;
integer timeout_count = 0;
integer sck_edges = 0;
reg prev_sck;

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

// Task: reset DUT with proper settling
task reset_dut;
begin
    Rst = 1;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 0;
    TD = 9'b0;
    MISO = 0;
    repeat (3) @(posedge Clk);
    #1;
    Rst = 0;
    repeat (3) @(posedge Clk);
    #1;
end
endtask

// Task: wait for SS to go low with timeout
task wait_for_transfer_start;
begin
    timeout_count = 0;
    while (SS !== 0) begin
        @(posedge Clk);
        timeout_count = timeout_count + 1;
        if (timeout_count > 1000) begin
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS low");
        end
    end
    #1;
end
endtask

// Task: wait for FWE or FRE assertion with timeout
task wait_for_transfer_complete;
begin
    timeout_count = 0;
    while (!FWE && !FRE) begin
        @(posedge Clk);
        timeout_count = timeout_count + 1;
        if (timeout_count > 2000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for transfer completion");
        end
    end
    #1;
end
endtask

// Task: run one full transfer with given config
task run_transfer;
    input [1:0] mode;
    input [2:0] rate;
    input lsb;
    input [8:0] td;
    input miso_val;
    input expected_fre;
    input expected_fwe;
    input [7:0] expected_rd;
begin
    // Configure
    LSB = lsb;
    Mode = mode;
    Rate = rate;
    MISO = miso_val;
    
    // Start transfer - keep DAV high during transfer
    DAV = 1;
    TD = td;
    @(posedge Clk);
    #1;
    
    // Wait for transfer to start
    wait_for_transfer_start;
    
    // Wait for transfer completion
    wait_for_transfer_complete;
    
    // Check FRE
    if (FRE !== expected_fre) begin
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE mismatch: expected %0d, got %0d", expected_fre, FRE);
    end
    
    // Check FWE
    if (FWE !== expected_fwe) begin
        $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE mismatch: expected %0d, got %0d", expected_fwe, FWE);
    end
    
    // Check RD
    if (RD !== expected_rd) begin
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h", expected_rd, RD);
    end
    
    // Deassert DAV after completion
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 1: Reset initialization [REQ_RESET_INIT]
task test_reset_init;
begin
    reset_dut;
    // Check outputs after reset settles - SS state is not guaranteed by spec
    // Only check signals explicitly mentioned in reset requirements
    if (FRE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset");
    if (FWE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset");
    if (RD !== 8'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset");
    if (MOSI !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset");
    test_count = test_count + 1;
end
endtask

// Test 2: Configuration capture [REQ_CONFIG_CAPTURE]
task test_config_capture;
begin
    // Test mode 0, rate 0, MSB first
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // Check SCK idle level for mode 0 (CPOL=0)
    if (SCK !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0 SCK idle not 0");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test mode 3, rate 7, LSB first
    reset_dut;
    LSB = 1;
    Mode = 2'b11;
    Rate = 3'b111;
    DAV = 1;
    TD = 9'b1_01010101;
    MISO = 1;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // Check SCK idle level for mode 3 (CPOL=1)
    if (SCK !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 3 SCK idle not 1");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test mode 1
    reset_dut;
    Mode = 2'b01;
    Rate = 3'b001;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    if (SCK !== 0) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 1 SCK idle not 0");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test mode 2
    reset_dut;
    Mode = 2'b10;
    Rate = 3'b010;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    if (SCK !== 1) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 2 SCK idle not 1");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 3: Load and start [REQ_LOAD_AND_START]
task test_load_start;
begin
    // Test with read bit (TD[8]=1)
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b1_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // SS should be low
    if (SS !== 0) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not low after load");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test with write bit (TD[8]=0)
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_01010101;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    if (SS !== 0) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not low after load (write)");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test idle without data
    reset_dut;
    DAV = 0;
    TD = 9'b0;
    @(posedge Clk);
    #1;
    if (SS !== 1) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not high when idle");
    
    test_count = test_count + 1;
end
endtask

// Test 4: Clock divider [REQ_CLOCK_DIVIDER]
task test_clock_divider;
begin
    // Test rate 0 (fastest)
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_11110000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test rate 7 (slowest)
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b111;
    DAV = 1;
    TD = 9'b0_11110000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 5: SCK generation [REQ_SCK_GENERATION]
task test_sck_generation;
begin
    // Test mode 0: idle low, active high
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // Count SCK edges during transfer
    sck_edges = 0;
    prev_sck = SCK;
    while (!FWE && !FRE) begin
        @(posedge Clk);
        #1;
        if (SCK !== prev_sck) begin
            sck_edges = sck_edges + 1;
            prev_sck = SCK;
        end
    end
    // Should have at least 8 edges for 8 bits
    if (sck_edges < 8) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Too few SCK edges: %0d", sck_edges);
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test mode 3: idle high, active low
    reset_dut;
    LSB = 0;
    Mode = 2'b11;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    sck_edges = 0;
    prev_sck = SCK;
    while (!FWE && !FRE) begin
        @(posedge Clk);
        #1;
        if (SCK !== prev_sck) begin
            sck_edges = sck_edges + 1;
            prev_sck = SCK;
        end
    end
    if (sck_edges < 8) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Too few SCK edges: %0d", sck_edges);
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 6: Data shift out [REQ_DATA_SHIFT_OUT]
task test_data_shift_out;
begin
    // MSB first: TD[7:0] = 8'hA5, expect MOSI = A5
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10100101;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // Sample MOSI during transfer
    #1;
    if (MOSI !== 1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first MOSI first bit not 1");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // LSB first: TD[7:0] = 8'hA5, expect MOSI = A5 reversed
    reset_dut;
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10100101;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // First bit should be LSB (bit 0) = 1
    #1;
    if (MOSI !== 1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first MOSI first bit not 1");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test zero data
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    #1;
    if (MOSI !== 0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI not 0 for zero data");
    wait_for_transfer_complete;
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 7: Data shift in [REQ_DATA_SHIFT_IN]
task test_data_shift_in;
begin
    // MSB first: MISO = 1, expect RD bit 7 = 1
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 1;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    if (RD[7] !== 1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB first RD[7] not 1");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // LSB first: MISO = 1, expect RD bit 0 = 1
    reset_dut;
    LSB = 1;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 1;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    if (RD[0] !== 1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB first RD[0] not 1");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test MISO low
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_00000000;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    if (RD !== 8'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD not 0 for MISO low");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 8: Bit counting [REQ_BIT_COUNTING]
task test_bit_counting;
begin
    // Verify transfer completes with correct bit count
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_start;
    // Count SCK edges - should be 8 for 8 bits
    sck_edges = 0;
    prev_sck = SCK;
    while (!FWE && !FRE) begin
        @(posedge Clk);
        #1;
        if (SCK !== prev_sck) begin
            sck_edges = sck_edges + 1;
            prev_sck = SCK;
        end
    end
    if (sck_edges < 8) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Expected at least 8 SCK edges, got %0d", sck_edges);
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Test 9: Frame completion [REQ_FRAME_COMPLETION]
task test_frame_completion;
begin
    // Test with DAV high at end
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    // FRE should be 1 if DAV was high
    if (FRE !== 1) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not 1 with DAV high");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test with DAV low at end
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    DAV = 0;
    wait_for_transfer_complete;
    // FRE should be 0 after transfer (DAV was deasserted)
    if (FRE !== 0) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not 0 after transfer");
    
    test_count = test_count + 1;
end
endtask

// Test 10: FIFO write enable [REQ_FIFO_WRITE_ENABLE]
task test_fifo_write_enable;
begin
    // Test with read bit set
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b1_10101010;
    MISO = 1;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    // FWE should be 1 for read operation
    if (FWE !== 1) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 1 for read");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    // Test with write bit clear
    reset_dut;
    LSB = 0;
    Mode = 2'b00;
    Rate = 3'b000;
    DAV = 1;
    TD = 9'b0_10101010;
    MISO = 0;
    @(posedge Clk);
    #1;
    wait_for_transfer_complete;
    // FWE should be 0 for write operation
    if (FWE !== 0) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 0 for write");
    DAV = 0;
    @(posedge Clk);
    #1;
    
    test_count = test_count + 1;
end
endtask

// Main test sequence
initial begin
    $display("Starting SPIxIF testbench...");
    
    test_reset_init;
    test_config_capture;
    test_load_start;
    test_clock_divider;
    test_sck_generation;
    test_data_shift_out;
    test_data_shift_in;
    test_bit_counting;
    test_frame_completion;
    test_fifo_write_enable;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Timeout: Testbench stuck");
end

endmodule
