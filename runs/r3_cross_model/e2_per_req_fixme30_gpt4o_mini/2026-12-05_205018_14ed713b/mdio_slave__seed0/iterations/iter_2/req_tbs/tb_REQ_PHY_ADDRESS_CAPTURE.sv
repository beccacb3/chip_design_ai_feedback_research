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
  wire mdio; // Changed to wire for inout compatibility
  reg mdio_out; // Internal signal to drive mdio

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
    #10 reset = 1; // Assert reset again
    #10 reset = 0; // Release reset for normal operation

    // Test scenarios
    phy_addr_shift();
    phy_addr_shift_zero();
    phy_addr_capture_start();
    read_address_mismatch();
    read_address_match();
    write_address_mismatch();
    write_address_match();
    write_phy_capture_start();

    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to simulate shifting in physical address
  task phy_addr_shift();
    drive_mdio(5'b10101);
    #10;
    if (!dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift failed to match address");
  endtask

  // Task to simulate shifting in zero address
  task phy_addr_shift_zero();
    drive_mdio(5'b00000);
    #10;
    if (dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero incorrectly matched address");
  endtask

  // Task to simulate address capture start
  task phy_addr_capture_start();
    drive_mdio(5'b10101);
    #10;
    if (!dut.phy_add_ok) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start failed to match address");
  endtask

  // Task to simulate read address mismatch
  task read_address_mismatch();
    drive_mdio(5'b11111); // Mismatched address
    #10;
    if (dut.reg_read) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch incorrectly indicated read");
  endtask

  // Task to simulate read address match
  task read_address_match();
    drive_mdio(5'b10101); // Correct address
    #10;
    if (!dut.reg_read) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match failed to indicate read");
  endtask

  // Task to simulate write address mismatch
  task write_address_mismatch();
    drive_mdio(5'b11111); // Mismatched address
    #10;
    if (dut.reg_write) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch incorrectly indicated write");
  endtask

  // Task to simulate write address match
  task write_address_match();
    drive_mdio(5'b10101); // Correct address
    #10;
    if (!dut.reg_write) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match failed to indicate write");
  endtask

  // Task to simulate write phy capture start
  task write_phy_capture_start();
    drive_mdio(5'b10101); // Correct address
    #10;
    mdio_out = reg_din[15]; // Simulate writing data
    #10;
    if (dut.reg_dout !== reg_din) 
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start failed to capture data");
  endtask

  // Task to drive MDIO line
  task drive_mdio(input [4:0] addr);
    integer i;
    for (i = 0; i < 5; i = i + 1) begin
      #5 mdio_out = addr[4 - i]; // Shift in the address bit by bit
    end
    #5 mdio_out = 1'bz; // Release MDIO line
  endtask

  assign mdio = (mdio_out === 1'bz) ? 1'bz : mdio_out; // Tri-state buffer for MDIO

endmodule
