module tb_REQ_REG_ADDRESS_CAPTURE;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Device address for testing

  // DUT signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  reg mdio; // Changed to reg for driving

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
    dev_addr = DEV_ADDR;
    reg_din = 16'h0000; // Initialize reg_din

    // Release reset
    #10 reset = 0;

    // Test scenarios
    reg_addr_shift(5'b00000);
    reg_addr_shift(5'b00001);
    write_reg_addr_capture_start(5'b00001);
    read_register_minimum(5'b00000);
    read_register_intermediate(5'b00001);
    read_register_maximum(5'b11111);
    write_register_minimum(5'b00000);
    write_register_intermediate(5'b00001);
    write_register_maximum(5'b11111);

    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to simulate shifting in register address
  task reg_addr_shift(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_addr is captured correctly
    #10;
    if (reg_addr !== expected_addr) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift failed");
  endtask

  // Task to simulate writing register address capture start
  task write_reg_addr_capture_start(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_write is asserted
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start failed");
  endtask

  // Task to simulate reading minimum register
  task read_register_minimum(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_read is asserted
    #10;
    if (!reg_read) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum failed");
  endtask

  // Task to simulate reading intermediate register
  task read_register_intermediate(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_read is asserted
    #10;
    if (!reg_read) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate failed");
  endtask

  // Task to simulate reading maximum register
  task read_register_maximum(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_read is asserted
    #10;
    if (!reg_read) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum failed");
  endtask

  // Task to simulate writing minimum register
  task write_register_minimum(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_write is asserted
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_minimum failed");
  endtask

  // Task to simulate writing intermediate register
  task write_register_intermediate(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_write is asserted
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate failed");
  endtask

  // Task to simulate writing maximum register
  task write_register_maximum(input logic [4:0] expected_addr);
    #10;
    drive_mdio(1'b0); // Start preamble
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0);
    drive_mdio(1'b0); // PHY address (5'b00001)
    drive_mdio(expected_addr[4]); // Register address MSB
    drive_mdio(expected_addr[3]);
    drive_mdio(expected_addr[2]);
    drive_mdio(expected_addr[1]);
    drive_mdio(expected_addr[0]); // Register address LSB
    
    // Check if reg_write is asserted
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_maximum failed");
  endtask

  // Task to drive MDIO line
  task drive_mdio(input logic value);
    // Drive the MDIO line based on the value
    @(posedge mdc);
    mdio = value; // Drive MDIO line
  endtask

endmodule
