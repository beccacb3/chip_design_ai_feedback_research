module tb_REQ_READ_OPERATION;

  // Parameters
  localparam DEVICE_ADDR = 5'b00001; // Example device address
  localparam REG_ADDR = 5'b00010;     // Example register address
  localparam READ_OPCODE = 2'b10;     // Read operation opcode

  // DUT signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  tri  mdio; // Bidirectional signal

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

  // MDIO signal driving
  reg mdio_out;
  assign mdio = (reg_write) ? mdio_out : 1'bz; // Drive mdio when writing

  // Test procedure
  initial begin
    // Initialize signals
    reset = 1;
    dev_addr = DEVICE_ADDR;
    reg_din = 16'hABCD; // Example data to read
    #10 reset = 0; // Release reset

    // Test scenarios
    read_opcode_second_bit();
    read_turnaround_high();
    read_turnaround_invalid();
    read_turnaround_drive_zero();
    read_load_zero();
    read_load_ones();
    read_load_mixed();
    read_data_bit_one();
    read_data_bit_zero();
    read_signal_asserted();
    read_completion();
    idle_driver_disabled();

    $display("PASS: [REQ_READ_OPERATION]");
    $finish;
  end

  // Task to simulate read opcode second bit
  task read_opcode_second_bit();
    // Simulate sending the read opcode
    @(posedge mdc);
    mdio_out = READ_OPCODE[1]; // Send first bit
    @(posedge mdc);
    mdio_out = READ_OPCODE[0]; // Send second bit
    // Wait for the next clock cycle to check reg_read
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (!reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit failed");
  endtask

  // Task to simulate read turnaround high
  task read_turnaround_high();
    // Simulate turnaround
    @(posedge mdc);
    mdio_out = 1'bz; // High impedance
    // Check reg_read is still asserted
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (!reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high failed");
  endtask

  // Task to simulate read turnaround invalid
  task read_turnaround_invalid();
    // Simulate invalid turnaround
    @(posedge mdc);
    mdio_out = 1'b0; // Drive low instead of high impedance
    // Check reg_read is not asserted
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_invalid failed");
  endtask

  // Task to simulate read turnaround drive zero
  task read_turnaround_drive_zero();
    // Simulate valid turnaround
    @(posedge mdc);
    mdio_out = 1'b0; // Drive low
    // Check reg_read is not asserted
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero failed");
  endtask

  // Task to simulate read load zero
  task read_load_zero();
    // Load zero into reg_din
    reg_din = 16'h0000;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_dout
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_dout !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_zero failed");
  endtask

  // Task to simulate read load ones
  task read_load_ones();
    // Load ones into reg_din
    reg_din = 16'hFFFF;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_dout
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_dout !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_ones failed");
  endtask

  // Task to simulate read load mixed
  task read_load_mixed();
    // Load mixed data into reg_din
    reg_din = 16'h5A5A;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_dout
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_dout !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_mixed failed");
  endtask

  // Task to simulate read data bit one
  task read_data_bit_one();
    // Load data into reg_din
    reg_din = 16'hAAAA; // Example data
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_dout
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_dout !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one failed");
  endtask

  // Task to simulate read data bit zero
  task read_data_bit_zero();
    // Load data into reg_din
    reg_din = 16'h5555; // Example data
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_dout
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_dout !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero failed");
  endtask

  // Task to simulate read signal asserted
  task read_signal_asserted();
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycle to check reg_read
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (!reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted failed");
  endtask

  // Task to simulate read completion
  task read_completion();
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Wait for the next clock cycles to check reg_read
    @(posedge mdc);
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (reg_read) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion failed");
  endtask

  // Task to simulate idle driver disabled
  task idle_driver_disabled();
    // Simulate idle state
    @(posedge mdc);
    mdio_out = 1'bz; // High impedance
    // Check mdio is not driven
    @(posedge mdc);
    #1; // Small delay to allow DUT to process
    if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled failed");
  endtask

endmodule
