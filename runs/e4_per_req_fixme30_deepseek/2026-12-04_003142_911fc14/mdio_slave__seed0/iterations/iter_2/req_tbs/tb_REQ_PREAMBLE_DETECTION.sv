`timescale 1ns/1ps

module tb_REQ_PREAMBLE_DETECTION;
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
  
  // Bidirectional control
  assign mdio = mdio_drive ? mdio_value : 1'bz;
  
  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
  end
  
  // Task to send one bit
  task send_bit(input bit value);
    begin
      @(negedge mdc);
      mdio_drive = 1;
      mdio_value = value;
      @(posedge mdc);
    end
  endtask
  
  // Task to send preamble (32 ones)
  task send_preamble;
    begin
      repeat(32) send_bit(1'b1);
    end
  endtask
  
  // Task to send start of frame (01)
  task send_start;
    begin
      send_bit(1'b0);
      send_bit(1'b1);
    end
  endtask
  
  // Task to send opcode
  task send_opcode(input [1:0] opcode);
    begin
      send_bit(opcode[1]);
      send_bit(opcode[0]);
    end
  endtask
  
  // Task to send address
  task send_address(input [4:0] addr);
    begin
      for (int i = 4; i >= 0; i--) send_bit(addr[i]);
    end
  endtask
  
  // Task to send register address
  task send_reg_addr(input [4:0] addr);
    begin
      for (int i = 4; i >= 0; i--) send_bit(addr[i]);
    end
  endtask
  
  // Task to send data
  task send_data(input [15:0] data);
    begin
      for (int i = 15; i >= 0; i--) send_bit(data[i]);
    end
  endtask
  
  // Task to release MDIO
  task release_mdio;
    begin
      @(negedge mdc);
      mdio_drive = 0;
    end
  endtask
  
  // Task to check no response (MDIO stays high)
  task check_no_response;
    begin
      // Sample after a few clocks
      repeat(4) @(posedge mdc);
      if (mdio !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] MDIO should be high (no response)");
      end
    end
  endtask
  
  // Task to check read operation after full frame
  task check_read_after_frame;
    begin
      // Wait for frame completion and state machine update
      @(negedge mdc);
      @(negedge mdc);
      if (reg_read !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read not asserted after valid read frame");
      end
      if (reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_write should be 0 for read operation");
      end
    end
  endtask
  
  // Task to check write operation after full frame
  task check_write_after_frame;
    begin
      // Wait for frame completion and state machine update
      @(negedge mdc);
      @(negedge mdc);
      if (reg_write !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_write not asserted after valid write frame");
      end
      if (reg_read !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read should be 0 for write operation");
      end
    end
  endtask
  
  // Task to check no operation after invalid frame
  task check_no_operation_after_frame;
    begin
      // Wait for frame completion and state machine update
      @(negedge mdc);
      @(negedge mdc);
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Unexpected operation for invalid frame");
      end
    end
  endtask
  
  // Task to reset DUT between tests
  task reset_dut;
    begin
      @(negedge mdc);
      reset = 1;
      @(negedge mdc);
      @(negedge mdc);
      reset = 0;
      @(negedge mdc);
    end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize
    reset = 1;
    mdio_drive = 0;
    mdio_value = 0;
    dev_addr = 5'b00001;
    reg_din = 16'h0000;
    
    // Initial reset
    @(negedge mdc);
    @(negedge mdc);
    reset = 0;
    @(negedge mdc);
    
    // Test 1: preamble_start - Complete valid read frame
    $display("Test: preamble_start");
    send_preamble();
    send_start();
    send_opcode(2'b10); // Read
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    release_mdio(); // Release for read data phase
    send_data(16'h0000); // DUT drives data
    check_read_after_frame();
    reset_dut();
    
    // Test 2: preamble_ones - Verify 32 ones are required
    $display("Test: preamble_ones");
    // Send only 31 ones then start
    repeat(31) send_bit(1'b1);
    send_start();
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 3: start_bit_zero - First start bit must be 0
    $display("Test: start_bit_zero");
    send_preamble();
    send_bit(1'b1); // Wrong first start bit
    send_bit(1'b1);
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 4: start_bit_one - Second start bit must be 1
    $display("Test: start_bit_one");
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b0); // Wrong second start bit
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 5: opcode_first_bit - Valid read opcode (10)
    $display("Test: opcode_first_bit");
    send_preamble();
    send_start();
    send_bit(1'b1); // First opcode bit
    send_bit(1'b0); // Second opcode bit
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    release_mdio();
    send_data(16'h0000);
    check_read_after_frame();
    reset_dut();
    
    // Test 6: opcode_second_bit - Valid read opcode (10)
    $display("Test: opcode_second_bit");
    send_preamble();
    send_start();
    send_bit(1'b0); // First opcode bit
    send_bit(1'b1); // Second opcode bit
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    release_mdio();
    send_data(16'h0000);
    check_read_after_frame();
    reset_dut();
    
    // Test 7: preamble_complete - Full valid read frame
    $display("Test: preamble_complete");
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    release_mdio();
    send_data(16'h0000);
    check_read_after_frame();
    reset_dut();
    
    // Test 8: interrupted_preamble - Preamble interrupted by 0
    $display("Test: interrupted_preamble");
    send_preamble();
    send_bit(1'b0); // Interrupt preamble
    send_bit(1'b1);
    send_bit(1'b1);
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 9: invalid_second_start_bit - Second start bit must be 1
    $display("Test: invalid_second_start_bit");
    send_preamble();
    send_bit(1'b0);
    send_bit(1'b0);
    send_opcode(2'b10);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 10: write_opcode_first_bit - Valid write opcode (01)
    $display("Test: write_opcode_first_bit");
    send_preamble();
    send_start();
    send_bit(1'b0); // First opcode bit
    send_bit(1'b1); // Second opcode bit
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_write_after_frame();
    reset_dut();
    
    // Test 11: write_opcode_second_bit - Valid write opcode (01)
    $display("Test: write_opcode_second_bit");
    send_preamble();
    send_start();
    send_bit(1'b0);
    send_bit(1'b1);
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_write_after_frame();
    reset_dut();
    
    // Test 12: invalid_read_opcode - Invalid opcode (11)
    $display("Test: invalid_read_opcode");
    send_preamble();
    send_start();
    send_opcode(2'b11); // Invalid opcode
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // Test 13: invalid_write_opcode - Invalid opcode (00)
    $display("Test: invalid_write_opcode");
    send_preamble();
    send_start();
    send_opcode(2'b00); // Invalid opcode
    send_address(5'b00001);
    send_reg_addr(5'b00000);
    send_data(16'h0000);
    check_no_operation_after_frame();
    reset_dut();
    
    // All tests passed
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end
  
endmodule
