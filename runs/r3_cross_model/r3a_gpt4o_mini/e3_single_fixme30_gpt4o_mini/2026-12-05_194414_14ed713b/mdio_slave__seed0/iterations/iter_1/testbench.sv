module tb_mdio_slave;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Example device address
  localparam REG_ADDR = 5'b00001;  // Example register address
  localparam WRITE_DATA = 16'h1234; // Example data for write operation

  // DUT Signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  tri mdio; // Bidirectional

  // Instantiate the DUT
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
    forever #5 mdc = ~mdc; // 10 time units clock period
  end

  // Reset task
  task reset_dut();
    begin
      reset = 1;
      #10;
      reset = 0;
      #10; // Allow time for DUT to settle
    end
  endtask

  // Drive MDIO line
  task drive_mdio(input bit value);
    begin
      // Use a temporary reg to drive the tri-state signal
      reg mdio_temp;
      mdio_temp = value;
      // Assign to mdio in a non-blocking way
      @(posedge mdc) begin
        mdio = mdio_temp;
      end
      #5; // Wait for half clock period
    end
  endtask

  // Test Preamble Detection
  task test_preamble_detection();
    begin
      // Send preamble (32 ones)
      for (int i = 0; i < 32; i++) begin
        drive_mdio(1);
      end
      // Send start of frame (01)
      drive_mdio(0);
      drive_mdio(1);
      // Check if DUT is in address phase
      #10;
      if (dut.reg_read || dut.reg_write) begin
        $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: Preamble detection failed.");
      end
    end
  endtask

  // Test PHY Address Capture
  task test_phy_address_capture();
    begin
      // Send preamble and start frame
      test_preamble_detection();
      // Send PHY address (match)
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(DEV_ADDR[i]);
      end
      // Check if register address is captured correctly
      #10;
      if (dut.reg_addr !== DEV_ADDR) begin
        $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: PHY address capture failed.");
      end
    end
  endtask

  // Test Register Address Capture
  task test_reg_address_capture();
    begin
      // Send register address
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(REG_ADDR[i]);
      end
      // Check if register address is captured correctly
      #10;
      if (dut.reg_addr !== REG_ADDR) begin
        $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: Register address capture failed.");
      end
    end
  endtask

  // Test Read Operation
  task test_read_operation();
    begin
      // Assume reg_din is set to some value
      reg_din = 16'hABCD;
      // Send preamble and start frame
      test_preamble_detection();
      // Send PHY address
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(DEV_ADDR[i]);
      end
      // Send register address
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(REG_ADDR[i]);
      end
      // Send read opcode (10)
      drive_mdio(1);
      drive_mdio(0);
      // Wait for the DUT to process
      #10;
      // Check if reg_read is asserted
      if (!dut.reg_read) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read operation failed.");
      end
      // Wait for reg_dout to settle
      #10;
      // Check if reg_dout matches reg_din
      if (dut.reg_dout !== reg_din) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch.");
      end
    end
  endtask

  // Test Write Operation
  task test_write_operation();
    begin
      // Send preamble and start frame
      test_preamble_detection();
      // Send PHY address
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(DEV_ADDR[i]);
      end
      // Send register address
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(REG_ADDR[i]);
      end
      // Send write opcode (01)
      drive_mdio(0);
      drive_mdio(1);
      // Send data
      for (int i = 15; i >= 0; i--) begin
        drive_mdio(WRITE_DATA[i]);
      end
      // Wait for the DUT to process
      #10;
      // Check if reg_write is asserted
      if (!dut.reg_write) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write operation failed.");
      end
      // Wait for reg_dout to settle
      #10;
      // Check if reg_dout matches written data
      if (dut.reg_dout !== WRITE_DATA) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write data mismatch.");
      end
    end
  endtask

  // Test Address Mismatch Ignore
  task test_address_mismatch_ignore();
    begin
      // Send preamble and start frame
      test_preamble_detection();
      // Send PHY address (mismatch)
      for (int i = 4; i >= 0; i--) begin
        drive_mdio(~DEV_ADDR[i]); // Inverted address
      end
      // Check if DUT ignores the frame
      #10;
      if (dut.reg_read || dut.reg_write) begin
        $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] FAIL: Address mismatch not ignored.");
      end
    end
  endtask

  // Main test sequence
  initial begin
    reset_dut();
    dev_addr = DEV_ADDR;

    // Check DUT state after reset
    #10; // Wait for reset to settle
    if (dut.reg_read || dut.reg_write || dut.reg_addr !== 5'b00000) begin
      $fatal(1, "[REQ_RESET] FAIL: DUT not in expected reset state.");
    end

    // Run tests
    test_preamble_detection();
    test_phy_address_capture();
    test_reg_address_capture();
    test_read_operation();
    test_write_operation();
    test_address_mismatch_ignore();

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
