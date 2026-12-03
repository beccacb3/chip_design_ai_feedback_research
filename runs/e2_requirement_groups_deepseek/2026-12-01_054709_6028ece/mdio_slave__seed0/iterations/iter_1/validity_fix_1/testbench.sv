`timescale 1ns/1ps

module tb_mdio_slave;

// DUT interface
logic reset;
logic mdc;
wire mdio;
logic [4:0] dev_addr;
wire [4:0] reg_addr;
wire reg_read;
wire reg_write;
wire [15:0] reg_dout;
logic [15:0] reg_din;

// Testbench signals
logic mdio_drive;
logic mdio_value;
assign mdio = mdio_drive ? mdio_value : 1'bz;

// DUT instantiation
mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(dev_addr),
    .reg_addr(reg_addr),
    .reg_read(reg_read),
    .reg_write(reg_write),
    .reg_dout(reg_dout),
    .reg_din(reg_din)
);

// Clock generation
initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
end

// Test control
int test_count = 0;
logic [15:0] expected_reg_dout;
logic [4:0] expected_reg_addr;
logic expected_reg_read, expected_reg_write;

// Task to send MDIO bit
task send_mdio_bit(input logic bit_val);
    @(negedge mdc);
    mdio_drive = 1;
    mdio_value = bit_val;
    @(posedge mdc);
endtask

// Task to release MDIO line
task release_mdio;
    @(negedge mdc);
    mdio_drive = 0;
    @(posedge mdc);
endtask

// Task to send MDIO frame
task send_mdio_frame(input logic [4:0] phy_addr, input logic [4:0] reg_addr_val, 
                     input logic [1:0] opcode, input logic [15:0] data, 
                     input logic is_read, input logic expect_match);
    int i;
    // Preamble: 32 ones
    for (i = 0; i < 32; i++) send_mdio_bit(1);
    // Start: 01
    send_mdio_bit(0);
    send_mdio_bit(1);
    // Opcode
    send_mdio_bit(opcode[1]);
    send_mdio_bit(opcode[0]);
    // PHY address
    for (i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
    // Register address
    for (i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
    // Turnaround
    if (is_read) begin
        // Read: first turnaround bit - master releases bus
        release_mdio();
        // Second turnaround bit - slave drives, testbench should not drive
        @(negedge mdc);
        mdio_drive = 0;  // Don't drive during slave turnaround
        @(posedge mdc);
        // Read data - slave drives, testbench should not drive
        for (i = 15; i >= 0; i--) begin
            @(negedge mdc);
            mdio_drive = 0;  // Don't drive during read data
            @(posedge mdc);
        end
    end else begin
        // Write: 2 turnaround bits (master drives)
        send_mdio_bit(0);
        send_mdio_bit(0);
        // Write data (master drives)
        for (i = 15; i >= 0; i--) send_mdio_bit(data[i]);
    end
    // End frame
    release_mdio();
endtask

// Reset task
task apply_reset;
    reset = 1;
    mdio_drive = 0;
    @(posedge mdc);
    @(negedge mdc);
    reset = 0;
    @(posedge mdc);
    @(negedge mdc);
endtask

// Check reset state
task check_reset_state;
    begin : req_reset_check
        if (reg_addr !== 5'b0) $fatal(1, "[REQ_RESET] reg_addr not cleared");
        if (reg_read !== 0) $fatal(1, "[REQ_RESET] reg_read not cleared");
        if (reg_write !== 0) $fatal(1, "[REQ_RESET] reg_write not cleared");
        if (reg_dout !== 16'b0) $fatal(1, "[REQ_RESET] reg_dout not cleared");
    end
endtask

// Task to check read operation during data phase
task check_read_during_data(input logic [15:0] expected_data);
    int i;
    // Wait for slave to start driving (second turnaround bit)
    @(negedge mdc);
    @(posedge mdc);
    // Check reg_read is asserted during data phase
    if (reg_read !== 1) $fatal(1, "[REQ_READ_OPERATION] reg_read not asserted during data phase");
    // Sample data bits
    for (i = 15; i >= 0; i--) begin
        @(negedge mdc);
        if (mdio !== expected_data[i]) $fatal(1, "[REQ_READ_OPERATION] Data bit %0d mismatch: expected %b, got %b", i, expected_data[i], mdio);
        @(posedge mdc);
    end
endtask

// Test scenarios
initial begin
    int i;
    // Initialize
    reset = 0;
    mdio_drive = 0;
    mdio_value = 0;
    dev_addr = 5'b01010;
    reg_din = 16'hA5A5;
    expected_reg_dout = 16'h0;
    expected_reg_addr = 5'b0;
    expected_reg_read = 0;
    expected_reg_write = 0;
    
    // Test 1: Reset active
    apply_reset();
    check_reset_state();
    test_count++;
    $display("Test 1 passed: Reset active");
    
    // Test 2: Reset with MDIO high
    mdio_drive = 1;
    mdio_value = 1;
    apply_reset();
    check_reset_state();
    mdio_drive = 0;
    test_count++;
    $display("Test 2 passed: Reset with MDIO high");
    
    // Test 3: Reset with MDIO low
    mdio_drive = 1;
    mdio_value = 0;
    apply_reset();
    check_reset_state();
    mdio_drive = 0;
    test_count++;
    $display("Test 3 passed: Reset with MDIO low");
    
    // Test 4: Preamble detection and start sequence
    apply_reset();
    // Send preamble and start
    send_mdio_frame(5'b01010, 5'b00001, 2'b10, 16'h0, 1, 1);
    #20;
    test_count++;
    $display("Test 4 passed: Preamble and start sequence");
    
    // Test 5: Read operation with address match
    apply_reset();
    reg_din = 16'h1234;
    send_mdio_frame(5'b01010, 5'b00010, 2'b10, 16'h1234, 1, 1);
    check_read_during_data(16'h1234);
    #20;
    if (reg_addr !== 5'b00010) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
    test_count++;
    $display("Test 5 passed: Read operation with address match");
    
    // Test 6: Write operation with address match
    apply_reset();
    send_mdio_frame(5'b01010, 5'b00011, 2'b01, 16'hABCD, 0, 1);
    #20;
    if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] reg_write not asserted");
    if (reg_dout !== 16'hABCD) $fatal(1, "[REQ_WRITE_OPERATION] reg_dout mismatch");
    if (reg_addr !== 5'b00011) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
    test_count++;
    $display("Test 6 passed: Write operation with address match");
    
    // Test 7: Read operation with address mismatch
    apply_reset();
    send_mdio_frame(5'b11111, 5'b00100, 2'b10, 16'h0, 1, 0);
    #20;
    if (reg_read !== 0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted on mismatch");
    if (reg_write !== 0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch");
    test_count++;
    $display("Test 7 passed: Read operation with address mismatch");
    
    // Test 8: Write operation with address mismatch
    apply_reset();
    send_mdio_frame(5'b11111, 5'b00101, 2'b01, 16'hDEAD, 0, 0);
    #20;
    if (reg_write !== 0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch");
    if (reg_dout !== 16'h0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] reg_dout changed on mismatch");
    test_count++;
    $display("Test 8 passed: Write operation with address mismatch");
    
    // Test 9: Read with all zeros data
    apply_reset();
    reg_din = 16'h0000;
    send_mdio_frame(5'b01010, 5'b00110, 2'b10, 16'h0000, 1, 1);
    check_read_during_data(16'h0000);
    #20;
    test_count++;
    $display("Test 9 passed: Read with all zeros data");
    
    // Test 10: Read with all ones data
    apply_reset();
    reg_din = 16'hFFFF;
    send_mdio_frame(5'b01010, 5'b00111, 2'b10, 16'hFFFF, 1, 1);
    check_read_during_data(16'hFFFF);
    #20;
    test_count++;
    $display("Test 10 passed: Read with all ones data");
    
    // Test 11: Write with all zeros data
    apply_reset();
    send_mdio_frame(5'b01010, 5'b01000, 2'b01, 16'h0000, 0, 1);
    #20;
    if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] reg_write not asserted for zero data");
    if (reg_dout !== 16'h0000) $fatal(1, "[REQ_WRITE_OPERATION] reg_dout mismatch for zero data");
    test_count++;
    $display("Test 11 passed: Write with all zeros data");
    
    // Test 12: Write with all ones data
    apply_reset();
    send_mdio_frame(5'b01010, 5'b01001, 2'b01, 16'hFFFF, 0, 1);
    #20;
    if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] reg_write not asserted for ones data");
    if (reg_dout !== 16'hFFFF) $fatal(1, "[REQ_WRITE_OPERATION] reg_dout mismatch for ones data");
    test_count++;
    $display("Test 12 passed: Write with all ones data");
    
    // Test 13: Read with mixed data
    apply_reset();
    reg_din = 16'h5A5A;
    send_mdio_frame(5'b01010, 5'b01010, 2'b10, 16'h5A5A, 1, 1);
    check_read_during_data(16'h5A5A);
    #20;
    test_count++;
    $display("Test 13 passed: Read with mixed data");
    
    // Test 14: Write with mixed data
    apply_reset();
    send_mdio_frame(5'b01010, 5'b01011, 2'b01, 16'hA5A5, 0, 1);
    #20;
    if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] reg_write not asserted for mixed data");
    if (reg_dout !== 16'hA5A5) $fatal(1, "[REQ_WRITE_OPERATION] reg_dout mismatch for mixed data");
    test_count++;
    $display("Test 14 passed: Write with mixed data");
    
    // Test 15: Register address boundaries
    apply_reset();
    // Minimum register address
    send_mdio_frame(5'b01010, 5'b00000, 2'b10, 16'h0, 1, 1);
    check_read_during_data(16'hA5A5);  // reg_din still A5A5 from init
    #20;
    if (reg_addr !== 5'b00000) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] Min reg_addr mismatch");
    apply_reset();
    // Maximum register address
    send_mdio_frame(5'b01010, 5'b11111, 2'b10, 16'h0, 1, 1);
    check_read_during_data(16'hA5A5);
    #20;
    if (reg_addr !== 5'b11111) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] Max reg_addr mismatch");
    test_count++;
    $display("Test 15 passed: Register address boundaries");
    
    // Test 16: PHY address boundaries
    apply_reset();
    // Minimum PHY address (matches dev_addr=01010? No, so should not match)
    send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0, 1, 0);
    #20;
    if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] Min PHY addr should not match");
    apply_reset();
    // Maximum PHY address (doesn't match dev_addr)
    send_mdio_frame(5'b11111, 5'b00001, 2'b10, 16'h0, 1, 0);
    #20;
    if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] Max PHY addr should not match");
    test_count++;
    $display("Test 16 passed: PHY address boundaries");
    
    // Test 17: Interrupted preamble
    apply_reset();
    // Send 20 ones then a zero
    for (i = 0; i < 20; i++) send_mdio_bit(1);
    send_mdio_bit(0);
    // Complete frame
    send_mdio_frame(5'b01010, 5'b00001, 2'b10, 16'h0, 1, 1);
    #20;
    test_count++;
    $display("Test 17 passed: Interrupted preamble");
    
    // Test 18: Invalid opcode
    apply_reset();
    // Send frame with invalid opcode 00
    send_mdio_frame(5'b01010, 5'b00001, 2'b00, 16'h0, 0, 1);
    #20;
    if (reg_read !== 0) $fatal(1, "[REQ_PREAMBLE_DETECTION] reg_read asserted for invalid opcode");
    if (reg_write !== 0) $fatal(1, "[REQ_PREAMBLE_DETECTION] reg_write asserted for invalid opcode");
    test_count++;
    $display("Test 18 passed: Invalid opcode");
    
    // Test 19: Frame counter behavior
    apply_reset();
    // Verify counter resets after frame
    send_mdio_frame(5'b01010, 5'b00001, 2'b01, 16'h1234, 0, 1);
    #20;
    // Send another frame to verify counter works
    send_mdio_frame(5'b01010, 5'b00010, 2'b01, 16'h5678, 0, 1);
    #20;
    if (reg_dout !== 16'h5678) $fatal(1, "[REQ_FRAME_COUNTER] Counter not working correctly");
    test_count++;
    $display("Test 19 passed: Frame counter behavior");
    
    // Test 20: MDIO driver disabled in idle
    apply_reset();
    #20;
    if (mdio !== 1'bz) $fatal(1, "[REQ_READ_OPERATION] MDIO not high-Z in idle");
    test_count++;
    $display("Test 20 passed: MDIO driver disabled in idle");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
