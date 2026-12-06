module tb_REQ_RESET;

  // Parameters
  localparam ADDR_WIDTH = 5;
  localparam DATA_WIDTH = 16;

  // DUT signals
  reg reset;
  reg mdc;
  reg [ADDR_WIDTH-1:0] dev_addr;
  reg [DATA_WIDTH-1:0] reg_din;
  wire [ADDR_WIDTH-1:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [DATA_WIDTH-1:0] reg_dout;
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
    // Initialize signals
    reset = 1;
    dev_addr = 5'b00001; // Example device address
    reg_din = 16'h0000; // Example register data

    // Wait for a clock cycle
    #10;

    // Test reset behavior
    reset_active();
    reset_active_mdio_high();
    reset_active_mdio_low();

    // If all tests pass
    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to check reset behavior
  task reset_active();
    // Assert reset
    reset = 1;
    #10; // Wait for a clock cycle

    // Check internal states
    if (reg_addr !== 5'b00000) 
      $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared on reset");
    if (reg_read !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] reg_read not cleared on reset");
    if (reg_write !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] reg_write not cleared on reset");
    if (reg_dout !== 16'h0000) 
      $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared on reset");

    // Deassert reset
    reset = 0;
    #10; // Wait for a clock cycle
  endtask

  task reset_active_mdio_high();
    // Assert reset
    reset = 1;
    #10; // Wait for a clock cycle

    // Drive MDIO high
    // Check that MDIO is in high-impedance state
    if (mdio !== 1'bz) 
      $fatal(1, "FAIL: [REQ_RESET] MDIO not high-impedance during reset");

    // Deassert reset
    reset = 0;
    #10; // Wait for a clock cycle
  endtask

  task reset_active_mdio_low();
    // Assert reset
    reset = 1;
    #10; // Wait for a clock cycle

    // Drive MDIO low
    // Check that MDIO is in high-impedance state
    if (mdio !== 1'bz) 
      $fatal(1, "FAIL: [REQ_RESET] MDIO not high-impedance during reset");

    // Deassert reset
    reset = 0;
    #10; // Wait for a clock cycle
  endtask

endmodule
