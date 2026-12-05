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
    dev_addr = 5'b10101; // Set device address
    reg_din = 16'hABCD; // Sample data for write operations
    #10 reset = 0; // Release reset
    #10 reset = 1; // Assert reset again
    #10 reset = 0; // Release reset for normal operation

    // Test scenarios
    phy_addr_shift(5'b10101); // Match address
    phy_addr_shift(5'b00000); // Mismatch address
    phy_addr_capture_start(5'b10101); // Capture address
    read_address_mismatch(5'b00000); // Read with mismatch
    read_address_match(5'b10101); // Read with match
    write_address_mismatch(5'b00000); // Write with mismatch
    write_address_match(5'b10101); // Write with match
    write_phy_capture_start(5'b10101); // Write capture start

    $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
    $finish;
  end

  // Task to simulate shifting in the physical address
  task phy_addr_shift(input logic [4:0] addr);
    integer i;
    for (i = 0; i < ADDR_WIDTH; i++) begin
      #10; // Wait for clock edge
      // Simulate shifting in bits
      mdio = addr[ADDR_WIDTH - 1 - i]; // Shift in MSB first
    end
    #10; // Wait for the last clock edge
    mdio = 1'bz; // Release MDIO line
    // Check if the address matches
    if (dut.phy_add_ok !== (addr == dev_addr)) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Address shift mismatch");
    end
  endtask

  // Task to simulate address capture start
  task phy_addr_capture_start(input logic [4:0] addr);
    mdio = 1'b0; // Start of frame
    #10; // Wait for clock edge
    phy_addr_shift(addr);
  endtask

  // Task to simulate read address mismatch
  task read_address_mismatch(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #10; // Wait for clock edge
    if (reg_read !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Read address mismatch not detected");
    end
  endtask

  // Task to simulate read address match
  task read_address_match(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #10; // Wait for clock edge
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Read address match not detected");
    end
  endtask

  // Task to simulate write address mismatch
  task write_address_mismatch(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #10; // Wait for clock edge
    if (reg_write !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Write address mismatch not detected");
    end
  endtask

  // Task to simulate write address match
  task write_address_match(input logic [4:0] addr);
    phy_addr_capture_start(addr);
    #10; // Wait for clock edge
    if (reg_write !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Write address match not detected");
    end
  endtask

  // Task to simulate write capture start
  task write_phy_capture_start(input logic [4:0] addr);
    mdio = 1'b0; // Start of frame
    #10; // Wait for clock edge
    phy_addr_shift(addr);
  endtask

endmodule
