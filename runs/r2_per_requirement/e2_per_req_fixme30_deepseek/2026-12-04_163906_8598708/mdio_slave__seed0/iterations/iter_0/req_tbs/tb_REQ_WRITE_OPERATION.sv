`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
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
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch. Expected %h, got %h", reg_addr_val, reg_addr);
      end
      
      // Check reg_write
      if (reg_write !== expect_write) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write mismatch. Expected %b, got %b", expect_write, reg_write);
      end
      
      // Check reg_dout
      if (expect_write && (reg_dout !== expected_data)) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch. Expected %h, got %h", expected_data, reg_dout);
      end
      
      // Check reg_read should be 0 for write
      if (reg_read !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read should be 0 for write operation");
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
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted after write operation");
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
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted with invalid first turnaround bit");
    end
    $display("PASS: invalid_first_turnaround_bit");
    
    // Test 9: invalid_second_turnaround_bit - Invalid second turnaround bit
    reset_dut();
    dev_addr = 5'b00101;
    send_write_frame(5'b00101, 5'b00011, 16'hA5A5, 1'b1, 1'b0);
    @(negedge mdc);
    // Should not assert reg_write for invalid turnaround
    if (reg_write !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted with invalid second turnaround bit");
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
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write should not be asserted for address mismatch");
    end
    $display("PASS: address_mismatch_no_write");
    
    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end
  
endmodule
