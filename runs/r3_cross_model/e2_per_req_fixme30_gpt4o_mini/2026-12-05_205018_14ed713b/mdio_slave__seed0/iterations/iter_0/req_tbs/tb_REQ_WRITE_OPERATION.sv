module tb_REQ_WRITE_OPERATION;

  // Parameters
  localparam DEVICE_ADDR = 5'b00001; // Example device address

  // DUT Signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  tri mdio; // Bidirectional signal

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
    reg_din = 16'h0000; // Initialize reg_din
    #10 reset = 0; // Release reset
    #10;

    // Test scenarios
    write_opcode_detected();
    write_data_shift(16'hA5A5);
    write_data_shift_zero();
    write_complete(16'hA5A5);
    write_signal_asserted();
    write_turnaround_first_bit();
    write_turnaround_second_bit();
    invalid_first_turnaround_bit();
    invalid_second_turnaround_bit();
    write_complete_zero();
    write_complete_ones();
    write_complete_mixed();
    write_driver_disabled();

    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end

  // Task to simulate write opcode detection
  task write_opcode_detected();
    // Simulate the MDIO write opcode (01)
    drive_mdio(2'b01);
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_opcode_detected failed");
  endtask

  // Task to simulate data shifting
  task write_data_shift(input logic [15:0] data);
    drive_mdio(data);
    #10;
    if (reg_dout !== data) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_data_shift failed");
  endtask

  // Task to simulate shifting zero data
  task write_data_shift_zero();
    drive_mdio(16'h0000);
    #10;
    if (reg_dout !== 16'h0000) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_data_shift_zero failed");
  endtask

  // Task to check write completion
  task write_complete(input logic [15:0] expected_data);
    drive_mdio(expected_data);
    #10;
    if (reg_dout !== expected_data) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_complete failed");
  endtask

  // Task to assert write signal
  task write_signal_asserted();
    drive_mdio(16'hA5A5);
    #10;
    if (!reg_write) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_signal_asserted failed");
  endtask

  // Task to simulate first bit of turnaround
  task write_turnaround_first_bit();
    drive_mdio(16'hA5A5);
    #10;
    if (mdio !== 1'bZ) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] invalid first turnaround bit");
  endtask

  // Task to simulate second bit of turnaround
  task write_turnaround_second_bit();
    drive_mdio(16'hA5A5);
    #10;
    if (mdio !== 1'bZ) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] invalid second turnaround bit");
  endtask

  // Task to check write completion with zero
  task write_complete_zero();
    drive_mdio(16'h0000);
    #10;
    if (reg_dout !== 16'h0000) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_complete_zero failed");
  endtask

  // Task to check write completion with ones
  task write_complete_ones();
    drive_mdio(16'hFFFF);
    #10;
    if (reg_dout !== 16'hFFFF) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_complete_ones failed");
  endtask

  // Task to check write completion with mixed data
  task write_complete_mixed();
    drive_mdio(16'h5A5A);
    #10;
    if (reg_dout !== 16'h5A5A) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_complete_mixed failed");
  endtask

  // Task to disable write driver
  task write_driver_disabled();
    drive_mdio(16'hA5A5);
    #10;
    if (mdio !== 1'bZ) 
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_driver_disabled failed");
  endtask

  // Task to drive MDIO line
  task drive_mdio(input logic [15:0] data);
    integer i;
    for (i = 15; i >= 0; i--) begin
      mdio = data[i];
      #10; // Wait for clock edge
    end
    mdio = 1'bZ; // Release MDIO line
  endtask

endmodule
