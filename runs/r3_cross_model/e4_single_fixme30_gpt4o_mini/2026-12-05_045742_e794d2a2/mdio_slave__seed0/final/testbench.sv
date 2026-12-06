module tb_mdio_slave;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Example device address

  // DUT Signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  wire mdio; // Changed to wire for inout port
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

  // Task to reset DUT
  task reset_dut;
    begin
      reset = 1;
      #10;
      reset = 0;
      #10;
    end
  endtask

  // Task to perform a write operation
  task write_operation(input [4:0] addr, input [15:0] data);
    begin
      // Send preamble
      send_preamble();
      // Send address
      send_address(addr);
      // Send write opcode
      send_opcode(1'b0);
      // Send data
      send_data(data);
      // Check write completion
      check_write_completion(data);
    end
  endtask

  // Task to perform a read operation
  task read_operation(input [4:0] addr);
    begin
      // Send preamble
      send_preamble();
      // Send address
      send_address(addr);
      // Send read opcode
      send_opcode(1'b1);
      // Check read data
      check_read_data();
    end
  endtask

  // Task to send preamble
  task send_preamble;
    begin
      // Send 32 ones
      for (int i = 0; i < 32; i++) begin
        @(posedge mdc);
        mdio_out = 1'b1; // Drive MDIO high
      end
      // Send start bit (01)
      @(posedge mdc);
      mdio_out = 1'b0; // Start bit 0
      @(posedge mdc);
      mdio_out = 1'b1; // Start bit 1
    end
  endtask

  // Task to send address
  task send_address(input [4:0] addr);
    begin
      for (int i = 4; i >= 0; i--) begin
        @(posedge mdc);
        mdio_out = addr[i]; // Drive MDIO with address bits
      end
    end
  endtask

  // Task to send opcode
  task send_opcode(input bit is_read);
    begin
      @(posedge mdc);
      mdio_out = is_read; // Read or Write opcode
      @(posedge mdc);
      mdio_out = 1'b0; // Second bit of opcode
    end
  endtask

  // Task to send data
  task send_data(input [15:0] data);
    begin
      for (int i = 15; i >= 0; i--) begin
        @(posedge mdc);
        mdio_out = data[i]; // Drive MDIO with data bits
      end
    end
  endtask

  // Task to check write completion
  task check_write_completion(input [15:0] expected_data);
    begin
      @(posedge mdc);
      if (!reg_write) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write operation not completed.");
      end
      if (reg_dout !== expected_data) begin
        $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Data mismatch. Expected: %h, Got: %h", expected_data, reg_dout);
      end
    end
  endtask

  // Task to check read data
  task check_read_data;
    begin
      @(posedge mdc);
      if (!reg_read) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read operation not completed.");
      end
      if (reg_dout !== reg_din) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Data mismatch. Expected: %h, Got: %h", reg_din, reg_dout);
      end
    end
  endtask

  // Drive mdio based on mdio_out
  assign mdio = (mdio_out) ? 1'bz : 1'b0; // Tri-state buffer logic

  // Test sequence
  initial begin
    dev_addr = DEV_ADDR;
    reset_dut();

    // Test write operation
    reg_din = 16'hA5A5; // Set expected data for write
    write_operation(5'b00001, reg_din);

    // Test read operation
    read_operation(5'b00001);

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
