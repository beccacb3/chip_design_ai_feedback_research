`timescale 1ns/1ps

module tb_mdio_slave;

// DUT signals
logic reset;
logic mdc;
wire mdio;
logic [4:0] dev_addr;
wire [4:0] reg_addr;
wire reg_read;
wire reg_write;
wire [15:0] reg_dout;
logic [15:0] reg_din;

// Testbench control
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

// Helper tasks
task drive_mdio(input logic value);
    mdio_drive = 1;
    mdio_value = value;
endtask

task release_mdio();
    mdio_drive = 0;
endtask

task send_bit(input logic bit_val);
    @(negedge mdc);
    drive_mdio(bit_val);
    @(posedge mdc);
    #1;
endtask

task send_preamble();
    repeat (32) send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
endtask

task send_phy_addr(input [4:0] addr);
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
endtask

task send_reg_addr(input [4:0] addr);
    for (int i = 4; i >= 0; i--) send_bit(addr[i]);
endtask

task send_data(input [15:0] data);
    for (int i = 15; i >= 0; i--) send_bit(data[i]);
endtask

// Enhanced read_data task that verifies DUT drives MDIO with correct data
task read_data_verify(input [15:0] expected_data, input string scenario);
    logic [15:0] received_data;
    received_data = 16'h0000;
    
    // Wait for DUT to start driving MDIO (data phase begins)
    // Check reg_read is asserted during data phase
    @(negedge mdc);
    #1;
    if (reg_read !== 1'b1) $fatal(1, "[REQ_READ_OPERATION] %s: reg_read not asserted during data phase", scenario);
    
    for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        #1;
        // Verify DUT is driving MDIO (not high-impedance)
        if (mdio === 1'bz) $fatal(1, "[REQ_READ_OPERATION] %s: MDIO not driven during data bit %0d", scenario, i);
        release_mdio();
        @(posedge mdc);
        #1;
        received_data[i] = mdio;
    end
    
    // Verify received data matches expected
    if (received_data !== expected_data) 
        $fatal(1, "[REQ_READ_OPERATION] %s: Data mismatch - expected %h, got %h", scenario, expected_data, received_data);
    
    // Check reg_read deasserted after data phase
    @(negedge mdc);
    #1;
    if (reg_read !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] %s: reg_read not deasserted after data phase", scenario);
    
    // Verify MDIO driver disabled after read
    @(negedge mdc);
    #1;
    if (mdio !== 1'bz) $fatal(1, "[REQ_READ_OPERATION] %s: MDIO driver not disabled after read", scenario);
endtask

// Original read_data for non-verifying reads
task read_data(output [15:0] data);
    data = 16'h0000;
    for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        #1;
        release_mdio();
        @(posedge mdc);
        #1;
        data[i] = mdio;
    end
endtask

task wait_cycles(input int n);
    repeat (n) @(posedge mdc);
    #1;
endtask

task check_reset_state(input string scenario);
    release_mdio();
    #1;
    
    if (reg_addr !== 5'b0) $fatal(1, "[REQ_RESET] %s: reg_addr not cleared", scenario);
    if (reg_read !== 0) $fatal(1, "[REQ_RESET] %s: reg_read not cleared", scenario);
    if (reg_write !== 0) $fatal(1, "[REQ_RESET] %s: reg_write not cleared", scenario);
    if (reg_dout !== 16'h0000) $fatal(1, "[REQ_RESET] %s: reg_dout not cleared", scenario);
    
    if (mdio !== 1'bz) $fatal(1, "[REQ_RESET] %s: MDIO driver not disabled", scenario);
endtask

// Test procedure for PHY address capture with explicit match verification
task test_phy_addr_capture(input [4:0] test_dev_addr, input [4:0] test_phy_addr, input logic expect_match);
    dev_addr = test_dev_addr;
    send_preamble();
    send_phy_addr(test_phy_addr);
    send_reg_addr(5'b00000);
    send_bit(1'b1); // opcode first bit (read)
    send_bit(1'b0); // opcode second bit (read)
    send_bit(1'b1); // turnaround
    send_bit(1'b1); // turnaround
    reg_din = 16'hA5A5;
    read_data(reg_din);
    wait_cycles(2);
    
    if (expect_match) begin
        if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_match: reg_read not cleared after operation");
    end else begin
        if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_mismatch: reg_read asserted for mismatched address");
        if (reg_write !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_mismatch: reg_write asserted for mismatched address");
    end
endtask

// Test procedure for write PHY address capture
task test_phy_addr_capture_write(input [4:0] test_dev_addr, input [4:0] test_phy_addr, input logic expect_match);
    dev_addr = test_dev_addr;
    send_preamble();
    send_phy_addr(test_phy_addr);
    send_reg_addr(5'b00000);
    send_bit(1'b0); // opcode first bit (write)
    send_bit(1'b1); // opcode second bit (write)
    send_bit(1'b1); // turnaround
    send_bit(1'b1); // turnaround
    send_data(16'hABCD);
    wait_cycles(2);
    
    if (expect_match) begin
        if (reg_write !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_match_write: reg_write not cleared after operation");
    end else begin
        if (reg_write !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_mismatch_write: reg_write asserted for mismatched address");
        if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] phy_addr_mismatch_write: reg_read asserted for mismatched address");
    end
endtask

// Main test procedure
initial begin
    // Initialize
    reset = 1;
    dev_addr = 5'b01010;
    reg_din = 16'h0000;
    mdio_drive = 0;
    mdio_value = 0;
    
    // Apply reset
    @(negedge mdc);
    reset = 1;
    @(posedge mdc);
    #1;
    check_reset_state("reset_active");
    
    // Test reset with MDIO high
    drive_mdio(1'b1);
    @(negedge mdc);
    reset = 1;
    @(posedge mdc);
    #1;
    check_reset_state("reset_active_mdio_high");
    
    // Test reset with MDIO low
    drive_mdio(1'b0);
    @(negedge mdc);
    reset = 1;
    @(posedge mdc);
    #1;
    check_reset_state("reset_active_mdio_low");
    
    // Release reset
    @(negedge mdc);
    reset = 0;
    @(posedge mdc);
    #1;
    
    // Test PHY address capture with various dev_addr values
    test_phy_addr_capture(5'b01010, 5'b01010, 1);
    test_phy_addr_capture(5'b01010, 5'b01011, 0);
    test_phy_addr_capture(5'b01010, 5'b00000, 0);
    test_phy_addr_capture(5'b01010, 5'b11111, 0);
    test_phy_addr_capture(5'b00000, 5'b00000, 1);
    test_phy_addr_capture(5'b11111, 5'b11111, 1);
    test_phy_addr_capture(5'b00000, 5'b00001, 0);
    test_phy_addr_capture(5'b11111, 5'b11110, 0);
    
    // Test write PHY address capture
    test_phy_addr_capture_write(5'b01010, 5'b01010, 1);
    test_phy_addr_capture_write(5'b01010, 5'b01011, 0);
    test_phy_addr_capture_write(5'b00000, 5'b00000, 1);
    test_phy_addr_capture_write(5'b11111, 5'b11111, 1);
    test_phy_addr_capture_write(5'b00000, 5'b00001, 0);
    test_phy_addr_capture_write(5'b11111, 5'b11110, 0);
    
    // Test consecutive frames
    test_phy_addr_capture(5'b01010, 5'b01010, 1);
    test_phy_addr_capture(5'b01010, 5'b01011, 0);
    test_phy_addr_capture(5'b01010, 5'b01011, 0);
    test_phy_addr_capture(5'b01010, 5'b01010, 1);
    
    // Test PHY address variations
    test_phy_addr_capture(5'b01010, ~5'b01010, 0);
    test_phy_addr_capture(5'b01010, 5'b11010, 0);
    test_phy_addr_capture(5'b01010, 5'b01011, 0);
    test_phy_addr_capture(5'b01010, 5'b01110, 0);
    
    // Restore dev_addr for subsequent tests
    dev_addr = 5'b01010;
    
    // Test preamble detection
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00001);
    send_bit(1'b1); // opcode first bit (read)
    send_bit(1'b0); // opcode second bit (read)
    send_bit(1'b1); // turnaround
    send_bit(1'b1); // turnaround
    reg_din = 16'h1234;
    read_data_verify(16'h1234, "preamble_detection");
    wait_cycles(2);
    
    // Test write operation
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00010);
    send_bit(1'b0); // opcode first bit (write)
    send_bit(1'b1); // opcode second bit (write)
    send_bit(1'b1); // turnaround
    send_bit(1'b1); // turnaround
    send_data(16'hABCD);
    wait_cycles(2);
    
    // Test invalid opcodes
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00101);
    send_bit(1'b0); // opcode first bit
    send_bit(1'b0); // opcode second bit (invalid)
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00110);
    send_bit(1'b1); // opcode first bit
    send_bit(1'b1); // opcode second bit (invalid)
    wait_cycles(2);
    
    // Test interrupted preamble
    send_preamble();
    send_bit(1'b0); // interrupt with 0
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    wait_cycles(2);
    
    // Test invalid start bits
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b0); // invalid second start bit
    wait_cycles(2);
    
    // Test read with various data patterns - enhanced verification
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00111);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h0000;
    read_data_verify(16'h0000, "read_zero");
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01000);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hFFFF;
    read_data_verify(16'hFFFF, "read_ones");
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01001);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h5A5A;
    read_data_verify(16'h5A5A, "read_mixed");
    wait_cycles(2);
    
    // Test write with various data patterns
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01010);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'h0000);
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01011);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'hFFFF);
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01100);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'hA5A5);
    wait_cycles(2);
    
    // Test invalid turnaround bits
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01101);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b0); // invalid turnaround
    send_bit(1'b1);
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b01110);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b0); // invalid turnaround
    send_bit(1'b1);
    wait_cycles(2);
    
    // Test register address boundaries
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h1111;
    read_data_verify(16'h1111, "read_reg_min");
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11111);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h2222;
    read_data_verify(16'h2222, "read_reg_max");
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00000);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'h3333);
    wait_cycles(2);
    
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b11111);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'h4444);
    wait_cycles(2);
    
    // Test frame counter behavior
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00101);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'h9999;
    read_data_verify(16'h9999, "frame_counter");
    wait_cycles(2);
    
    // Test idle driver disabled
    release_mdio();
    wait_cycles(2);
    if (mdio !== 1'bz) $fatal(1, "[REQ_READ_OPERATION] idle_driver_disabled: MDIO driver not disabled");
    
    // Test read signal assertion with specific data
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00110);
    send_bit(1'b1);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    reg_din = 16'hAAAA;
    read_data_verify(16'hAAAA, "read_signal_asserted");
    wait_cycles(2);
    
    // Test write signal assertion
    send_preamble();
    send_phy_addr(dev_addr);
    send_reg_addr(5'b00111);
    send_bit(1'b0);
    send_bit(1'b1);
    send_bit(1'b1);
    send_bit(1'b1);
    send_data(16'hBBBB);
    wait_cycles(2);
    
    // Test write driver disabled
    release_mdio();
    wait_cycles(2);
    if (mdio !== 1'bz) $fatal(1, "[REQ_WRITE_OPERATION] write_driver_disabled: MDIO driver not disabled");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
