module tb_REQ_FRAME_COUNTER;

  // Parameters
  localparam ADDR = 5'b00001; // Device address for testing
  localparam FRAME_LENGTH = 32; // Length of the MDIO frame

  // DUT signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  reg mdio; // Change to reg to allow driving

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

  // Test procedure
  initial begin
    reset = 1;
    dev_addr = ADDR;
    reg_din = 16'hABCD; // Sample data for write operations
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

  // Task to test counter enabled scenario
  task test_counter_enabled();
    // Simulate a full MDIO frame with valid address and data
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b1); // Write operation
    drive_mdio(reg_din); // Data to write
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test counter disabled scenario
  task test_counter_disabled();
    // Simulate a reset condition
    reset = 1;
    #10 reset = 0; // Release reset
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b0); // Read operation
    @(posedge mdc); // Wait for the last clock
    check_counter(0); // Check if counter reset to 0
  endtask

  // Task to test preamble terminal count
  task test_preamble_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test read PHY terminal count
  task test_read_phy_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b1); // Read operation
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test write PHY terminal count
  task test_write_phy_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b0); // Write operation
    drive_mdio(reg_din); // Data to write
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test read register terminal count
  task test_read_register_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b1); // Read operation
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test write register terminal count
  task test_write_register_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b0); // Write operation
    drive_mdio(reg_din); // Data to write
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test read data terminal count
  task test_read_data_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b1); // Read operation
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to test write data terminal count
  task test_write_data_terminal_count();
    @(posedge mdc);
    drive_mdio(1'b0); // Start preamble
    repeat(31) @(posedge mdc); // Preamble
    drive_mdio(ADDR); // PHY address
    drive_mdio(5'b00001); // Register address
    drive_mdio(1'b0); // Write operation
    drive_mdio(reg_din); // Data to write
    @(posedge mdc); // Wait for the last clock
    check_counter(32); // Check if counter reached 32
  endtask

  // Task to drive MDIO line
  task drive_mdio(input [15:0] data);
    integer i;
    for (i = 0; i < 16; i = i + 1) begin
      @(posedge mdc);
      mdio = data[i];
    end
    @(posedge mdc);
    mdio = 1'bz; // Release MDIO line
  endtask

  // Task to check counter value
  task check_counter(input int expected_count);
    if (dut.cnt_32 !== expected_count) begin
      $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Expected counter value %0d, got %0d", expected_count, dut.cnt_32);
    end
  endtask

endmodule
