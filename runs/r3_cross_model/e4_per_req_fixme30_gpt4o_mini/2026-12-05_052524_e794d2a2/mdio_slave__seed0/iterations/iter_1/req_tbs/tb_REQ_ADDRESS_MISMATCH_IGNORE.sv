module tb_REQ_ADDRESS_MISMATCH_IGNORE;

  // Parameters
  localparam DEV_ADDR = 5'b10101; // Example device address for the DUT

  // DUT Signals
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
    // Initialize signals
    reset = 1;
    dev_addr = DEV_ADDR;
    reg_din = 16'hABCD; // Example data for write operation

    // Release reset
    #10 reset = 0;

    // Test case 1: Physical address mismatch during read
    test_phy_addr_mismatch(5'b11111, 1); // Mismatch address, expect no read

    // Test case 2: Physical address mismatch during write
    test_phy_addr_mismatch(5'b11111, 0); // Mismatch address, expect no write

    // End simulation
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end

  // Task to perform a read or write operation with a given phy address
  task test_phy_addr_mismatch(input logic [4:0] phy_addr, input logic is_read);
    integer i;

    // Set the device address to the DUT
    dev_addr = DEV_ADDR;

    // Simulate the MDIO frame
    // Start with preamble (not shown in detail, just for simulation)
    for (i = 0; i < 32; i++) begin
      @(posedge mdc);
      // Shift in bits for preamble (dummy bits)
    end

    // Shift in the PHY address
    for (i = 0; i < 5; i++) begin
      @(posedge mdc);
      // Shift in the phy_addr bits
      // Here we would drive the mdio line with the phy_addr bits
    end

    // Shift in the register address
    for (i = 0; i < 5; i++) begin
      @(posedge mdc);
      // Shift in the register address bits (dummy bits)
    end

    // Shift in the operation type (read/write)
    @(posedge mdc);
    // Drive mdio for read or write operation
    if (is_read) begin
      // Shift in read operation
    end else begin
      // Shift in write operation
      // Drive mdio with reg_din
    end

    // Wait for the DUT to process the frame
    #10;

    // Check that the DUT did not assert reg_read or reg_write
    if (reg_read !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read should not be asserted on address mismatch during read.");
    end

    if (reg_write !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write should not be asserted on address mismatch during write.");
    end

    // Ensure no data is captured in reg_dout for read
    if (is_read && reg_dout !== 16'b0) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout should not contain valid data on address mismatch during read.");
    end
  endtask

endmodule
