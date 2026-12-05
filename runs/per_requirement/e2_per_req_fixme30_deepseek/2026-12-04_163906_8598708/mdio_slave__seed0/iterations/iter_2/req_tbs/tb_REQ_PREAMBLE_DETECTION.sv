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
  
  // MDIO bidirectional handling with pull-up (MDIO is open-drain)
  pullup(mdio);
  assign mdio = mdio_drive ? mdio_value : 1'bz;
  
  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
  end
  
  // Task to send one MDIO bit
  task send_bit(input bit value);
    begin
      @(negedge mdc);
      mdio_drive = 1;
      mdio_value = value;
      @(posedge mdc);
      #1;
    end
  endtask
  
  // Task to send preamble (32 ones)
  task send_preamble;
    begin
      repeat(32) send_bit(1);
    end
  endtask
  
  // Task to send start of frame (01)
  task send_start;
    begin
      send_bit(0);
      send_bit(1);
    end
  endtask
  
  // Task to send opcode
  task send_opcode(input bit [1:0] opcode);
    begin
      send_bit(opcode[1]);
      send_bit(opcode[0]);
    end
  endtask
  
  // Task to send PHY address
  task send_phy_addr(input bit [4:0] addr);
    begin
      for (int i = 4; i >= 0; i--) send_bit(addr[i]);
    end
  endtask
  
  // Task to send register address
  task send_reg_addr(input bit [4:0] addr);
    begin
      for (int i = 4; i >= 0; i--) send_bit(addr[i]);
    end
  endtask
  
  // Task to send turnaround (2 bits)
  task send_turnaround(input bit [1:0] ta);
    begin
      send_bit(ta[1]);
      send_bit(ta[0]);
    end
  endtask
  
  // Task to send data
  task send_data(input bit [15:0] data);
    begin
      for (int i = 15; i >= 0; i--) send_bit(data[i]);
    end
  endtask
  
  // Task to release MDIO
  task release_mdio;
    begin
      @(negedge mdc);
      mdio_drive = 0;
      #1;
    end
  endtask
  
  // Task to wait for DUT to settle after frame
  task wait_for_settle;
    begin
      repeat(4) @(posedge mdc);
      #1;
    end
  endtask
  
  // Task to reset DUT
  task reset_dut;
    begin
      reset = 1;
      mdio_drive = 0;
      dev_addr = 5'b00001;
      reg_din = 16'h0000;
      repeat(2) @(negedge mdc);
      reset = 0;
      @(negedge mdc);
    end
  endtask
  
  // Test: preamble_start - Verify module starts with preamble detection
  task test_preamble_start;
    begin
      reset_dut();
      // Send incomplete preamble (only 31 ones)
      repeat(31) send_bit(1);
      // Check that module hasn't proceeded to address phase
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module proceeded before complete preamble");
      end
      // Complete the preamble
      send_bit(1);
      send_start();
      send_opcode(2'b10); // Read opcode
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00000);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
    end
  endtask
  
  // Test: preamble_ones - Verify all 32 ones are required
  task test_preamble_ones;
    begin
      reset_dut();
      // Send 32 ones
      send_preamble();
      // Send start pattern
      send_start();
      // Send read opcode
      send_opcode(2'b10);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00001);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Verify read operation was initiated
      if (reg_read !== 1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read operation not initiated after valid preamble");
      end
    end
  endtask
  
  // Test: start_bit_zero - Verify first start bit is 0
  task test_start_bit_zero;
    begin
      reset_dut();
      send_preamble();
      // Send invalid start (1 instead of 0)
      send_bit(1);
      send_bit(1);
      send_opcode(2'b10);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00010);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Module should not have initiated operation
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid start bit (first bit should be 0)");
      end
    end
  endtask
  
  // Test: start_bit_one - Verify second start bit is 1
  task test_start_bit_one;
    begin
      reset_dut();
      send_preamble();
      // Send invalid start (0 then 0)
      send_bit(0);
      send_bit(0);
      send_opcode(2'b10);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00011);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Module should not have initiated operation
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid start bit (second bit should be 1)");
      end
    end
  endtask
  
  // Test: opcode_first_bit - Verify first opcode bit
  task test_opcode_first_bit;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Send invalid first opcode bit (0 for read, 1 for write)
      send_bit(0);
      send_bit(0);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00100);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Module should not have initiated operation
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid first opcode bit");
      end
    end
  endtask
  
  // Test: opcode_second_bit - Verify second opcode bit
  task test_opcode_second_bit;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Send invalid second opcode bit (1 for read, 0 for write)
      send_bit(1);
      send_bit(1);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00101);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Module should not have initiated operation
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid second opcode bit");
      end
    end
  endtask
  
  // Test: preamble_complete - Verify complete preamble leads to operation
  task test_preamble_complete;
    begin
      reset_dut();
      send_preamble();
      send_start();
      send_opcode(2'b10); // Read
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00110);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      if (reg_read !== 1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Complete preamble did not lead to read operation");
      end
    end
  endtask
  
  // Test: interrupted_preamble - Verify interruption resets detection
  task test_interrupted_preamble;
    begin
      reset_dut();
      // Send 20 ones, then a zero, then more ones
      repeat(20) send_bit(1);
      send_bit(0);
      repeat(20) send_bit(1);
      send_start();
      send_opcode(2'b10);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b00111);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      // Module should not have initiated operation (preamble was interrupted)
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted interrupted preamble");
      end
    end
  endtask
  
  // Test: invalid_second_start_bit - Verify invalid second start bit
  task test_invalid_second_start_bit;
    begin
      reset_dut();
      send_preamble();
      // Send 0 then 0 (invalid second start bit)
      send_bit(0);
      send_bit(0);
      send_opcode(2'b10);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b01000);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid second start bit");
      end
    end
  endtask
  
  // Test: write_opcode_first_bit - Verify write opcode first bit
  task test_write_opcode_first_bit;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Write opcode is 01
      send_bit(0);
      send_bit(1);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b01001);
      send_turnaround(2'b10);
      send_data(16'hA5A5);
      wait_for_settle();
      if (reg_write !== 1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write operation not initiated with valid opcode");
      end
    end
  endtask
  
  // Test: write_opcode_second_bit - Verify write opcode second bit
  task test_write_opcode_second_bit;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Write opcode is 01
      send_bit(0);
      send_bit(1);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b01010);
      send_turnaround(2'b10);
      send_data(16'h5A5A);
      wait_for_settle();
      if (reg_write !== 1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write operation not initiated with valid opcode");
      end
    end
  endtask
  
  // Test: invalid_read_opcode - Verify invalid read opcode
  task test_invalid_read_opcode;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Invalid read opcode (00)
      send_bit(0);
      send_bit(0);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b01011);
      send_turnaround(2'b00);
      release_mdio();
      wait_for_settle();
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid read opcode");
      end
    end
  endtask
  
  // Test: invalid_write_opcode - Verify invalid write opcode
  task test_invalid_write_opcode;
    begin
      reset_dut();
      send_preamble();
      send_start();
      // Invalid write opcode (11)
      send_bit(1);
      send_bit(1);
      send_phy_addr(dev_addr);
      send_reg_addr(5'b01100);
      send_turnaround(2'b10);
      send_data(16'h1234);
      wait_for_settle();
      if (reg_read !== 0 || reg_write !== 0) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module accepted invalid write opcode");
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    reset = 0;
    mdio_drive = 0;
    mdio_value = 0;
    dev_addr = 5'b00001;
    reg_din = 16'h0000;
    
    // Run all tests
    test_preamble_start();
    test_preamble_ones();
    test_start_bit_zero();
    test_start_bit_one();
    test_opcode_first_bit();
    test_opcode_second_bit();
    test_preamble_complete();
    test_interrupted_preamble();
    test_invalid_second_start_bit();
    test_write_opcode_first_bit();
    test_write_opcode_second_bit();
    test_invalid_read_opcode();
    test_invalid_write_opcode();
    
    // All tests passed
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Testbench timeout");
  end

endmodule
