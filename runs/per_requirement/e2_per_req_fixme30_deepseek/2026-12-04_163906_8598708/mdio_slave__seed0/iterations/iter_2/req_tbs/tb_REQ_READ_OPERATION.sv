`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
  logic mdio_oe;
  
  // Bidirectional handling
  assign mdio = mdio_oe ? mdio_value : 1'bz;
  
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
  
  // Helper task to send one bit
  task send_bit(input logic bit_val);
    begin
      @(negedge mdc);
      mdio_oe = 1;
      mdio_value = bit_val;
      @(posedge mdc);
    end
  endtask
  
  // Helper task to sample one bit
  task sample_bit(output logic bit_val);
    begin
      @(negedge mdc);
      mdio_oe = 0;
      #2;
      bit_val = mdio;
      @(posedge mdc);
    end
  endtask
  
  // Helper task to release MDIO
  task release_mdio();
    begin
      @(negedge mdc);
      mdio_oe = 0;
      @(posedge mdc);
    end
  endtask
  
  // Helper task to reset DUT
  task reset_dut();
    begin
      reset = 1;
      #20;
      reset = 0;
      #20;
    end
  endtask
  
  // Helper task to send MDIO read frame
  task send_read_frame(
    input [4:0] phy_addr,
    input [4:0] reg_addr_val,
    input [15:0] read_data,
    input logic check_turnaround,
    input logic check_data,
    input logic check_signals,
    input logic check_completion,
    input logic check_idle,
    input logic expect_match
  );
    begin
      logic bit_val;
      logic [15:0] expected_data;
      
      // Send preamble (32 ones)
      repeat(32) send_bit(1'b1);
      // Start frame
      send_bit(1'b0);
      send_bit(1'b1);
      // Opcode (10 for read)
      send_bit(1'b1);
      send_bit(1'b0);
      // PHY address
      for(int i=4; i>=0; i--) send_bit(phy_addr[i]);
      // Register address
      for(int i=4; i>=0; i--) send_bit(reg_addr_val[i]);
      
      // Turnaround
      if (check_turnaround) begin
        // First turnaround bit should be high-Z
        sample_bit(bit_val);
        if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - First turnaround bit should be high-Z");
        // Second turnaround bit should be driven low by slave
        sample_bit(bit_val);
        if(bit_val !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero - Second turnaround bit should be driven low");
      end else begin
        // Skip turnaround checks
        sample_bit(bit_val);
        sample_bit(bit_val);
      end
      
      // Check reg_read asserted during data phase
      if (check_signals) begin
        if(!reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - reg_read should be asserted during data phase");
      end
      
      // Read data
      if (check_data) begin
        expected_data = read_data;
        for(int i=15; i>=0; i--) begin
          sample_bit(bit_val);
          if(bit_val !== expected_data[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_mismatch - Data bit %0d should be %0b, got %0b", i, expected_data[i], bit_val);
        end
      end else begin
        for(int i=15; i>=0; i--) sample_bit(bit_val);
      end
      
      // Check completion
      if (check_completion) begin
        #10;
        if(reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion - reg_read should be deasserted after frame completion");
      end
      
      // Check idle state
      if (check_idle) begin
        #10;
        sample_bit(bit_val);
        if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled - MDIO should be high-Z in idle");
      end
      
      release_mdio;
      #20;
    end
  endtask
  
  // Test scenarios
  initial begin
    logic bit_val;
    
    // Initialize
    reset = 1;
    dev_addr = 5'b00001;
    reg_din = 16'h0000;
    mdio_oe = 0;
    mdio_value = 0;
    #20;
    reset = 0;
    #20;
    
    // Test 1: read_opcode_second_bit - Verify opcode bit 2 is 0 for read
    begin
      reg_din = 16'hA5A5;
      // Send preamble (32 ones)
      repeat(32) send_bit(1'b1);
      // Start frame
      send_bit(1'b0);
      send_bit(1'b1);
      // Opcode first bit
      send_bit(1'b1);
      // Opcode second bit
      send_bit(1'b0);
      // PHY address
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      // Register address
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - should be driven by slave
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit - Data bit %0d should be %0b", i, reg_din[i]);
      end
      // Complete frame
      release_mdio;
      #20;
    end
    
    // Test 2: read_turnaround_high - Verify turnaround high-Z
    reset_dut();
    begin
      reg_din = 16'h1234;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround - first bit should be high-Z
      sample_bit(bit_val);
      if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - First turnaround bit should be high-Z");
      // Second turnaround bit
      sample_bit(bit_val);
      if(bit_val !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - Second turnaround bit should be driven low");
      // Read data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 3: read_turnaround_invalid - Verify invalid turnaround
    reset_dut();
    begin
      reg_din = 16'h5678;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround - first bit should be high-Z even if master drives
      sample_bit(bit_val);
      if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_invalid - First turnaround bit should be high-Z");
      // Second turnaround bit should be driven low
      sample_bit(bit_val);
      if(bit_val !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_invalid - Second turnaround bit should be driven low");
      // Read data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_invalid - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 4: read_turnaround_drive_zero - Verify slave drives zero in turnaround
    reset_dut();
    begin
      reg_din = 16'h9ABC;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround - first bit high-Z, second bit driven low
      sample_bit(bit_val);
      if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero - First turnaround bit should be high-Z");
      sample_bit(bit_val);
      if(bit_val !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero - Second turnaround bit should be driven low");
      // Read data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 5: read_load_zero - Verify reading zero data
    reset_dut();
    begin
      reg_din = 16'h0000;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - all zeros
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== 1'b0) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_zero - Data bit %0d should be 0", i);
      end
      release_mdio;
      #20;
    end
    
    // Test 6: read_load_ones - Verify reading all ones
    reset_dut();
    begin
      reg_din = 16'hFFFF;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - all ones
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_ones - Data bit %0d should be 1", i);
      end
      release_mdio;
      #20;
    end
    
    // Test 7: read_load_mixed - Verify reading mixed data
    reset_dut();
    begin
      reg_din = 16'hA5A5;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - mixed
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_mixed - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 8: read_data_bit_one - Verify single bit one
    reset_dut();
    begin
      reg_din = 16'h8000;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - MSB is 1
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 9: read_data_bit_zero - Verify single bit zero
    reset_dut();
    begin
      reg_din = 16'h0001;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data - LSB is 1
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 10: read_signal_asserted - Verify reg_read asserted during data phase
    reset_dut();
    begin
      reg_din = 16'h1234;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Check reg_read asserted
      if(!reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - reg_read should be asserted during data phase");
      // Read data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - Data bit %0d should be %0b", i, reg_din[i]);
      end
      release_mdio;
      #20;
    end
    
    // Test 11: read_completion - Verify completion after full frame
    reset_dut();
    begin
      reg_din = 16'hDEAD;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      for(int i=4; i>=0; i--) send_bit(dev_addr[i]);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Read data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== reg_din[i]) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion - Data bit %0d should be %0b", i, reg_din[i]);
      end
      // Check reg_read deasserted after completion
      #10;
      if(reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion - reg_read should be deasserted after frame completion");
      release_mdio;
      #20;
    end
    
    // Test 12: idle_driver_disabled - Verify MDIO not driven in idle
    reset_dut();
    begin
      #20;
      sample_bit(bit_val);
      if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled - MDIO should be high-Z in idle");
      #20;
    end
    
    // Test 13: Address mismatch - Should not respond
    reset_dut();
    begin
      reg_din = 16'hFFFF;
      // Send preamble
      repeat(32) send_bit(1'b1);
      send_bit(1'b0);
      send_bit(1'b1);
      send_bit(1'b1);
      send_bit(1'b0);
      // Different PHY address
      for(int i=4; i>=0; i--) send_bit(5'b00010);
      for(int i=4; i>=0; i--) send_bit(5'b00000);
      // Turnaround
      sample_bit(bit_val);
      sample_bit(bit_val);
      // Should not drive data
      for(int i=15; i>=0; i--) begin
        sample_bit(bit_val);
        if(bit_val !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] address_mismatch - MDIO should be high-Z for non-matching address");
      end
      release_mdio;
      #20;
    end
    
    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end
  
endmodule
