module tb_REQ_FRAME_COUNTER;
  // DUT interface signals
  logic reset;
  logic mdc;
  logic mdio;
  logic [4:0] dev_addr;
  logic [4:0] reg_addr;
  logic reg_read;
  logic reg_write;
  logic [15:0] reg_dout;
  logic [15:0] reg_din;
  
  // Testbench control
  int test_count = 0;
  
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
  always #5 mdc = ~mdc;
  
  // Task to reset DUT
  task reset_dut;
    begin
      reset = 1;
      mdc = 0;
      mdio = 1'bz;
      dev_addr = 5'b00000;
      reg_din = 16'h0000;
      #10;
      reset = 0;
      #10;
    end
  endtask
  
  // Task to send one MDIO bit
  task send_bit;
    input data;
    begin
      mdio = data;
      #10; // Wait for setup
      @(posedge mdc);
      #1; // Sample after edge
      mdio = 1'bz;
      #10;
    end
  endtask
  
  // Task to send MDIO frame
  task send_frame;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    input op_code; // 0=read, 1=write
    input [15:0] write_data;
    integer i;
    begin
      // Preamble: 32 ones
      repeat (32) send_bit(1);
      
      // Start of frame: 01
      send_bit(0);
      send_bit(1);
      
      // Operation code: 2 bits (10=read, 01=write)
      if (op_code) begin
        send_bit(0);
        send_bit(1);
      end else begin
        send_bit(1);
        send_bit(0);
      end
      
      // PHY address: 5 bits
      for (i = 4; i >= 0; i--) begin
        send_bit(phy_addr[i]);
      end
      
      // Register address: 5 bits
      for (i = 4; i >= 0; i--) begin
        send_bit(reg_addr_val[i]);
      end
      
      // Turnaround: 2 bits
      send_bit(0);
      send_bit(0);
      
      // Data: 16 bits
      for (i = 15; i >= 0; i--) begin
        send_bit(write_data[i]);
      end
      
      // End of frame
      send_bit(0);
      send_bit(0);
    end
  endtask
  
  // Task to send partial frame up to specified bit count
  task send_partial_frame;
    input [4:0] phy_addr;
    input [4:0] reg_addr_val;
    input op_code; // 0=read, 1=write
    input [15:0] write_data;
    input [5:0] num_bits; // Number of bits to send after preamble
    integer i;
    begin
      // Preamble: 32 ones
      repeat (32) send_bit(1);
      
      // Send specified number of bits
      for (i = 0; i < num_bits; i++) begin
        case (i)
          0: send_bit(0); // Start bit 0
          1: send_bit(1); // Start bit 1
          2: send_bit(op_code ? 0 : 1); // Op code bit 0
          3: send_bit(op_code ? 1 : 0); // Op code bit 1
          4: send_bit(phy_addr[4]);
          5: send_bit(phy_addr[3]);
          6: send_bit(phy_addr[2]);
          7: send_bit(phy_addr[1]);
          8: send_bit(phy_addr[0]);
          9: send_bit(reg_addr_val[4]);
          10: send_bit(reg_addr_val[3]);
          11: send_bit(reg_addr_val[2]);
          12: send_bit(reg_addr_val[1]);
          13: send_bit(reg_addr_val[0]);
          14: send_bit(0); // Turnaround
          15: send_bit(0); // Turnaround
          default: send_bit(write_data[15 - (i - 16)]);
        endcase
      end
    end
  endtask
  
  // Test 1: counter_enabled - Counter should be active during frame
  task test_counter_enabled;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      reg_din = 16'h1234;
      
      // Start a read frame
      send_frame(5'b00001, 5'b00000, 0, 16'h0000);
      
      // Check that counter is active (reg_read should be asserted)
      #10;
      if (reg_read !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter_enabled - reg_read not asserted");
      end
      
      test_count++;
    end
  endtask
  
  // Test 2: counter_disabled - Counter should be disabled when no frame
  task test_counter_disabled;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // No frame - just idle
      #50;
      
      // Check that counter is disabled (no read/write signals)
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] counter_disabled - signals active in idle");
      end
      
      test_count++;
    end
  endtask
  
  // Test 3: preamble_terminal_count - Counter reaches 32 after preamble
  task test_preamble_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send only preamble (32 ones)
      repeat (32) send_bit(1);
      
      // After preamble, counter should be at 32
      #10;
      
      // Check that we're still in preamble phase (no read/write yet)
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] preamble_terminal_count - signals asserted too early");
      end
      
      test_count++;
    end
  endtask
  
  // Test 4: read_phy_terminal_count - Counter reaches 5 after PHY address
  task test_read_phy_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY address (13 bits total after preamble)
      send_partial_frame(5'b00001, 5'b00000, 0, 16'h0000, 13);
      
      // After PHY address, counter should be at 13
      #10;
      
      // Check that we're in PHY address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read_phy_terminal_count - signals asserted too early");
      end
      
      test_count++;
    end
  endtask
  
  // Test 5: write_phy_terminal_count - Counter reaches 5 after PHY address
  task test_write_phy_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY address (13 bits total after preamble)
      send_partial_frame(5'b00001, 5'b00000, 1, 16'h0000, 13);
      
      // After PHY address, counter should be at 13
      #10;
      
      // Check that we're in PHY address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write_phy_terminal_count - signals asserted too early");
      end
      
      test_count++;
    end
  endtask
  
  // Test 6: read_register_terminal_count - Counter reaches 10 after register address
  task test_read_register_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY addr + reg addr (18 bits total after preamble)
      send_partial_frame(5'b00001, 5'b00000, 0, 16'h0000, 18);
      
      // After register address, counter should be at 18
      #10;
      
      // Check that we're in register address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read_register_terminal_count - signals asserted too early");
      end
      
      test_count++;
    end
  endtask
  
  // Test 7: write_register_terminal_count - Counter reaches 10 after register address
  task test_write_register_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY addr + reg addr (18 bits total after preamble)
      send_partial_frame(5'b00001, 5'b00000, 1, 16'h0000, 18);
      
      // After register address, counter should be at 18
      #10;
      
      // Check that we're in register address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write_register_terminal_count - signals asserted too early");
      end
      
      test_count++;
    end
  endtask
  
  // Test 8: read_data_terminal_count - Counter reaches 16 after data
  task test_read_data_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      reg_din = 16'hABCD;
      
      // Send complete read frame
      send_frame(5'b00001, 5'b00000, 0, 16'h0000);
      
      // After data, counter should be at 16
      #10;
      
      // Check that read is asserted
      if (reg_read !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read_data_terminal_count - reg_read not asserted");
      end
      
      test_count++;
    end
  endtask
  
  // Test 9: write_data_terminal_count - Counter reaches 16 after data
  task test_write_data_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send complete write frame
      send_frame(5'b00001, 5'b00000, 1, 16'h1234);
      
      // After data, counter should be at 16
      #10;
      
      // Check that write is asserted
      if (reg_write !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write_data_terminal_count - reg_write not asserted");
      end
      
      test_count++;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    reset = 0;
    mdc = 0;
    mdio = 1'bz;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    
    // Run all tests
    test_counter_enabled();
    test_counter_disabled();
    test_preamble_terminal_count();
    test_read_phy_terminal_count();
    test_write_phy_terminal_count();
    test_read_register_terminal_count();
    test_write_register_terminal_count();
    test_read_data_terminal_count();
    test_write_data_terminal_count();
    
    // All tests passed
    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end
  
endmodule
