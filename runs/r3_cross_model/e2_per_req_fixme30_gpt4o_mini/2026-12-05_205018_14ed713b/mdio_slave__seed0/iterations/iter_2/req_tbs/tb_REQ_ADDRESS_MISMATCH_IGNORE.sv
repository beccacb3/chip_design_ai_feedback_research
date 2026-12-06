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
  tri mdio; // MDIO is a tri-state signal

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
    reg_din = 16'hABCD; // Example data for write operations

    // Release reset
    #10 reset = 0;

    // Test case: Physical address mismatch during read
    test_phy_addr_mismatch_during_read(5'b11111); // Mismatch with DEV_ADDR

    // Test case: Physical address mismatch during write
    test_phy_addr_mismatch_during_write(5'b11111); // Mismatch with DEV_ADDR

    // If all tests pass
    $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
    $finish;
  end

  // Task to simulate physical address mismatch during read
  task test_phy_addr_mismatch_during_read(input [4:0] phy_addr);
    // Simulate the MDIO read operation
    @(posedge mdc);
    // Start preamble and address phase
    drive_mdio(phy_addr, 1'b0); // Read operation

    // Wait for the DUT to process
    @(posedge mdc);
    // Allow some time for the DUT to settle
    #5;

    // Check that reg_read is not asserted
    if (reg_read) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read should not be asserted on address mismatch during read");
    end

    // Check that reg_dout is unchanged
    if (reg_dout !== 16'b0) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout should not change on address mismatch during read");
    end
  endtask

  // Task to simulate physical address mismatch during write
  task test_phy_addr_mismatch_during_write(input [4:0] phy_addr);
    // Simulate the MDIO write operation
    @(posedge mdc);
    // Start preamble and address phase
    drive_mdio(phy_addr, 1'b1); // Write operation

    // Wait for the DUT to process
    @(posedge mdc);
    // Allow some time for the DUT to settle
    #5;

    // Check that reg_write is not asserted
    if (reg_write) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write should not be asserted on address mismatch during write");
    end

    // Check that reg_din is unchanged
    if (reg_din !== 16'hABCD) begin
      $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_din should not change on address mismatch during write");
    end
  endtask

  // Task to drive MDIO line
  task drive_mdio(input [4:0] phy_addr, input bit is_write);
    integer i;
    // Drive preamble (32 bits)
    for (i = 0; i < 32; i++) begin
      @(posedge mdc);
      mdio = 0; // Drive MDIO low for preamble
    end

    // Drive PHY address (5 bits)
    for (i = 0; i < 5; i++) begin
      @(posedge mdc);
      mdio = phy_addr[4 - i]; // Drive each bit of phy_addr
    end

    // Drive register address (5 bits)
    for (i = 0; i < 5; i++) begin
      @(posedge mdc);
      mdio = 5'b00000[i]; // Example register address (all zeros)
    end

    // Drive operation type (1 bit)
    @(posedge mdc);
    mdio = is_write; // Drive write/read operation

    // If write, drive data (16 bits)
    if (is_write) begin
      for (i = 0; i < 16; i++) begin
        @(posedge mdc);
        mdio = reg_din[15 - i]; // Drive each bit of reg_din
      end
    end

    // Release MDIO line
    @(posedge mdc);
    mdio = 1'bz; // High impedance state
  endtask

endmodule
