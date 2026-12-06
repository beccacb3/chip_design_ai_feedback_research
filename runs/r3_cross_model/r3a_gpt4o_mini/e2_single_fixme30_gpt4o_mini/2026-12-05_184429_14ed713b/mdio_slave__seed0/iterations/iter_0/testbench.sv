module tb_mdio_slave;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Example device address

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

  // Testbench variables
  reg [31:0] mdio_data;
  integer i;

  // Drive MDIO signal
  assign mdio = (mdio_data[31]) ? 1'bz : mdio_data[31];

  // Test procedure
  initial begin
    // Initialize signals
    reset = 1;
    dev_addr = DEV_ADDR;
    reg_din = 16'hABCD; // Example data to write
    mdio_data = 32'b0;

    // Reset DUT
    #10 reset = 0; // Release reset
    #10 reset = 1; // Assert reset again

    // Test cases
    test_reset();
    test_preamble_detection();
    test_phy_address_capture();
    test_reg_address_capture();
    test_read_operation();
    test_write_operation();
    test_address_mismatch_ignore();
    test_frame_counter();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to test reset functionality
  task test_reset();
    // Assert reset and check internal states
    reset = 1;
    #10;
    if (reg_read !== 0 || reg_write !== 0) 
      $fatal(1, "[REQ_RESET] FAIL: Internal states not cleared on reset");
    reset = 0;
  endtask

  // Task to test preamble detection
  task test_preamble_detection();
    // Send preamble and check detection
    mdio_data = {32'b11111111111111111111111111111111}; // Preamble
    #80; // Wait for preamble detection
    if (/* check for preamble detection */) 
      $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: Preamble not detected");
    
    // Send start sequence
    mdio_data = {mdio_data[30:0], 1'b0}; // Start bit
    #10;
    if (/* check for start sequence detection */) 
      $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: Start sequence not detected");
  endtask

  // Task to test PHY address capture
  task test_phy_address_capture();
    // Send PHY address
    mdio_data = {27'b0, DEV_ADDR}; // Example PHY address
    #80; // Wait for address capture
    if (/* check for address capture */) 
      $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: PHY address not captured correctly");
  endtask

  // Task to test register address capture
  task test_reg_address_capture();
    // Send register address
    mdio_data = {27'b0, 5'b00001}; // Example register address
    #80; // Wait for register address capture
    if (/* check for register address capture */) 
      $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: Register address not captured correctly");
  endtask

  // Task to test read operation
  task test_read_operation();
    // Simulate read operation
    mdio_data = {30'b0, 2'b10}; // Read opcode
    #80; // Wait for read operation
    if (/* check for read operation */) 
      $fatal(1, "[REQ_READ_OPERATION] FAIL: Read operation failed");
  endtask

  // Task to test write operation
  task test_write_operation();
    // Simulate write operation
    mdio_data = {30'b0, 2'b01}; // Write opcode
    #80; // Wait for write operation
    if (/* check for write operation */) 
      $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write operation failed");
  endtask

  // Task to test address mismatch ignore
  task test_address_mismatch_ignore();
    // Send mismatched PHY address
    mdio_data = {27'b0, 5'b00010}; // Mismatched address
    #80; // Wait for mismatch handling
    if (/* check for address mismatch handling */) 
      $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] FAIL: Address mismatch not ignored");
  endtask

  // Task to test frame counter
  task test_frame_counter();
    // Check frame counter behavior
    #80; // Wait for frame counter to increment
    if (/* check frame counter */) 
      $fatal(1, "[REQ_FRAME_COUNTER] FAIL: Frame counter not functioning correctly");
  endtask

endmodule
