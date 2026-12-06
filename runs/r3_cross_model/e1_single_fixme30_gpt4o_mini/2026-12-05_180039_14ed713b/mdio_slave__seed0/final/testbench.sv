module tb_mdio_slave;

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
  reg mdio_out; // Output for mdio
  wire mdio_in; // Input for mdio
  assign mdio = (mdio_out) ? mdio_out : 1'bz; // Tri-state control for mdio

  // Instantiate the DUT
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio_in),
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
    dev_addr = DEVICE_ADDR;
    reg_din = 16'h0000;

    // Hold reset for a sufficient time
    #10 reset = 0;

    // Test 1: Address Match and Write Operation
    perform_write(DEVICE_ADDR, 5'b00010, 16'hABCD); // Write to register 2
    #10; // Wait for processing
    check_register(5'b00010, 16'hABCD);

    // Test 2: Address Match and Read Operation
    perform_read(DEVICE_ADDR, 5'b00010); // Read from register 2
    #10; // Wait for processing
    check_read(5'b00010, 16'hABCD);

    // Test 3: Address Mismatch
    perform_write(5'b00011, 5'b00010, 16'h1234); // Write to register 2 with wrong address
    #10; // Wait for processing
    check_register(5'b00010, 16'hABCD); // Should remain unchanged

    // Test 4: Reset Functionality
    reset = 1;
    #10 reset = 0;
    #10; // Wait for processing
    check_register(5'b00010, 16'hABCD); // Should still be unchanged after reset

    // Test 5: Multiple Writes and Reads
    perform_write(DEVICE_ADDR, 5'b00001, 16'hFFFF); // Write to register 1
    #10; // Wait for processing
    check_register(5'b00001, 16'hFFFF);
    perform_read(DEVICE_ADDR, 5'b00001); // Read from register 1
    #10; // Wait for processing
    check_read(5'b00001, 16'hFFFF);

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to perform a write operation
  task perform_write(input [4:0] addr, input [4:0] reg_addr, input [15:0] data);
    integer i;
    begin
      // Simulate the write operation
      @(negedge mdc);
      mdio_out = addr; // Send address
      for (i = 0; i < 5; i++) @(negedge mdc); // Wait for address bits
      mdio_out = reg_addr; // Send register address
      for (i = 0; i < 5; i++) @(negedge mdc); // Wait for register bits
      mdio_out = data[15]; // Send MSB of data
      for (i = 0; i < 15; i++) begin
        @(negedge mdc);
        mdio_out = data[14-i]; // Send remaining data bits
      end
      mdio_out = 1'bz; // Release MDIO
      @(posedge mdc); // Wait for the next clock edge
    end
  endtask

  // Task to perform a read operation
  task perform_read(input [4:0] addr, input [4:0] reg_addr);
    integer i;
    begin
      // Simulate the read operation
      @(negedge mdc);
      mdio_out = addr; // Send address
      for (i = 0; i < 5; i++) @(negedge mdc); // Wait for address bits
      mdio_out = reg_addr; // Send register address
      for (i = 0; i < 5; i++) @(negedge mdc); // Wait for register bits
      mdio_out = 1'bz; // Release MDIO for read
      for (i = 0; i < 16; i++) @(posedge mdc); // Wait for data bits
    end
  endtask

  // Task to check the register value
  task check_register(input [4:0] reg_addr, input [15:0] expected_value);
    if (reg_dout !== expected_value) begin
      $fatal(1, "FAIL: Register %0d expected %h but got %h", reg_addr, expected_value, reg_dout);
    end
  endtask

  // Task to check the read value
  task check_read(input [4:0] reg_addr, input [15:0] expected_value);
    if (reg_dout !== expected_value) begin
      $fatal(1, "FAIL: Read from Register %0d expected %h but got %h", reg_addr, expected_value, reg_dout);
    end
  endtask

endmodule
