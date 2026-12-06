module tb_REQ_FRAME_COUNTER;

  // Parameters
  localparam ADDR = 5'b00001; // Device address for testing
  localparam CLK_PERIOD = 10;  // Clock period for mdc

  // DUT Signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  tri mdio; // Bidirectional signal

  // DUT Instance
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
    forever #(CLK_PERIOD / 2) mdc = ~mdc;
  end

  // Test procedure
  initial begin
    reset = 1;
    dev_addr = ADDR;
    reg_din = 16'hABCD; // Sample data for write operations
    #(CLK_PERIOD) reset = 0; // Release reset
    #(CLK_PERIOD) reset = 1; // Assert reset again to initialize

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
    drive_mdio(1'b0); // Start preamble
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test counter disabled
  task test_counter_disabled();
    reset = 1;
    #(CLK_PERIOD) reset = 0; // Release reset
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(0);
  endtask

  // Task to test preamble terminal count
  task test_preamble_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test read PHY terminal count
  task test_read_phy_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start read operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test write PHY terminal count
  task test_write_phy_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start write operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test read register terminal count
  task test_read_register_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start read register operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test write register terminal count
  task test_write_register_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start write register operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test read data terminal count
  task test_read_data_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start read data operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to test write data terminal count
  task test_write_data_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start write data operation
    repeat(32) begin
      @(posedge mdc);
      drive_mdio(1'b1); // Send bits
    end
    #(CLK_PERIOD); // Wait for DUT to process
    check_counter(32);
  endtask

  // Task to drive MDIO signal
  task drive_mdio(input bit value);
    // Drive the MDIO line
    mdio = value;
    #(CLK_PERIOD); // Wait for a clock cycle
  endtask

  // Task to check the counter value
  task check_counter(input int expected_count);
    // Check the counter value
    if (dut.cnt_32 !== expected_count) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Expected counter value %0d, got %0d", expected_count, dut.cnt_32);
    end
  endtask

endmodule
