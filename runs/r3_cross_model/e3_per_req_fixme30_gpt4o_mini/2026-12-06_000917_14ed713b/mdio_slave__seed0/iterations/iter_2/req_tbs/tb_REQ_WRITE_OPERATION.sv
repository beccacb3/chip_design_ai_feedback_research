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
  tri  mdio; // Bidirectional signal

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

  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc; // 10 time units clock period
  end

  // MDIO signal control
  reg [15:0] write_data;
  reg [4:0] write_reg_addr;
  reg write_enable;

  // Drive MDIO signal
  assign mdio = (write_enable) ? write_data[15] : 1'bz; // Drive MDIO when writing

  // Test procedure
  initial begin
    reset = 1;
    write_enable = 0;
    #10 reset = 0; // Release reset

    // Test scenarios
    write_operation(16'hA5A5, 5'b00010); // Valid write
    write_operation(16'h0000, 5'b00011); // Write zero
    write_operation(16'hFFFF, 5'b00100); // Write ones
    write_operation(16'h5A5A, 5'b00101); // Write mixed

    // End of tests
    $display("PASS: [REQ_WRITE_OPERATION]");
    $finish;
  end

  // Task to perform a write operation
  task write_operation(input [15:0] data, input [4:0] reg_addr);
    integer i;
    begin
      write_data = data;
      write_reg_addr = reg_addr;
      write_enable = 1;

      // Simulate the write operation
      for (i = 0; i < 16; i = i + 1) begin
        #10; // Wait for clock edge
        write_data = {write_data[14:0], 1'b0}; // Shift left
      end

      // Disable write after shifting
      write_enable = 0;
      #10; // Wait for the last clock edge

      // Check for write signal assertion
      if (reg_write !== 1) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_signal not asserted after write operation");
      end
      
      // Check if reg_dout matches the written data
      if (reg_dout !== data) begin
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout does not match written data");
      end

      // Check for invalid turnaround bits
      check_turnaround_bits();
    end
  endtask

  // Task to check write signal assertion and turnaround bits
  task check_turnaround_bits();
    // Check for invalid first turnaround bit
    #10; // Wait for the next clock edge
    if (mdio !== 1'bz) begin
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] invalid first turnaround bit");
    end

    // Check for invalid second turnaround bit
    #10; // Wait for the next clock edge
    if (mdio !== 1'bz) begin
      $fatal(1, "FAIL: [REQ_WRITE_OPERATION] invalid second turnaround bit");
    end
  endtask

endmodule
