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
  tri mdio; // Change mdio to tri type for proper inout handling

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
    dev_addr = 5'b10101; // Set device address
    reg_din = 16'hABCD; // Sample data for write operations
    #10 reset = 0; // Release reset
    #10 reset = 1; // Assert reset again
    #10 reset = 0; // Release reset for normal operation

    // Test scenarios
    phy_addr_capture_start(5'b10101); // Capture address
    check_address_match(5'b10101); // Match address
    check_address_mismatch(5'b00000); // Mismatch address
    read_address_check(5'b10101); // Read with match
    read_address_check(5'b00000); // Read with mismatch
    write_address_check(5'b10101); // Write with match
    write_address_check(5'b00000); // Write with mismatch

    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to simulate address capture start
  task phy_addr_capture_start(input logic [4:0] addr);
    integer i;
    mdio = 1'b0; // Start of frame
    #10; // Wait for clock edge
    for (i = 0; i < ADDR_WIDTH; i++) begin
      mdio = addr[ADDR_WIDTH - 1 - i]; // Shift in MSB first
      #10; // Wait for clock edge
    end
    mdio = 1'bz; // Release MDIO line
  endtask

  // Task to check address match
  task check_address_match(input logic [4:0] addr);
    #20; // Wait for the DUT to process
    if (dut.phy_add_ok !== (addr == dev_addr)) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Address match check failed");
    end
  endtask

  // Task to check address mismatch
  task check_address_mismatch(input logic [4:0] addr);
    #20; // Wait for the DUT to process
    if (dut.phy_add_ok !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Address mismatch check failed");
    end
  endtask

  // Task to check read address
  task read_address_check(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #20; // Wait for the DUT to process
    if (addr == dev_addr && reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Read address match not detected");
    end else if (addr != dev_addr && reg_read !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Read address mismatch not detected");
    end
  endtask

  // Task to check write address
  task write_address_check(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #20; // Wait for the DUT to process
    if (addr == dev_addr && reg_write !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Write address match not detected");
    end else if (addr != dev_addr && reg_write !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Write address mismatch not detected");
    end
  endtask

endmodule
