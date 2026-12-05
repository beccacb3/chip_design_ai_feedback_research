`timescale 1ns/1ps

module tb_REQ_REG_ADDRESS_CAPTURE;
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
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch: expected %0d, got %0d", expected_reg_addr, reg_addr);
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
          $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Read data bit %0d mismatch", i);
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

    // Wait for DUT to process the complete frame
    @(negedge mdc);
    @(negedge mdc);
    @(negedge mdc);
    @(negedge mdc);

    // Check control signals after frame processing
    @(posedge mdc);
    #1;
    if (expect_match) begin
      if (expect_read && !reg_read)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read not asserted for read operation");
      if (expect_write && !reg_write)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted for write operation");
      if (expect_read && reg_write)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write asserted for read operation");
      if (expect_write && reg_read)
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted for write operation");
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
    $finish;
  end

endmodule
