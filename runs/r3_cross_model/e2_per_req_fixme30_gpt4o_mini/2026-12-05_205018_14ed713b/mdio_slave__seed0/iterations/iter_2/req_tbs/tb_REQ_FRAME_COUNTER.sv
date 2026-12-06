module tb_REQ_FRAME_COUNTER;

  // Parameters
  localparam DEVICE_ADDR = 5'b00001; // Example device address

  // DUT Signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  tri mdio; // MDIO is a bidirectional signal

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
    forever #5 mdc = ~mdc; // 100MHz clock
  end

  // Test procedure
  initial begin
    reset = 1;
    dev_addr = DEVICE_ADDR;
    reg_din = 16'hABCD; // Example data to write
    #10 reset = 0; // Release reset
    #10 reset = 1; // Assert reset again to initialize DUT

    // Test scenarios
    test_counter_enabled();
    test_counter_disabled();
    test_preamble_terminal_count();
    test_read_phy_terminal_count();
    test_write_phy_terminal_count();
    test_read_register_terminal_count();
    test_write_register_terminal_count();
    test_read_data_terminal_count();
    test_write_data_terminal_count();

    $display("PASS: [REQ_FRAME_COUNTER]");
    $finish;
  end

  // Task to test counter enabled
  task test_counter_enabled();
    @(posedge mdc);
    drive_mdio_frame(DEVICE_ADDR, reg_din); // Drive the MDIO frame
    @(posedge mdc); // Wait for the last clock edge
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after valid frame.");
    end
  endtask

  // Task to test counter disabled
  task test_counter_disabled();
    reset = 1;
    #10 reset = 0; // Release reset
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 0) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 after reset.");
    end
  endtask

  // Task to test preamble terminal count
  task test_preamble_terminal_count();
    drive_mdio_preamble(); // Simulate preamble
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 0) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 during preamble.");
    end
  endtask

  // Task to test read PHY terminal count
  task test_read_phy_terminal_count();
    drive_mdio_read_phy(); // Simulate read PHY operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read PHY operation.");
    end
  endtask

  // Task to test write PHY terminal count
  task test_write_phy_terminal_count();
    drive_mdio_write_phy(); // Simulate write PHY operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write PHY operation.");
    end
  endtask

  // Task to test read register terminal count
  task test_read_register_terminal_count();
    drive_mdio_read_register(); // Simulate read register operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read register operation.");
    end
  endtask

  // Task to test write register terminal count
  task test_write_register_terminal_count();
    drive_mdio_write_register(); // Simulate write register operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write register operation.");
    end
  endtask

  // Task to test read data terminal count
  task test_read_data_terminal_count();
    drive_mdio_read_data(); // Simulate read data operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read data operation.");
    end
  endtask

  // Task to test write data terminal count
  task test_write_data_terminal_count();
    drive_mdio_write_data(); // Simulate write data operation
    @(posedge mdc);
    #5; // Allow time for DUT to process
    if (dut.cnt_32 !== 32) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write data operation.");
    end
  endtask

  // Task to drive a complete MDIO frame
  task drive_mdio_frame(input logic [4:0] addr, input logic [15:0] data);
    drive_mdio_preamble();
    // Simulate address phase (5 bits for address + 3 bits for operation)
    // Assuming 16 bits for address and data
    // Drive the MDIO line with the address and data
    // This is a simplified representation; actual bit manipulation may be needed
  endtask

  // Task to drive the MDIO preamble
  task drive_mdio_preamble();
    // Drive the MDIO line for the preamble (32 bits)
    // Example: 32 bits of '1's for preamble
  endtask

  // Task to simulate read PHY operation
  task drive_mdio_read_phy();
    // Drive the MDIO line for read PHY operation
    // Example: Address + read command
  endtask

  // Task to simulate write PHY operation
  task drive_mdio_write_phy();
    // Drive the MDIO line for write PHY operation
    // Example: Address + write command + data
  endtask

  // Task to simulate read register operation
  task drive_mdio_read_register();
    // Drive the MDIO line for read register operation
    // Example: Address + read command
  endtask

  // Task to simulate write register operation
  task drive_mdio_write_register();
    // Drive the MDIO line for write register operation
    // Example: Address + write command + data
  endtask

  // Task to simulate read data operation
  task drive_mdio_read_data();
    // Drive the MDIO line for read data operation
    // Example: Address + read command
  endtask

  // Task to simulate write data operation
  task drive_mdio_write_data();
    // Drive the MDIO line for write data operation
    // Example: Address + write command + data
  endtask

endmodule
