module tb_REQ_PREAMBLE_DETECTION;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Example device address

  // DUT signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  wire mdio;

  // Instantiate the DUT
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(DEV_ADDR),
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
    #10 reset = 0; // Release reset
    #10;

    // Test cases for preamble detection
    test_preamble_detection();
    
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end

  // Task to test preamble detection
  task test_preamble_detection();
    // Test preamble start
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_start failed");

    // Test preamble ones
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_ones failed");

    // Test start bit zero
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b00); // Invalid start of frame

    // Check if the DUT does not proceed
    #10;
    if (dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_zero failed");

    // Test start bit one
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Valid start of frame

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_one failed");

    // Test opcode first bit
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b10); // Read opcode first bit

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_first_bit failed");

    // Test opcode second bit
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b11); // Write opcode second bit

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_second_bit failed");

    // Test preamble complete
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_complete failed");

    // Test interrupted preamble
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(32'b00000000000000000000000000000000); // Interrupt preamble

    // Check if the DUT does not proceed
    #10;
    if (dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] interrupted_preamble failed");

    // Test invalid second start bit
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b00); // Invalid second start bit

    // Check if the DUT does not proceed
    #10;
    if (dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_second_start_bit failed");

    // Test write opcode first bit
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b10); // Write opcode first bit

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_first_bit failed");

    // Test write opcode second bit
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b11); // Write opcode second bit

    // Check if the DUT is ready for address phase
    #10;
    if (!dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_second_bit failed");

    // Test invalid read opcode
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b10); // Invalid read opcode

    // Check if the DUT does not proceed
    #10;
    if (dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_read_opcode failed");

    // Test invalid write opcode
    drive_mdio(32'b11111111111111111111111111111111); // Preamble
    drive_mdio(2'b01); // Start of frame
    drive_mdio(2'b11); // Invalid write opcode

    // Check if the DUT does not proceed
    #10;
    if (dut.mdio_run[0]) 
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_write_opcode failed");
  endtask

  // Task to drive MDIO
  task drive_mdio(input logic [31:0] data);
    integer i;
    for (i = 31; i >= 0; i--) begin
      #10; // Wait for half clock period
      mdio = data[i]; // Drive MDIO line
      #10; // Wait for half clock period
    end
    mdio = 1'bz; // Release MDIO line
  endtask

endmodule
