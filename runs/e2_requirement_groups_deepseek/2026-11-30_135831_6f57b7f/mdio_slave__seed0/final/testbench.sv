`timescale 1ns/1ps

module tb_mdio_slave;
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
  
  // Shared read data variable
  logic [15:0] read_data;
  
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
  
  // Task: reset DUT
  task do_reset();
    begin
      reset = 1;
      mdio_drive = 0;
      @(negedge mdc);
      reset = 0;
      @(negedge mdc);
      @(negedge mdc); // Extra cycle for state machine to settle
    end
  endtask
  
  // Task: send MDIO bit
  task send_bit(input bit bit_val);
    begin
      mdio_drive = 1;
      mdio_value = bit_val;
      @(negedge mdc);
    end
  endtask
  
  // Task: release MDIO
  task release_mdio();
    begin
      mdio_drive = 0;
      @(negedge mdc);
    end
  endtask
  
  // Task: send preamble
  task send_preamble();
    begin
      repeat(32) send_bit(1);
      send_bit(0);
      send_bit(1);
    end
  endtask
  
  // Task: send address and opcode
  task send_addr_op(input [4:0] phy_addr, input [4:0] reg_addr_val, input [1:0] opcode);
    begin
      for (int i = 4; i >= 0; i--) send_bit(phy_addr[i]);
      for (int i = 4; i >= 0; i--) send_bit(reg_addr_val[i]);
      send_bit(opcode[1]);
      send_bit(opcode[0]);
    end
  endtask
  
  // Task: send write data
  task send_write_data(input [15:0] data);
    begin
      for (int i = 15; i >= 0; i--) send_bit(data[i]);
    end
  endtask
  
  // Task: read data from MDIO
  task read_data_from_mdio(output [15:0] data);
    begin
      data = 16'h0000;
      for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        data[i] = mdio;
      end
    end
  endtask
  
  // Task: wait for DUT to process frame
  task wait_for_processing(input int cycles = 2);
    begin
      repeat(cycles) @(negedge mdc);
    end
  endtask
  
  // Task: check reg_addr
  task check_reg_addr(input [4:0] expected, input string msg);
    begin
      if (reg_addr !== expected) begin
        $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: expected reg_addr=%0d, got %0d", msg, expected, reg_addr);
      end
    end
  endtask
  
  // Task: check reg_read
  task check_reg_read(input expected, input string msg);
    begin
      if (reg_read !== expected) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: expected reg_read=%0d, got %0d", msg, expected, reg_read);
      end
    end
  endtask
  
  // Task: check reg_write
  task check_reg_write(input expected, input string msg);
    begin
      if (reg_write !== expected) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: expected reg_write=%0d, got %0d", msg, expected, reg_write);
      end
    end
  endtask
  
  // Task: check reg_dout
  task check_reg_dout(input [15:0] expected, input string msg);
    begin
      if (reg_dout !== expected) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: expected reg_dout=%0h, got %0h", msg, expected, reg_dout);
      end
    end
  endtask
  
  // Task: check mdio high impedance
  task check_mdio_highz(input string msg);
    begin
      if (mdio !== 1'bz) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: MDIO not high-impedance", msg);
      end
    end
  endtask
  
  // Test: Reset behavior
  task test_reset();
    begin
      $display("Testing reset...");
      do_reset();
      check_mdio_highz("reset_active");
      check_reg_read(0, "reset_active");
      check_reg_write(0, "reset_active");
      check_reg_addr(5'b00000, "reset_active");
      
      // Reset with MDIO high
      mdio_drive = 1;
      mdio_value = 1;
      do_reset();
      check_mdio_highz("reset_active_mdio_high");
      
      // Reset with MDIO low
      mdio_value = 0;
      do_reset();
      check_mdio_highz("reset_active_mdio_low");
      mdio_drive = 0;
    end
  endtask
  
  // Test: Preamble detection
  task test_preamble();
    begin
      $display("Testing preamble detection...");
      do_reset();
      
      // Test interrupted preamble (should not proceed)
      repeat(10) send_bit(1);
      send_bit(0); // Interrupt preamble
      send_bit(1);
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(0, "interrupted_preamble");
      
      // Reset and test complete preamble
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "preamble_complete");
      
      // Test invalid start bit (second bit should be 1)
      do_reset();
      repeat(32) send_bit(1);
      send_bit(0);
      send_bit(0); // Invalid second start bit
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(0, "invalid_second_start_bit");
      
      // Test invalid opcode
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b00);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(0, "invalid_read_opcode");
      check_reg_write(0, "invalid_read_opcode");
    end
  endtask
  
  // Test: PHY address capture
  task test_phy_addr();
    begin
      $display("Testing PHY address capture...");
      do_reset();
      
      // Test address match for read
      dev_addr = 5'b10101;
      send_preamble();
      send_addr_op(5'b10101, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "read_address_match");
      
      // Test address mismatch for read
      do_reset();
      send_preamble();
      send_addr_op(5'b01010, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(0, "read_address_mismatch");
      check_reg_write(0, "read_address_mismatch");
      
      // Test address match for write
      do_reset();
      send_preamble();
      send_addr_op(5'b10101, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h1234);
      wait_for_processing(3);
      check_reg_write(1, "write_address_match");
      check_reg_dout(16'h1234, "write_address_match");
      
      // Test address mismatch for write
      do_reset();
      send_preamble();
      send_addr_op(5'b01010, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h5678);
      wait_for_processing(3);
      check_reg_write(0, "write_address_mismatch");
      check_reg_dout(16'h0000, "write_address_mismatch");
    end
  endtask
  
  // Test: Register address capture
  task test_reg_addr();
    begin
      $display("Testing register address capture...");
      do_reset();
      dev_addr = 5'b00000;
      
      // Test minimum register address
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_addr(5'b00000, "read_register_minimum");
      
      // Test intermediate register address
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b01101, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_addr(5'b01101, "read_register_intermediate");
      
      // Test maximum register address
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b11111, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_addr(5'b11111, "read_register_maximum");
      
      // Test write register address
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b01010, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h0000);
      wait_for_processing(3);
      check_reg_addr(5'b01010, "write_register_intermediate");
    end
  endtask
  
  // Test: Read operation
  task test_read_op();
    begin
      $display("Testing read operation...");
      do_reset();
      dev_addr = 5'b00000;
      
      // Test read with all zeros
      reg_din = 16'h0000;
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "read_load_zero");
      
      // Read data
      release_mdio();
      read_data_from_mdio(read_data);
      if (read_data !== 16'h0000) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_zero: expected 0000, got %0h", read_data);
      end
      
      // Test read with all ones
      do_reset();
      reg_din = 16'hFFFF;
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "read_load_ones");
      
      release_mdio();
      read_data_from_mdio(read_data);
      if (read_data !== 16'hFFFF) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_ones: expected FFFF, got %0h", read_data);
      end
      
      // Test read with mixed data
      do_reset();
      reg_din = 16'hA5A5;
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "read_load_mixed");
      
      release_mdio();
      read_data_from_mdio(read_data);
      if (read_data !== 16'hA5A5) begin
        $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_mixed: expected A5A5, got %0h", read_data);
      end
      
      // Test completion - after read, reg_read should deassert
      wait_for_processing(3);
      check_reg_read(0, "read_completion");
    end
  endtask
  
  // Test: Write operation
  task test_write_op();
    begin
      $display("Testing write operation...");
      do_reset();
      dev_addr = 5'b00000;
      
      // Test write with all zeros
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h0000);
      wait_for_processing(3);
      check_reg_write(1, "write_complete_zero");
      check_reg_dout(16'h0000, "write_complete_zero");
      
      // Test write with all ones
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'hFFFF);
      wait_for_processing(3);
      check_reg_write(1, "write_complete_ones");
      check_reg_dout(16'hFFFF, "write_complete_ones");
      
      // Test write with mixed data
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h5A5A);
      wait_for_processing(3);
      check_reg_write(1, "write_complete_mixed");
      check_reg_dout(16'h5A5A, "write_complete_mixed");
      
      // Test invalid turnaround bits
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(1); // Invalid first turnaround
      send_bit(0); // Turnaround
      send_write_data(16'h1234);
      wait_for_processing(3);
      check_reg_write(0, "invalid_first_turnaround_bit");
      
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(1); // Invalid second turnaround
      send_write_data(16'h1234);
      wait_for_processing(3);
      check_reg_write(0, "invalid_second_turnaround_bit");
    end
  endtask
  
  // Test: Frame counter
  task test_frame_counter();
    begin
      $display("Testing frame counter...");
      do_reset();
      dev_addr = 5'b00000;
      
      // Test counter with complete read frame
      reg_din = 16'h1234;
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b10);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      wait_for_processing(3);
      check_reg_read(1, "read_data_terminal_count");
      
      // Complete the read
      release_mdio();
      read_data_from_mdio(read_data);
      
      // After frame complete, should be back to idle
      wait_for_processing(3);
      check_reg_read(0, "read_completion");
      
      // Test counter with write frame
      do_reset();
      send_preamble();
      send_addr_op(5'b00000, 5'b00000, 2'b01);
      send_bit(0); // Turnaround
      send_bit(0); // Turnaround
      send_write_data(16'hABCD);
      wait_for_processing(3);
      check_reg_write(1, "write_data_terminal_count");
      check_reg_dout(16'hABCD, "write_data_terminal_count");
      
      // After write, should return to idle
      wait_for_processing(3);
      check_reg_write(0, "write_completion");
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize
    reset = 0;
    mdio_drive = 0;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    
    // Run all tests
    test_reset();
    test_preamble();
    test_phy_addr();
    test_reg_addr();
    test_read_op();
    test_write_op();
    test_frame_counter();
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
endmodule
