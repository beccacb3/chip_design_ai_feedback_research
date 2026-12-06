module tb_REQ_WRITE_OPERATION;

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
  reg mdio_out; // Output driver for MDIO
  wire mdio; // Tri-state MDIO line

  // Instantiate the DUT
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(DEVICE_ADDR),
    .reg_addr(reg_addr),
    .reg_read(reg_read),
    .reg_write(reg_write),
    .reg_dout(reg_dout),
    .reg_din(reg_din)
  );

  // Assign output driver to MDIO
  assign mdio = mdio_out ? 1'b0 : 1'bz; // Drive low or high-impedance

  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc; // 10 time units clock period
  end

  // Test procedure
  initial begin
    reset = 1;
    #10 reset = 0; // Release reset
    #10;

    // Test scenarios
    write_operation(16'hA5A5, 5'b00000); // Test with a specific value
    write_operation(16'h0000, 5'b00000); // Test with zero
    write_operation(16'hFFFF, 5'b00000); // Test with all ones
    write_operation(16'h5A5A, 5'b00000); // Test with mixed values

    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end

  // Task to perform a write operation
  task write_operation(input [15:0] data, input [4:0] reg_addr_input);
    integer i;
    reg [15:0] expected_data;

    // Prepare expected data
    expected_data = data;

    // Simulate write operation
    @(negedge mdc); // Wait for mdc falling edge
    drive_mdio(1'b0); // Start with write opcode (01)
    drive_mdio(1'b0); // Write opcode bit 0
    drive_mdio(1'b1); // Write opcode bit 1

    // Drive device address
    for (i = 4; i >= 0; i--) begin
      drive_mdio(DEVICE_ADDR[i]);
    end

    // Drive register address
    for (i = 4; i >= 0; i--) begin
      drive_mdio(reg_addr_input[i]); // Register address
    end

    // Drive data bits
    for (i = 15; i >= 0; i--) begin
      drive_mdio(expected_data[i]);
    end

    // Check reg_write signal
    @(negedge mdc); // Wait for mdc falling edge
    if (!reg_write) begin
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_signal_asserted failed");
    end

    // Delay to allow reg_dout to settle
    @(negedge mdc); // Wait for mdc falling edge
    #10; // Allow time for reg_dout to update

    // Check reg_dout output
    if (reg_dout !== expected_data) begin
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_complete failed, expected %h, got %h", expected_data, reg_dout);
    end
  endtask

  // Task to drive MDIO line
  task drive_mdio(input reg value);
    begin
      mdio_out = value; // Drive MDIO low for write
      #10; // Hold value for a clock cycle
      mdio_out = 1'bz; // Release MDIO to high impedance
      #10; // Wait for next clock edge
    end
  endtask

endmodule
