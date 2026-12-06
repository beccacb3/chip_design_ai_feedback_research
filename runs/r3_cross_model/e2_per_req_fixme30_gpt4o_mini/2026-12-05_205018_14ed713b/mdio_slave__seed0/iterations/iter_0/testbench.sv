`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to simulate read opcode second bit
  task read_opcode_second_bit();
    // Simulate sending the read opcode
    @(posedge mdc);
    mdio_out = READ_OPCODE[1]; // Send first bit
    @(posedge mdc);
    mdio_out = READ_OPCODE[0]; // Send second bit
    // Check reg_read is asserted
    @(posedge mdc);
    if (!reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit failed"); end
  endtask

  // Task to simulate read turnaround high
  task read_turnaround_high();
    // Simulate turnaround
    @(posedge mdc);
    mdio_out = 1'bz; // High impedance
    // Check reg_read is still asserted
    @(posedge mdc);
    if (!reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high failed"); end
  endtask

  // Task to simulate read turnaround invalid
  task read_turnaround_invalid();
    // Simulate invalid turnaround
    @(posedge mdc);
    mdio_out = 1'b0; // Drive low instead of high impedance
    // Check reg_read is not asserted
    @(posedge mdc);
    if (reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_invalid failed"); end
  endtask

  // Task to simulate read turnaround drive zero
  task read_turnaround_drive_zero();
    // Simulate valid turnaround
    @(posedge mdc);
    mdio_out = 1'b0; // Drive low
    // Check reg_read is not asserted
    @(posedge mdc);
    if (reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero failed"); end
  endtask

  // Task to simulate read load zero
  task read_load_zero();
    // Load zero into reg_din
    reg_din = 16'h0000;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_dout matches
    @(posedge mdc);
    if (reg_dout !== reg_din) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_zero failed"); end
  endtask

  // Task to simulate read load ones
  task read_load_ones();
    // Load ones into reg_din
    reg_din = 16'hFFFF;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_dout matches
    @(posedge mdc);
    if (reg_dout !== reg_din) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_ones failed"); end
  endtask

  // Task to simulate read load mixed
  task read_load_mixed();
    // Load mixed data into reg_din
    reg_din = 16'h5A5A;
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_dout matches
    @(posedge mdc);
    if (reg_dout !== reg_din) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_mixed failed"); end
  endtask

  // Task to simulate read data bit one
  task read_data_bit_one();
    // Load data into reg_din
    reg_din = 16'hAAAA; // Example data
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_dout matches
    @(posedge mdc);
    if (reg_dout !== reg_din) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one failed"); end
  endtask

  // Task to simulate read data bit zero
  task read_data_bit_zero();
    // Load data into reg_din
    reg_din = 16'h5555; // Example data
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_dout matches
    @(posedge mdc);
    if (reg_dout !== reg_din) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero failed"); end
  endtask

  // Task to simulate read signal asserted
  task read_signal_asserted();
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_read is asserted
    @(posedge mdc);
    if (!reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted failed"); end
  endtask

  // Task to simulate read completion
  task read_completion();
    // Simulate read operation
    @(posedge mdc);
    mdio_out = reg_din[15]; // Send MSB
    // Check reg_read is deasserted after completion
    @(posedge mdc);
    if (reg_read) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion failed"); end
  endtask

  // Task to simulate idle driver disabled
  task idle_driver_disabled();
    // Simulate idle state
    @(posedge mdc);
    mdio_out = 1'bz; // High impedance
    // Check mdio is not driven
    @(posedge mdc);
    if (mdio !== 1'bz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled failed"); end
  endtask

endmodule

// ===== Requirement Group: REQ_FRAME_COUNTER =====
module tb_REQ_FRAME_COUNTER;
    reg __req_done = 1'b0;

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
    dev_addr = DEVICE_ADDR;
    reg_din = 16'hABCD; // Example data to write
    #10 reset = 0; // Release reset
    #10 reset = 1; // Assert reset again to initialize DUT

    // Test scenarios
    test_counter_enabled();
    test_counter_disabled();
    test_preamble_terminal_count();
    test_read_phy_terminal_count();
    test_write_phy_terminal_count();
    test_read_register_terminal_count();
    test_write_register_terminal_count();
    test_read_data_terminal_count();
    test_write_data_terminal_count();

    $display("PASS: [REQ_FRAME_COUNTER]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test counter enabled
  task test_counter_enabled();
    // Simulate a valid MDIO frame with address matching
    @(posedge mdc);
    dev_addr = DEVICE_ADDR; // Set device address
    // Simulate preamble and address phase
    // Assuming 32 bits frame: 16 bits for address, 16 bits for data
    // Simulate the MDIO frame transmission
    // Here we would need to drive the mdio line accordingly
    // For simplicity, we will assume the DUT handles this correctly
    // Check counter value after the frame
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after valid frame."); end
    end
  endtask

  // Task to test counter disabled
  task test_counter_disabled();
    // Simulate a reset condition
    reset = 1;
    #10 reset = 0; // Release reset
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 after reset."); end
    end
  endtask

  // Task to test preamble terminal count
  task test_preamble_terminal_count();
    // Simulate preamble
    // Assuming preamble is 32 bits
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter should be 0 during preamble."); end
    end
  endtask

  // Task to test read PHY terminal count
  task test_read_phy_terminal_count();
    // Simulate read PHY operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read PHY operation."); end
    end
  endtask

  // Task to test write PHY terminal count
  task test_write_phy_terminal_count();
    // Simulate write PHY operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write PHY operation."); end
    end
  endtask

  // Task to test read register terminal count
  task test_read_register_terminal_count();
    // Simulate read register operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read register operation."); end
    end
  endtask

  // Task to test write register terminal count
  task test_write_register_terminal_count();
    // Simulate write register operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write register operation."); end
    end
  endtask

  // Task to test read data terminal count
  task test_read_data_terminal_count();
    // Simulate read data operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after read data operation."); end
    end
  endtask

  // Task to test write data terminal count
  task test_write_data_terminal_count();
    // Simulate write data operation
    // Check counter value
    @(posedge mdc);
    if (dut.cnt_32 !== 32) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter did not reach 32 after write data operation."); end
    end
  endtask

endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_FRAME_COUNTER u_REQ_FRAME_COUNTER();

    initial begin
        wait (u_REQ_READ_OPERATION.__req_done && u_REQ_FRAME_COUNTER.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
