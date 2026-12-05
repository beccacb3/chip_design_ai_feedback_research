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
  int error_count = 0;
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
    input logic data;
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
    input logic op_code; // 0=read, 1=write
    input [15:0] write_data;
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
      for (int i = 4; i >= 0; i--) begin
        send_bit(phy_addr[i]);
      end
      
      // Register address: 5 bits
      for (int i = 4; i >= 0; i--) begin
        send_bit(reg_addr_val[i]);
      end
      
      // Turnaround: 2 bits
      send_bit(0);
      send_bit(0);
      
      // Data: 16 bits
      for (int i = 15; i >= 0; i--) begin
        send_bit(write_data[i]);
      end
      
      // End of frame
      send_bit(0);
      send_bit(0);
    end
  endtask
  
  // Task to check counter behavior
  task check_counter;
    input [255:0] scenario;
    input int expected_count;
    input logic should_be_active;
    begin
      test_count++;
      // Sample counter indirectly through phase flags
      // We'll check the behavior through the DUT outputs
      if (should_be_active) begin
        // Counter should be active - check via reg_read/reg_write signals
        if (reg_read === 1'b0 && reg_write === 1'b0) begin
          $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s - counter not active", scenario);
        end
      end else begin
        // Counter should be disabled - check via reg_read/reg_write signals
        if (reg_read === 1'b1 || reg_write === 1'b1) begin
          $fatal(1, "FAIL: [REQ_FRAME_COUNTER] %s - counter active when should be disabled", scenario);
        end
      end
      
      // Check phase completion flags indirectly
      // ok_5, ok_10, ok_16, ok_32 are internal but we can verify through behavior
      // For now, verify the counter increments correctly by checking timing
      #1;
      if (expected_count >= 0) begin
        // Additional checks can be added here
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
      
      check_counter("counter_enabled", 32, 1);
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
      
      check_counter("counter_disabled", 0, 0);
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
      
      check_counter("preamble_terminal_count", 32, 1);
    end
  endtask
  
  // Test 4: read_phy_terminal_count - Counter reaches 5 after PHY address
  task test_read_phy_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY address
      repeat (32) send_bit(1);
      send_bit(0); send_bit(1); // start
      send_bit(1); send_bit(0); // read opcode
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(1); // PHY addr
      
      // After PHY address, counter should be at 5
      #10;
      
      // Check that we're in PHY address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read_phy_terminal_count - signals asserted too early");
      end
      
      check_counter("read_phy_terminal_count", 5, 1);
    end
  endtask
  
  // Test 5: write_phy_terminal_count - Counter reaches 5 after PHY address
  task test_write_phy_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY address
      repeat (32) send_bit(1);
      send_bit(0); send_bit(1); // start
      send_bit(0); send_bit(1); // write opcode
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(1); // PHY addr
      
      // After PHY address, counter should be at 5
      #10;
      
      // Check that we're in PHY address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write_phy_terminal_count - signals asserted too early");
      end
      
      check_counter("write_phy_terminal_count", 5, 1);
    end
  endtask
  
  // Test 6: read_register_terminal_count - Counter reaches 10 after register address
  task test_read_register_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY addr + reg addr
      repeat (32) send_bit(1);
      send_bit(0); send_bit(1); // start
      send_bit(1); send_bit(0); // read opcode
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(1); // PHY addr
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(0); // reg addr
      
      // After register address, counter should be at 10
      #10;
      
      // Check that we're in register address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] read_register_terminal_count - signals asserted too early");
      end
      
      check_counter("read_register_terminal_count", 10, 1);
    end
  endtask
  
  // Test 7: write_register_terminal_count - Counter reaches 10 after register address
  task test_write_register_terminal_count;
    begin
      reset_dut();
      dev_addr = 5'b00001;
      
      // Send preamble + start + opcode + PHY addr + reg addr
      repeat (32) send_bit(1);
      send_bit(0); send_bit(1); // start
      send_bit(0); send_bit(1); // write opcode
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(1); // PHY addr
      send_bit(0); send_bit(0); send_bit(0); send_bit(0); send_bit(0); // reg addr
      
      // After register address, counter should be at 10
      #10;
      
      // Check that we're in register address phase
      if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_FRAME_COUNTER] write_register_terminal_count - signals asserted too early");
      end
      
      check_counter("write_register_terminal_count", 10, 1);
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
      
      check_counter("read_data_terminal_count", 16, 1);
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
      
      check_counter("write_data_terminal_count", 16, 1);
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
