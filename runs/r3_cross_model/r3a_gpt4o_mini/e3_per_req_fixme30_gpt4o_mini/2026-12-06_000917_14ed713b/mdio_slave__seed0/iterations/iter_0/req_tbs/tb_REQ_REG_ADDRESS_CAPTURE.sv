module tb_REQ_REG_ADDRESS_CAPTURE;

  // Parameters
  localparam DEVICE_ADDR = 5'b00001; // Example device address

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
    dev_addr = DEVICE_ADDR;
    reg_din = 16'hABCD; // Example data for write operations
    #10 reset = 0; // Release reset
    #10;

    // Test scenarios
    reg_addr_shift();
    reg_addr_shift_zero();
    reg_addr_capture_start();
    write_reg_addr_capture_start();
    read_register_minimum();
    read_register_intermediate();
    read_register_maximum();
    write_register_minimum();
    write_register_intermediate();
    write_register_maximum();

    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to test reg_addr shifting
  task reg_addr_shift();
    // Simulate MDIO input for address shifting
    // Shift in 5'b00001 (device address)
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b0); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b1); // Address bit 4
    drive_mdio(1'b1); // Stop bit

    // Check reg_addr
    #10; // Wait for output to settle
    if (reg_addr !== 5'b00001) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift failed");
  endtask

  // Task to test reg_addr shifting with zero
  task reg_addr_shift_zero();
    // Simulate MDIO input for address shifting
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b0); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b0); // Address bit 4
    drive_mdio(1'b1); // Stop bit

    // Check reg_addr
    #10; // Wait for output to settle
    if (reg_addr !== 5'b00000) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero failed");
  endtask

  // Task to test reg_addr capture start
  task reg_addr_capture_start();
    // Simulate MDIO input for address capture
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b1); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b1); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b1); // Address bit 4
    drive_mdio(1'b1); // Stop bit

    // Check reg_addr
    #10; // Wait for output to settle
    if (reg_addr !== 5'b10101) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start failed");
  endtask

  // Task to test write register address capture start
  task write_reg_addr_capture_start();
    // Simulate MDIO input for write operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b1); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b1); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b1); // Address bit 4
    drive_mdio(1'b0); // Write command
    drive_mdio(1'b1); // Stop bit

    // Check reg_write
    #10; // Wait for output to settle
    if (reg_write !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start failed");
  endtask

  // Task to test read register minimum
  task read_register_minimum();
    // Simulate MDIO input for read operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b1); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b0); // Address bit 4
    drive_mdio(1'b1); // Read command
    drive_mdio(1'b1); // Stop bit

    // Check reg_read
    #10; // Wait for output to settle
    if (reg_read !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum failed");
  endtask

  // Task to test read register intermediate
  task read_register_intermediate();
    // Simulate MDIO input for read operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b1); // Address bit 0
    drive_mdio(1'b1); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b1); // Address bit 3
    drive_mdio(1'b0); // Address bit 4
    drive_mdio(1'b1); // Read command
    drive_mdio(1'b1); // Stop bit

    // Check reg_read
    #10; // Wait for output to settle
    if (reg_read !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate failed");
  endtask

  // Task to test read register maximum
  task read_register_maximum();
    // Simulate MDIO input for read operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b1); // Address bit 0
    drive_mdio(1'b1); // Address bit 1
    drive_mdio(1'b1); // Address bit 2
    drive_mdio(1'b1); // Address bit 3
    drive_mdio(1'b1); // Address bit 4
    drive_mdio(1'b1); // Read command
    drive_mdio(1'b1); // Stop bit

    // Check reg_read
    #10; // Wait for output to settle
    if (reg_read !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum failed");
  endtask

  // Task to test write register minimum
  task write_register_minimum();
    // Simulate MDIO input for write operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b0); // Address bit 0
    drive_mdio(1'b0); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b0); // Address bit 3
    drive_mdio(1'b0); // Address bit 4
    drive_mdio(1'b0); // Write command
    drive_mdio(1'b1); // Stop bit

    // Check reg_write
    #10; // Wait for output to settle
    if (reg_write !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_minimum failed");
  endtask

  // Task to test write register intermediate
  task write_register_intermediate();
    // Simulate MDIO input for write operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b0); // Address bit 0
    drive_mdio(1'b1); // Address bit 1
    drive_mdio(1'b0); // Address bit 2
    drive_mdio(1'b1); // Address bit 3
    drive_mdio(1'b0); // Address bit 4
    drive_mdio(1'b0); // Write command
    drive_mdio(1'b1); // Stop bit

    // Check reg_write
    #10; // Wait for output to settle
    if (reg_write !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate failed");
  endtask

  // Task to test write register maximum
  task write_register_maximum();
    // Simulate MDIO input for write operation
    drive_mdio(1'b0); // Start bit
    drive_mdio(1'b0); // Address bit 0
    drive_mdio(1'b1); // Address bit 1
    drive_mdio(1'b1); // Address bit 2
    drive_mdio(1'b1); // Address bit 3
    drive_mdio(1'b1); // Address bit 4
    drive_mdio(1'b0); // Write command
    drive_mdio(1'b1); // Stop bit

    // Check reg_write
    #10; // Wait for output to settle
    if (reg_write !== 1'b1) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_maximum failed");
  endtask

  // Task to drive MDIO line
  task drive_mdio(input bit value);
    begin
      // Drive MDIO line with value
      mdio = value;
      #10; // Wait for a clock cycle
    end
  endtask

endmodule
