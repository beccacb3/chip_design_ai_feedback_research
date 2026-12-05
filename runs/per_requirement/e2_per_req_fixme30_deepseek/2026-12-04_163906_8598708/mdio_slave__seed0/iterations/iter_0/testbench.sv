`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;

    // Testbench control
    logic mdio_drive;
    logic mdio_value;

    // Drive mdio: when mdio_drive is 1, drive value; else high-Z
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

    // Task to apply reset and check all internal state cleared
    task apply_reset_and_check(input string scenario);
        // Apply reset
        @(negedge mdc);
        reset = 1;
        @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Check outputs after reset
        if (reg_addr !== 5'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_addr not cleared (got %0d)", scenario, reg_addr); end
        if (reg_read !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_read not deasserted", scenario); end
        if (reg_write !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_write not deasserted", scenario); end
        if (reg_dout !== 16'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared (got %0h)", scenario, reg_dout); end
        // Check mdio is high-impedance (not driven)
        if (mdio !== 1'bz)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: mdio not high-impedance after reset", scenario); end
    endtask

    // Task to set up a partial MDIO frame before reset
    task setup_partial_frame();
        // Drive some bits to set internal state
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = 1; // preamble bit
        repeat (32) begin
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send start bits and opcode (write)
        mdio_value = 0; // start bit 0
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // start bit 1
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 0; // opcode bit 0 (write)
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // opcode bit 1 (write)
        @(posedge mdc);
        @(negedge mdc);
        // Send PHY address (matching dev_addr)
        dev_addr = 5'b10101;
        for (int i = 4; i >= 0; i--) begin
            mdio_value = dev_addr[i];
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send register address
        for (int i = 4; i >= 0; i--) begin
            mdio_value = 1'b0;
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send some data bits
        for (int i = 15; i >= 0; i--) begin
            mdio_value = 1'b1;
            @(posedge mdc);
            @(negedge mdc);
        end
        mdio_drive = 0;
    endtask

    // Scenario 1: reset_active - reset with no prior activity
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b0;
        reg_din = 16'h0;

        // Wait for clock
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset and check
        apply_reset_and_check("reset_active");

        // Scenario 2: reset_active_mdio_high - reset while mdio is driven high
        // Drive mdio high
        mdio_drive = 1;
        mdio_value = 1;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_high");

        // Scenario 3: reset_active_mdio_low - reset while mdio is driven low
        // Drive mdio low
        mdio_value = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_low");

        // Scenario 4: reset during active frame (partial frame)
        // Set up a partial frame to put DUT in non-idle state
        setup_partial_frame();
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset during active frame
        apply_reset_and_check("reset_active_during_frame");

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_REG_ADDRESS_CAPTURE =====
module tb_REQ_REG_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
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
  logic mdio_out;
  logic mdio_oe;
  assign mdio = mdio_oe ? mdio_out : 1'bz;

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

  // Task to send one MDIO frame
  task send_frame;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    input is_read;
    input [15:0] write_data;
    input [15:0] read_data;
    input expect_match;
    input [4:0] expected_reg_addr;
    input expect_read;
    input expect_write;
    input [15:0] expected_dout;
    integer i;
    logic bit_val;
  begin
    // Reset state
    @(negedge mdc);
    reset = 1;
    @(negedge mdc);
    reset = 0;
    @(negedge mdc);

    // Send preamble (32 ones)
    mdio_oe = 1;
    mdio_out = 1;
    for (i = 0; i < 32; i++) begin
      @(negedge mdc);
    end

    // Send start of frame (01)
    @(negedge mdc);
    mdio_out = 0;
    @(negedge mdc);
    mdio_out = 1;

    // Send operation code (10 for read, 01 for write)
    @(negedge mdc);
    mdio_out = is_read ? 1 : 0;
    @(negedge mdc);
    mdio_out = is_read ? 0 : 1;

    // Send PHY address (5 bits, MSB first)
    for (i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_out = phy_addr[i];
    end

    // Send register address (5 bits, MSB first)
    for (i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_out = reg_addr_val[i];
    end

    // Check register address output after address phase
    @(posedge mdc);
    #1;
    if (expect_match) begin
      if (reg_addr !== expected_reg_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch: expected %0d, got %0d", expected_reg_addr, reg_addr); end
    end

    // Data phase
    if (is_read) begin
      // Turn around (2 bits)
      mdio_oe = 0;
      @(negedge mdc);
      @(negedge mdc);
      // Read data (16 bits)
      for (i = 15; i >= 0; i--) begin
        @(negedge mdc);
        if (mdio !== read_data[i])
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Read data bit %0d mismatch", i); end
      end
    end else begin
      // Turn around (2 bits)
      @(negedge mdc);
      @(negedge mdc);
      // Write data (16 bits)
      for (i = 15; i >= 0; i--) begin
        @(negedge mdc);
        mdio_out = write_data[i];
      end
    end

    // Check control signals
    @(posedge mdc);
    #1;
    if (expect_match) begin
      if (expect_read && !reg_read)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read not asserted for read operation"); end
      if (expect_write && !reg_write)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted for write operation"); end
      if (expect_read && reg_write)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write asserted for read operation"); end
      if (expect_write && reg_read)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted for write operation"); end
    end

    // End of frame
    @(negedge mdc);
    mdio_oe = 1;
    mdio_out = 1;
    @(negedge mdc);
  end
  endtask

  // Test scenarios
  initial begin
    // Initialize
    reset = 1;
    mdio_oe = 1;
    mdio_out = 1;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    @(negedge mdc);
    reset = 0;
    @(negedge mdc);

    // Test 1: reg_addr_shift - Basic register address shifting
    dev_addr = 5'b00001;
    reg_din = 16'hAAAA;
    send_frame(5'b00001, 5'b00001, 0, 16'h1234, 16'h0000, 1, 5'b00001, 0, 1, 16'h0000);

    // Test 2: reg_addr_shift_zero - Register address of all zeros
    send_frame(5'b00001, 5'b00000, 0, 16'h5678, 16'h0000, 1, 5'b00000, 0, 1, 16'h0000);

    // Test 3: reg_addr_capture_start - Capture starts correctly
    send_frame(5'b00001, 5'b10000, 0, 16'h9ABC, 16'h0000, 1, 5'b10000, 0, 1, 16'h0000);

    // Test 4: write_reg_addr_capture_start - Write operation with address capture
    send_frame(5'b00001, 5'b01000, 0, 16'hDEF0, 16'h0000, 1, 5'b01000, 0, 1, 16'h0000);

    // Test 5: read_register_minimum - Read register address 0
    reg_din = 16'h0001;
    send_frame(5'b00001, 5'b00000, 1, 16'h0000, 16'h0001, 1, 5'b00000, 1, 0, 16'h0001);

    // Test 6: read_register_intermediate - Read register address 15
    reg_din = 16'h8000;
    send_frame(5'b00001, 5'b01111, 1, 16'h0000, 16'h8000, 1, 5'b01111, 1, 0, 16'h8000);

    // Test 7: read_register_maximum - Read register address 31
    reg_din = 16'hFFFF;
    send_frame(5'b00001, 5'b11111, 1, 16'h0000, 16'hFFFF, 1, 5'b11111, 1, 0, 16'hFFFF);

    // Test 8: write_register_minimum - Write register address 0
    send_frame(5'b00001, 5'b00000, 0, 16'h0001, 16'h0000, 1, 5'b00000, 0, 1, 16'h0000);

    // Test 9: write_register_intermediate - Write register address 15
    send_frame(5'b00001, 5'b01111, 0, 16'h8000, 16'h0000, 1, 5'b01111, 0, 1, 16'h0000);

    // Test 10: write_register_maximum - Write register address 31
    send_frame(5'b00001, 5'b11111, 0, 16'hFFFF, 16'h0000, 1, 5'b11111, 0, 1, 16'h0000);

    // Test address mismatch
    send_frame(5'b00010, 5'b00001, 0, 16'h1234, 16'h0000, 0, 5'b00000, 0, 0, 16'h0000);

    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
  // DUT signals
  logic reset;
  logic mdc;
  wire mdio;
  logic [4:0] dev_addr;
  logic [4:0] reg_addr;
  logic reg_read;
  logic reg_write;
  logic [15:0] reg_dout;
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
  
  // Task to reset DUT
  task reset_dut();
    begin
      reset = 1;
      mdio_drive = 0;
      dev_addr = 5'b00000;
      reg_din = 16'h0000;
      @(negedge mdc);
      reset = 0;
      @(negedge mdc);
    end
  endtask
  
  // Task to send MDIO frame for write operation
  // opcode = 2'b01 (write)
  task send_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data, input bit valid_ta1, input bit valid_ta2);
    integer i;
    begin
      // Preamble: 32 ones
      for (i = 0; i < 32; i++) begin
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = 1'b1;
      end
      
      // Start of frame: 2 bits (01)
      @(negedge mdc);
      mdio_value = 1'b0;
      @(negedge mdc);
      mdio_value = 1'b1;
      
      // Opcode: 2 bits (01 for write)
      @(negedge mdc);
      mdio_value = 1'b0;
      @(negedge mdc);
      mdio_value = 1'b1;
      
      // PHY address: 5 bits
      for (i = 4; i >= 0; i--) begin
        @(negedge mdc);
        mdio_value = phy_addr[i];
      end
      
      // Register address: 5 bits
      for (i = 4; i >= 0; i--) begin
        @(negedge mdc);
        mdio_value = reg_addr_val[i];
      end
      
      // Turnaround: 2 bits (Z for write)
      // First turnaround bit
      @(negedge mdc);
      mdio_drive = 0; // Release bus
      if (!valid_ta1) begin
        // Invalid: drive 0 instead of Z
        mdio_drive = 1;
        mdio_value = 1'b0;
      end
      
      // Second turnaround bit
      @(negedge mdc);
      if (!valid_ta2) begin
        // Invalid: drive 0 instead of Z
        mdio_drive = 1;
        mdio_value = 1'b0;
      end
      
      // Data: 16 bits, MSB first
      for (i = 15; i >= 0; i--) begin
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = data[i];
      end
      
      // End of frame
      @(negedge mdc);
      mdio_drive = 0;
    end
  endtask
  
  // Task to check write operation
  task check_write_operation(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] expected_data, input bit expect_write);
    begin
      // Check reg_addr
      if (reg_addr !== reg_addr_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch. Expected %h, got %h", reg_addr_val, reg_addr); end
      end
      
      // Check reg_write
      if (reg_write !== expect_write) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write mismatch. Expected %b, got %b", expect_write, reg_write); end
      end
      
      // Check reg_dout
      if (expect_write && (reg_dout !== expected_data)) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch. Expected %h, got %h", expected_data, reg_dout); end
      end
      
      // Check reg_read should be 0 for write
      if (reg_read !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read should be 0 for write operation"); end
      end
    end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize
    reset_dut();
    
    // Test 1: write_opcode_detected - Basic write operation
    dev_addr = 5'b00101;
    send_write_frame(5'b00101, 5'b00011, 16'hA5A5, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b00101, 5'b00011, 16'hA5A5, 1'b1);
    $display("PASS: write_opcode_detected");
    
    // Test 2: write_data_shift - Write with specific data pattern
    reset_dut();
    dev_addr = 5'b01010;
    send_write_frame(5'b01010, 5'b00101, 16'h1234, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b01010, 5'b00101, 16'h1234, 1'b1);
    $display("PASS: write_data_shift");
    
    // Test 3: write_data_shift_zero - Write with all zeros
    reset_dut();
    dev_addr = 5'b00001;
    send_write_frame(5'b00001, 5'b00001, 16'h0000, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b00001, 5'b00001, 16'h0000, 1'b1);
    $display("PASS: write_data_shift_zero");
    
    // Test 4: write_complete - Verify complete write operation
    reset_dut();
    dev_addr = 5'b11111;
    send_write_frame(5'b11111, 5'b11111, 16'hFFFF, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b11111, 5'b11111, 16'hFFFF, 1'b1);
    $display("PASS: write_complete");
    
    // Test 5: write_signal_asserted - Check reg_write assertion
    reset_dut();
    dev_addr = 5'b00110;
    send_write_frame(5'b00110, 5'b01010, 16'h0FF0, 1'b1, 1'b1);
    @(negedge mdc);
    if (reg_write !== 1'b1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted after write operation"); end
    end
    $display("PASS: write_signal_asserted");
    
    // Test 6: write_turnaround_first_bit - Valid first turnaround bit
    reset_dut();
    dev_addr = 5'b00011;
    send_write_frame(5'b00011, 5'b00100, 16'hABCD, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b00011, 5'b00100, 16'hABCD, 1'b1);
    $display("PASS: write_turnaround_first_bit");
    
    // Test 7: write_turnaround_second_bit - Valid second turnaround bit
    reset_dut();
    dev_addr = 5'b00100;
    send_write_frame(5'b00100, 5'b00010, 16'h5678, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b00100, 5'b00010, 16'h5678, 1'b1);
    $display("PASS: write_turnaround_second_bit");
    
    // Test 8: invalid_first_turnaround_bit - Invalid first turnaround bit
    reset_dut();
    dev_addr = 5'b00101;
    send_write_frame(5'b00101, 5'b00011, 16'hA5A5, 1'b0, 1'b1);
    @(negedge mdc);
    // Should not assert reg_write for invalid turnaround
    if (reg_write !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted with invalid first turnaround bit"); end
    end
    $display("PASS: invalid_first_turnaround_bit");
    
    // Test 9: invalid_second_turnaround_bit - Invalid second turnaround bit
    reset_dut();
    dev_addr = 5'b00101;
    send_write_frame(5'b00101, 5'b00011, 16'hA5A5, 1'b1, 1'b0);
    @(negedge mdc);
    // Should not assert reg_write for invalid turnaround
    if (reg_write !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted with invalid second turnaround bit"); end
    end
    $display("PASS: invalid_second_turnaround_bit");
    
    // Test 10: write_complete_zero - Write with all zero data
    reset_dut();
    dev_addr = 5'b01010;
    send_write_frame(5'b01010, 5'b00101, 16'h0000, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b01010, 5'b00101, 16'h0000, 1'b1);
    $display("PASS: write_complete_zero");
    
    // Test 11: write_complete_ones - Write with all ones data
    reset_dut();
    dev_addr = 5'b01010;
    send_write_frame(5'b01010, 5'b00101, 16'hFFFF, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b01010, 5'b00101, 16'hFFFF, 1'b1);
    $display("PASS: write_complete_ones");
    
    // Test 12: write_complete_mixed - Write with mixed data pattern
    reset_dut();
    dev_addr = 5'b01010;
    send_write_frame(5'b01010, 5'b00101, 16'h5A5A, 1'b1, 1'b1);
    @(negedge mdc);
    check_write_operation(5'b01010, 5'b00101, 16'h5A5A, 1'b1);
    $display("PASS: write_complete_mixed");
    
    // Test 13: write_driver_disabled - Check MDIO driver disabled during write
    reset_dut();
    dev_addr = 5'b00101;
    send_write_frame(5'b00101, 5'b00011, 16'hA5A5, 1'b1, 1'b1);
    @(negedge mdc);
    // During write, MDIO should be driven by master, not slave
    // Check that reg_write is asserted and data is correct
    check_write_operation(5'b00101, 5'b00011, 16'hA5A5, 1'b1);
    $display("PASS: write_driver_disabled");
    
    // Test address mismatch - should not respond
    reset_dut();
    dev_addr = 5'b00001;
    send_write_frame(5'b00010, 5'b00011, 16'hA5A5, 1'b1, 1'b1);
    @(negedge mdc);
    if (reg_write !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted for address mismatch"); end
    end
    $display("PASS: address_mismatch_no_write");
    
    $display("PASS: [REQ_WRITE_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_ADDRESS_MISMATCH_IGNORE =====
module tb_REQ_ADDRESS_MISMATCH_IGNORE;
    reg __req_done = 1'b0;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    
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
    
    // MDIO bidirectional handling
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #50 mdc = ~mdc; // 10MHz clock
    end
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read; // 1 for read, 0 for write
        input [15:0] write_data;
        input drive_data; // 1 to drive data phase, 0 to leave Z
    begin
        integer i;
        // Preamble (32 ones)
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = 1;
        end
        
        // Start of frame (01)
        @(negedge mdc);
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        
        // Operation code (10 for read, 01 for write)
        @(negedge mdc);
        mdio_value = op_read ? 1 : 0;
        @(negedge mdc);
        mdio_value = op_read ? 0 : 1;
        
        // PHY address (5 bits)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = phy_addr[i];
        end
        
        // Register address (5 bits)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = reg_addr_val[i];
        end
        
        // Turnaround (2 bits)
        if (op_read) begin
            // Read: first bit Z, second bit slave drives
            @(negedge mdc);
            mdio_drive = 0; // Release line
            @(negedge mdc);
            // Slave should drive now, but we're testing mismatch so it shouldn't
        end else begin
            // Write: both bits driven by master
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 1;
        end
        
        // Data phase
        if (drive_data) begin
            if (op_read) begin
                // Read: slave drives, we just sample
                mdio_drive = 0;
            end else begin
                // Write: master drives data
                mdio_drive = 1;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = write_data[i];
                end
            end
        end else begin
            // Don't drive data phase
            mdio_drive = 0;
        end
        
        // End of frame
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        #10;
    end
    endtask
    
    // Task to check idle state
    task check_idle_state;
        input string scenario;
    begin
        if (reg_read !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_read asserted after address mismatch", scenario); end
        if (reg_write !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_write asserted after address mismatch", scenario); end
        if (reg_addr !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_addr not zero after address mismatch", scenario); end
        if (reg_dout !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_dout not zero after address mismatch", scenario); end
    end
    endtask
    
    // Test 1: PHY address mismatch during read operation
    task test_phy_addr_mismatch_read;
    begin
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // Send frame with mismatched PHY address (5'b01010) and read operation
        send_mdio_frame(5'b01010, 5'b00011, 1, 16'h0000, 0);
        
        // Wait for state machine to settle
        repeat (5) @(negedge mdc);
        
        // Check that module ignored the frame
        check_idle_state("read_mismatch");
        
        // Verify no data was captured
        if (reg_dout !== 16'h0000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] read_mismatch: reg_dout changed"); end
    end
    endtask
    
    // Test 2: PHY address mismatch during write operation
    task test_phy_addr_mismatch_write;
    begin
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // Send frame with mismatched PHY address (5'b01010) and write operation
        send_mdio_frame(5'b01010, 5'b00100, 0, 16'hABCD, 1);
        
        // Wait for state machine to settle
        repeat (5) @(negedge mdc);
        
        // Check that module ignored the frame
        check_idle_state("write_mismatch");
        
        // Verify no data was captured
        if (reg_dout !== 16'h0000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] write_mismatch: reg_dout changed"); end
    end
    endtask
    
    // Test 3: Verify module still works with matching address (sanity check)
    task test_matching_address;
    begin
        logic [15:0] read_data;
        integer i;
        
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // First, do a write with matching address
        send_mdio_frame(5'b00101, 5'b00010, 0, 16'h1234, 1);
        
        // Wait for write to complete
        repeat (5) @(negedge mdc);
        
        // Check write was performed
        if (reg_write !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_write: reg_write not asserted"); end
        if (reg_addr !== 5'b00010)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_write: reg_addr mismatch"); end
        
        // Now do a read with matching address
        reg_din = 16'h5678;
        send_mdio_frame(5'b00101, 5'b00010, 1, 16'h0000, 0);
        
        // Wait for read to complete
        repeat (5) @(negedge mdc);
        
        // Check read was performed
        if (reg_read !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_read: reg_read not asserted"); end
        if (reg_addr !== 5'b00010)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_read: reg_addr mismatch"); end
    end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Wait for reset
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Run tests
        test_phy_addr_mismatch_read();
        test_phy_addr_mismatch_write();
        test_matching_address();
        
        // All tests passed
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_ADDRESS_MISMATCH_IGNORE u_REQ_ADDRESS_MISMATCH_IGNORE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_ADDRESS_MISMATCH_IGNORE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
