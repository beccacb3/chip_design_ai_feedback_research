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

// Task to send MDIO bit
task send_mdio_bit;
    input bit_val;
    begin
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = bit_val;
        @(posedge mdc);
    end
endtask

// Task to release MDIO line
task release_mdio;
    begin
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
    end
endtask

// Task to send preamble and start sequence
task send_preamble_start;
    integer i;
    begin
        for (i = 0; i < 32; i = i + 1) send_mdio_bit(1);
        send_mdio_bit(0);  // Start bit 0
        send_mdio_bit(1);  // Start bit 1
    end
endtask

// Task to send opcode, addresses, and turnaround for read
task send_read_frame_header;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    integer i;
    begin
        // Opcode 10 (read)
        send_mdio_bit(1);
        send_mdio_bit(0);
        // PHY address
        for (i = 4; i >= 0; i = i - 1) send_mdio_bit(phy_addr[i]);
        // Register address
        for (i = 4; i >= 0; i = i - 1) send_mdio_bit(reg_addr_val[i]);
        // Turnaround: first bit - master releases bus
        release_mdio();
        // Second turnaround bit - slave drives
        @(negedge mdc);
        mdio_drive = 0;  // Don't drive during slave turnaround
        @(posedge mdc);
    end
endtask

// Task to send opcode, addresses, and turnaround for write
task send_write_frame_header;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    integer i;
    begin
        // Opcode 01 (write)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // PHY address
        for (i = 4; i >= 0; i = i - 1) send_mdio_bit(phy_addr[i]);
        // Register address
        for (i = 4; i >= 0; i = i - 1) send_mdio_bit(reg_addr_val[i]);
        // Turnaround: 2 bits (master drives)
        send_mdio_bit(0);
        send_mdio_bit(0);
    end
endtask

