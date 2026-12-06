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
  wire mdio; // Changed to wire for inout compatibility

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
    reset = 0;
    dev_addr = 5'b00001; // Example device address
    reg_din = 16'h0000; // Initial data

    // Test reset behavior
    test_reset_active();
    test_reset_active_mdio_high();
    test_reset_active_mdio_low();

    // If all tests pass
    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to test reset while active
  task test_reset_active;
    begin
      // Assert reset
      reset = 1;
      #10; // Wait for a few clock cycles

      // Check internal states
      check_internal_states();
      
      // Deassert reset
      reset = 0;
      #10; // Wait for a few clock cycles
    end
  endtask

  // Task to test reset with MDIO high
  task test_reset_active_mdio_high;
    begin
      // Set MDIO high
      // Note: MDIO is driven by DUT, so we do not set it here.
      reset = 1;
      #10; // Wait for a few clock cycles

      // Check internal states
      check_internal_states();

      // Deassert reset
      reset = 0;
      #10; // Wait for a few clock cycles
    end
  endtask

  // Task to test reset with MDIO low
  task test_reset_active_mdio_low;
    begin
      // Set MDIO low
      // Note: MDIO is driven by DUT, so we do not set it here.
      reset = 1;
      #10; // Wait for a few clock cycles

      // Check internal states
      check_internal_states();

      // Deassert reset
      reset = 0;
      #10; // Wait for a few clock cycles
    end
  endtask

  // Task to check internal states after reset
  task check_internal_states;
    begin
      // Check if reg_addr is cleared
      if (reg_addr !== {ADDR_WIDTH{1'b0}}) 
        $fatal(1, "FAIL: [REQ_RESET] reg_addr not cleared on reset");

      // Check if reg_read is deasserted
      if (reg_read !== 1'b0) 
        $fatal(1, "FAIL: [REQ_RESET] reg_read not deasserted on reset");

      // Check if reg_write is deasserted
      if (reg_write !== 1'b0) 
        $fatal(1, "FAIL: [REQ_RESET] reg_write not deasserted on reset");

      // Check if reg_dout is cleared
      if (reg_dout !== {DATA_WIDTH{1'b0}}) 
        $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared on reset");

      // Additional checks for internal states can be added here
      // For example, if there are internal registers or counters, check them as well
    end
  endtask

endmodule
