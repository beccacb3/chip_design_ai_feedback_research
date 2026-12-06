module tb_REQ_READ_OPERATION;

  // Parameters
  localparam DEVICE_ADDR = 5'b00001; // Example device address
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
  wire mdio; // Change to wire for inout compatibility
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
    forever #5 mdc = ~mdc; // 10 time units clock period
  end

  // Test procedure
  initial begin
    reset = 1;
    dev_addr = DEVICE_ADDR;
    reg_din = 16'hABCD; // Example data to read
    #10 reset = 0; // Release reset
    #10; // Wait for stabilization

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

  // Drive mdio based on control signals
  assign mdio = (reg_read) ? mdio_out : 1'bz; // High-Z when not driving

  // Task to simulate read opcode second bit
  task read_opcode_second_bit();
    mdio_out = 0; // Start of operation
    #10; // Wait for a clock cycle
    mdio_out = DEVICE_ADDR[4]; // Send MSB of device address
    #10;
    mdio_out = DEVICE_ADDR[3]; // Send next bit
    #10;
    mdio_out = DEVICE_ADDR[2]; // Send next bit
    #10;
    mdio_out = DEVICE_ADDR[1]; // Send next bit
    #10;
    mdio_out = DEVICE_ADDR[0]; // Send LSB
    #10;
    mdio_out = READ_OPCODE[1]; // Send second bit of opcode
    #10;
    if (reg_read !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted after opcode second bit");
  endtask

  // Task to simulate read turnaround high
  task read_turnaround_high();
    #10; // Wait for a clock cycle
    mdio_out = 1; // Turnaround period should be high
    #10;
    if (mdio !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not high during turnaround");
  endtask

  // Task to simulate read turnaround invalid
  task read_turnaround_invalid();
    #10; // Wait for a clock cycle
    mdio_out = 0; // Invalid state
    #10;
    if (mdio !== 0) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO incorrectly driven low during invalid turnaround");
  endtask

  // Task to simulate read turnaround drive zero
  task read_turnaround_drive_zero();
    #10; // Wait for a clock cycle
    mdio_out = 0; // Drive low
    #10;
    if (mdio !== 0) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not driven low during turnaround");
  endtask

  // Task to simulate read load zero
  task read_load_zero();
    reg_din = 16'h0000; // Load zero
    #10;
    mdio_out = reg_din[15]; // Drive the MSB
    #10;
    if (mdio !== 0) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not outputting zero for read load zero");
  endtask

  // Task to simulate read load ones
  task read_load_ones();
    reg_din = 16'hFFFF; // Load all ones
    #10;
    mdio_out = reg_din[15]; // Drive the MSB
    #10;
    if (mdio !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not outputting one for read load ones");
  endtask

  // Task to simulate read load mixed
  task read_load_mixed();
    reg_din = 16'h5A5A; // Load mixed data
    #10;
    mdio_out = reg_din[15]; // Drive the MSB
    #10;
    if (mdio !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not outputting mixed data correctly");
  endtask

  // Task to simulate read data bit one
  task read_data_bit_one();
    reg_din = 16'hABCD; // Load example data
    #10;
    mdio_out = reg_din[15]; // Drive the MSB
    #10;
    if (mdio !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not outputting data bit one correctly");
  endtask

  // Task to simulate read data bit zero
  task read_data_bit_zero();
    reg_din = 16'h0000; // Load zero
    #10;
    mdio_out = reg_din[15]; // Drive the MSB
    #10;
    if (mdio !== 0) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not outputting data bit zero correctly");
  endtask

  // Task to simulate read signal asserted
  task read_signal_asserted();
    #10;
    if (reg_read !== 1) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted during read operation");
  endtask

  // Task to simulate read completion
  task read_completion();
    #10;
    if (reg_read !== 0) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not deasserted after read completion");
  endtask

  // Task to simulate idle driver disabled
  task idle_driver_disabled();
    #10;
    if (mdio !== 1'bz) $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO not high-impedance when idle");
  endtask

endmodule