// Task to check read operation during data phase
task check_read_during_data;
    input [15:0] expected_data;
    integer i;
    begin
        // Wait for slave to start driving (second turnaround bit)
        @(negedge mdc);
        @(posedge mdc);
        // Check reg_read is asserted during data phase
        if (reg_read !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted during data phase");
        // Sample data bits
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            if (mdio !== expected_data[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] Data bit %0d mismatch: expected %b, got %b", i, expected_data[i], mdio);
            @(posedge mdc);
        end
    end
endtask

// Task to check write operation after data phase
task check_write_after_data;
    input [15:0] expected_data;
    input [4:0] expected_addr;
    begin
        #20;
        if (reg_write !== 1) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted");
        if (reg_dout !== expected_data) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch: expected %h, got %h", expected_data, reg_dout);
        if (reg_addr !== expected_addr) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch: expected %h, got %h", expected_addr, reg_addr);
    end
endtask

// Reset task
task apply_reset;
    begin
        reset = 1;
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        @(negedge mdc);
    end
endtask

// Check reset state
task check_reset_state;
    begin
        if (reg_addr !== 5'b0) $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared");
        if (reg_read !== 0) $fatal(1, "FAIL: [REQ_RESET] reg_read not cleared");
        if (reg_write !== 0) $fatal(1, "FAIL: [REQ_RESET] reg_write not cleared");
        if (reg_dout !== 16'b0) $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared");
    end
endtask

// Test scenarios
initial begin
    integer i;
    // Initialize
    reset = 0;
    mdio_drive = 0;
    mdio_value = 0;
    dev_addr = 5'b01010;
    reg_din = 16'hA5A5;
    
    // Test 1: Reset active
    apply_reset();
    check_reset_state();
    test_count = test_count + 1;
    $display("Test 1 passed: Reset active");
    
    // Test 2: Reset with MDIO high
    mdio_drive = 1;
    mdio_value = 1;
    apply_reset();
    check_reset_state();
    mdio_drive = 0;
    test_count = test_count + 1;
    $display("Test 2 passed: Reset with MDIO high");
    
    // Test 3: Reset with MDIO low
    mdio_drive = 1;
    mdio_value = 0;
    apply_reset();
    check_reset_state();
    mdio_drive = 0;
    test_count = test_count + 1;
    $display("Test 3 passed: Reset with MDIO low");
    
    // Test 4: Preamble detection and start sequence
    apply_reset();
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00001);
    check_read_during_data(16'hA5A5);
    #20;
    test_count = test_count + 1;
    $display("Test 4 passed: Preamble and start sequence");
    
    // Test 5: Read operation with address match
    apply_reset();
    reg_din = 16'h1234;
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00010);
    check_read_during_data(16'h1234);
    #20;
    if (reg_addr !== 5'b00010) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch");
    test_count = test_count + 1;
    $display("Test 5 passed: Read operation with address match");
    
    // Test 6: Write operation with address match
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b00011);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'hABCD[i]);
    check_write_after_data(16'hABCD, 5'b00011);
    test_count = test_count + 1;
    $display("Test 6 passed: Write operation with address match");
    
    // Test 7: Read operation with address mismatch
    apply_reset();
    send_preamble_start();
    send_read_frame_header(5'b11111, 5'b00100);
    // Complete the frame (slave should ignore)
    for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
    end
    #20;
    if (reg_read !== 0) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted on mismatch");
    if (reg_write !== 0) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch");
    test_count = test_count + 1;
    $display("Test 7 passed: Read operation with address mismatch");
    
    // Test 8: Write operation with address mismatch
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b11111, 5'b00101);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'hDEAD[i]);
    #20;
    if (reg_write !== 0) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on mismatch");
    if (reg_dout !== 16'h0) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout changed on mismatch");
    test_count = test_count + 1;
    $display("Test 8 passed: Write operation with address mismatch");
    
    // Test 9: Read with all zeros data
    apply_reset();
    reg_din = 16'h0000;
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00110);
    check_read_during_data(16'h0000);
    #20;
    test_count = test_count + 1;
    $display("Test 9 passed: Read with all zeros data");
    
    // Test 10: Read with all ones data
    apply_reset();
    reg_din = 16'hFFFF;
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00111);
    check_read_during_data(16'hFFFF);
    #20;
    test_count = test_count + 1;
    $display("Test 10 passed: Read with all ones data");
    
    // Test 11: Write with all zeros data
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b01000);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'h0000[i]);
    check_write_after_data(16'h0000, 5'b01000);
    test_count = test_count + 1;
    $display("Test 11 passed: Write with all zeros data");
    
    // Test 12: Write with all ones data
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b01001);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'hFFFF[i]);
    check_write_after_data(16'hFFFF, 5'b01001);
    test_count = test_count + 1;
    $display("Test 12 passed: Write with all ones data");
    
    // Test 13: Read with mixed data
    apply_reset();
    reg_din = 16'h5A5A;
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b01010);
    check_read_during_data(16'h5A5A);
    #20;
    test_count = test_count + 1;
    $display("Test 13 passed: Read with mixed data");
    
    // Test 14: Write with mixed data
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b01011);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'hA5A5[i]);
    check_write_after_data(16'hA5A5, 5'b01011);
    test_count = test_count + 1;
    $display("Test 14 passed: Write with mixed data");
    
    // Test 15: Register address boundaries
    apply_reset();
    // Minimum register address
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00000);
    check_read_during_data(16'hA5A5);
    #20;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Min reg_addr mismatch");
    
    apply_reset();
    // Maximum register address
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b11111);
    check_read_during_data(16'hA5A5);
    #20;
    if (reg_addr !== 5'b11111) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Max reg_addr mismatch");
    test_count = test_count + 1;
    $display("Test 15 passed: Register address boundaries");
    
    // Test 16: PHY address boundaries
    apply_reset();
    // Minimum PHY address (doesn't match dev_addr=01010)
    send_preamble_start();
    send_read_frame_header(5'b00000, 5'b00001);
    for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
    end
    #20;
    if (reg_read !== 0) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Min PHY addr should not match");
    
    apply_reset();
    // Maximum PHY address (doesn't match dev_addr)
    send_preamble_start();
    send_read_frame_header(5'b11111, 5'b00001);
    for (i = 15; i >= 0; i = i - 1) begin
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
    end
    #20;
    if (reg_read !== 0) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Max PHY addr should not match");
    test_count = test_count + 1;
    $display("Test 16 passed: PHY address boundaries");
    
    // Test 17: Interrupted preamble
    apply_reset();
    // Send 20 ones then a zero
    for (i = 0; i < 20; i = i + 1) send_mdio_bit(1);
    send_mdio_bit(0);
    // Complete frame
    send_preamble_start();
    send_read_frame_header(5'b01010, 5'b00001);
    check_read_during_data(16'hA5A5);
    #20;
    test_count = test_count + 1;
    $display("Test 17 passed: Interrupted preamble");
    
    // Test 18: Invalid opcode
    apply_reset();
    // Send frame with invalid opcode 00
    send_preamble_start();
    send_mdio_bit(0);
    send_mdio_bit(0);
    for (i = 4; i >= 0; i = i - 1) send_mdio_bit(5'b01010[i]);
    for (i = 4; i >= 0; i = i - 1) send_mdio_bit(5'b00001[i]);
    send_mdio_bit(0);
    send_mdio_bit(0);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'h0000[i]);
    #20;
    if (reg_read !== 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read asserted for invalid opcode");
    if (reg_write !== 0) $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_write asserted for invalid opcode");
    test_count = test_count + 1;
    $display("Test 18 passed: Invalid opcode");
    
    // Test 19: Frame counter behavior
    apply_reset();
    // First write frame
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b00001);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'h1234[i]);
    check_write_after_data(16'h1234, 5'b00001);
    
    // Second write frame
    apply_reset();
    send_preamble_start();
    send_write_frame_header(5'b01010, 5'b00010);
    for (i = 15; i >= 0; i = i - 1) send_mdio_bit(16'h5678[i]);
    check_write_after_data(16'h5678, 5'b00010);
    test_count = test_count + 1;
    $display("Test 19 passed: Frame counter behavior");
    
    // Test 20: MDIO driver disabled in idle
    apply_reset();
    #20;
    if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not high-Z in idle");
    test_count = test_count + 1;
    $display("Test 20 passed: MDIO driver disabled in idle");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
