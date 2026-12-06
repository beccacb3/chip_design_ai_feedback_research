module tb_REQ_PHY_ADDRESS_CAPTURE;

  // Parameters
  localparam ADDR_WIDTH = 5;
  localparam DATA_WIDTH = 16;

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
    forever #5 mdc = ~mdc; // 100MHz clock
  end

  // Test procedure
  initial begin
    reset = 1;
    dev_addr = 5'b10101; // Example device address
    reg_din = 16'hABCD; // Example data to write
    #10 reset = 0; // Release reset
    #10 perform_phy_address_capture_tests();
    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to perform all tests related to PHY address capture
  task perform_phy_address_capture_tests();
    // Test cases
    phy_addr_shift();
    phy_addr_shift_zero();
    phy_addr_capture_start();
    read_address_mismatch();
    read_address_match();
    write_address_mismatch();
    write_address_match();
    write_phy_capture_start();
  endtask

  // Test case: Shift in physical address
  task phy_addr_shift();
    // Simulate shifting in bits for address 10101
    drive_mdio(5'b10101);
    #10;
    if (!dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift failed");
  endtask

  // Test case: Shift in zero address
  task phy_addr_shift_zero();
    // Simulate shifting in bits for address 00000
    drive_mdio(5'b00000);
    #10;
    if (dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero failed");
  endtask

  // Test case: Capture start for address
  task phy_addr_capture_start();
    // Simulate the start of address capture
    drive_mdio(5'b10101);
    #10;
    if (!dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start failed");
  endtask

  // Test case: Read address mismatch
  task read_address_mismatch();
    // Simulate a read operation with a mismatched address
    dev_addr = 5'b10101; // DUT address
    drive_mdio(5'b01010); // Mismatched address
    #10;
    if (dut.reg_read) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch failed");
  endtask

  // Test case: Read address match
  task read_address_match();
    // Simulate a read operation with a matched address
    dev_addr = 5'b10101; // DUT address
    drive_mdio(5'b10101); // Matched address
    #10;
    if (!dut.reg_read) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match failed");
  endtask

  // Test case: Write address mismatch
  task write_address_mismatch();
    // Simulate a write operation with a mismatched address
    dev_addr = 5'b10101; // DUT address
    drive_mdio(5'b01010); // Mismatched address
    #10;
    if (dut.reg_write) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch failed");
  endtask

  // Test case: Write address match
  task write_address_match();
    // Simulate a write operation with a matched address
    dev_addr = 5'b10101; // DUT address
    drive_mdio(5'b10101); // Matched address
    #10;
    if (!dut.reg_write) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match failed");
  endtask

  // Test case: Write PHY capture start
  task write_phy_capture_start();
    // Simulate the start of write capture
    drive_mdio(5'b10101); // Matched address
    #10;
    if (!dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start failed");
  endtask

  // Task to drive MDIO line
  task drive_mdio(input [4:0] addr);
    integer i;
    for (i = 0; i < 5; i = i + 1) begin
      #5; // Wait for half clock period
      mdio = addr[4 - i]; // Drive the MDIO line with address bits
    end
    #5; // Wait for half clock period
    mdio = 1'bz; // Release MDIO line
  endtask

endmodule
