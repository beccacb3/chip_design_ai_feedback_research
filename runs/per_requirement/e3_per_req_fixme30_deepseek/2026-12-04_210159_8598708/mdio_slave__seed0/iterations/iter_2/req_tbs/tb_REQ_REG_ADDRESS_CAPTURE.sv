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
  
  // Task to send MDIO frame
  task send_mdio_frame(
    input [4:0] phy_addr,
    input [4:0] reg_addr_val,
    input [1:0] op,
    input [15:0] write_data,
    input logic drive_data,
    input logic [15:0] read_data,
    input logic check_read
  );
  begin
    // Preamble (32 ones)
    for (int i = 0; i < 32; i++) begin
      @(negedge mdc);
      mdio_drive = 1;
      mdio_value = 1;
    end
    
    // Start of frame (01)
    @(negedge mdc);
    mdio_value = 0;
    @(negedge mdc);
    mdio_value = 1;
    
    // Operation code (2 bits)
    @(negedge mdc);
    mdio_value = op[1];
    @(negedge mdc);
    mdio_value = op[0];
    
    // Physical address (5 bits)
    for (int i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_value = phy_addr[i];
    end
    
    // Register address (5 bits)
    for (int i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_value = reg_addr_val[i];
    end
    
    // Turnaround (2 bits)
    if (op == 2'b01) begin // Read
      @(negedge mdc);
      mdio_drive = 0; // Release line
      @(negedge mdc);
      mdio_drive = 0;
    end else begin // Write
      @(negedge mdc);
      mdio_value = 0;
      @(negedge mdc);
      mdio_value = 0;
    end
    
    // Data phase
    if (op == 2'b01) begin // Read
      if (check_read) begin
        for (int i = 15; i >= 0; i--) begin
          @(negedge mdc);
          mdio_drive = 1;
          mdio_value = read_data[i];
        end
      end else begin
        for (int i = 15; i >= 0; i--) begin
          @(negedge mdc);
          mdio_drive = 0;
        end
      end
    end else begin // Write
      for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = write_data[i];
      end
    end
    
    // End of frame
    @(negedge mdc);
    mdio_drive = 0;
    #20;
  end
  endtask
  
  // Task to reset DUT
  task reset_dut();
  begin
    reset = 1;
    mdio_drive = 0;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    repeat (2) @(negedge mdc);
    reset = 0;
    @(negedge mdc);
  end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize
    reset = 0;
    mdio_drive = 0;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    
    // Test 1: reg_addr_shift - Basic register address shifting
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b01010, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b01010) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift: Expected 01010, got %05b", reg_addr);
    
    // Test 2: reg_addr_shift_zero - Register address of all zeros
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero: Expected 00000, got %05b", reg_addr);
    
    // Test 3: reg_addr_capture_start - Capture starts after physical address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b11111, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b11111) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start: Expected 11111, got %05b", reg_addr);
    
    // Test 4: write_reg_addr_capture_start - Write operation register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00110, 2'b01, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00110) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start: Expected 00110, got %05b", reg_addr);
    
    // Test 5: read_register_minimum - Read with minimum register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h1234;
    send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 1, 16'h1234, 1);
    #10;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum: Expected 00000, got %05b", reg_addr);
    
    // Test 6: read_register_intermediate - Read with intermediate register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h5678;
    send_mdio_frame(5'b10101, 5'b01010, 2'b10, 16'h0000, 1, 16'h5678, 1);
    #10;
    if (reg_addr !== 5'b01010) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate: Expected 01010, got %05b", reg_addr);
    
    // Test 7: read_register_maximum - Read with maximum register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h9ABC;
    send_mdio_frame(5'b10101, 5'b11111, 2'b10, 16'h0000, 1, 16'h9ABC, 1);
    #10;
    if (reg_addr !== 5'b11111) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum: Expected 11111, got %05b", reg_addr);
    
    // Test 8: write_register_minimum - Write with minimum register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00000, 2'b01, 16'hABCD, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00000) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_minimum: Expected 00000, got %05b", reg_addr);
    
    // Test 9: write_register_intermediate - Write with intermediate register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b01101, 2'b01, 16'h1234, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b01101) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate: Expected 01101, got %05b", reg_addr);
    
    // Test 10: write_register_maximum - Write with maximum register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b11111, 2'b01, 16'hFFFF, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b11111) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_maximum: Expected 11111, got %05b", reg_addr);
    
    // All tests passed
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    $finish;
  end
  
  // Monitor for unexpected failures
  initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Testbench timeout");
  end

endmodule
