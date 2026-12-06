module tb_REQ_PREAMBLE_DETECTION;

  // Parameters
  localparam DEV_ADDR = 5'b00001; // Example device address

  // DUT signals
  reg reset;
  reg mdc;
  reg [4:0] dev_addr;
  reg [15:0] reg_din;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  reg mdio_out;
  wire mdio;

  // Instantiate the DUT
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(DEV_ADDR),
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
  assign mdio = (mdio_out) ? 1'b0 : 1'bz; // Drive low for write, high-Z for read

  // Test procedure
  initial begin
    reset = 1;
    #10 reset = 0; // Release reset
    test_preamble_detection();
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end

  // Test preamble detection
  task test_preamble_detection;
    preamble_start();
    preamble_ones();
    start_bit_zero();
    start_bit_one();
    opcode_first_bit();
    opcode_second_bit();
    preamble_complete();
    interrupted_preamble();
    invalid_second_start_bit();
    write_opcode_first_bit();
    write_opcode_second_bit();
    invalid_read_opcode();
    invalid_write_opcode();
  endtask

  // Preamble start
  task preamble_start;
    begin
      mdio_out = 1; // Start with high
      @(posedge mdc); // Wait for clock edge
      if (dut.mdio_run !== 0) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Preamble start failed.");
    end
  endtask

  // Preamble ones
  task preamble_ones;
    begin
      repeat (32) begin
        mdio_out = 1; // Send 1
        @(posedge mdc); // Wait for clock edge
      end
      // Check if DUT is in the correct state
      @(posedge mdc); // Wait for the next clock edge
      if (dut.cnt_32 !== 32) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Preamble ones detection failed.");
    end
  endtask

  // Start bit zero
  task start_bit_zero;
    begin
      mdio_out = 0; // Send 0
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 33) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Start bit zero detection failed.");
    end
  endtask

  // Start bit one
  task start_bit_one;
    begin
      mdio_out = 1; // Send 1
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 34) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Start bit one detection failed.");
    end
  endtask

  // Opcode first bit
  task opcode_first_bit;
    begin
      mdio_out = 0; // Send first bit of opcode (write)
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 35) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Opcode first bit detection failed.");
    end
  endtask

  // Opcode second bit
  task opcode_second_bit;
    begin
      mdio_out = 1; // Send second bit of opcode (write)
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 36) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Opcode second bit detection failed.");
    end
  endtask

  // Preamble complete
  task preamble_complete;
    begin
      // Check if DUT has completed preamble detection
      @(posedge mdc); // Wait for clock edge
      if (dut.cnt_32 !== 37) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Preamble complete detection failed.");
    end
  endtask

  // Interrupted preamble
  task interrupted_preamble;
    begin
      mdio_out = 1; // Start sending 1s
      repeat (10) begin
        @(posedge mdc); // Wait for clock edge
      end
      mdio_out = 0; // Interrupt with a 0
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 10) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Interrupted preamble detection failed.");
    end
  endtask

  // Invalid second start bit
  task invalid_second_start_bit;
    begin
      mdio_out = 1; // Send 1
      @(posedge mdc); // Wait for clock edge
      mdio_out = 0; // Send invalid second start bit
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 11) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Invalid second start bit detection failed.");
    end
  endtask

  // Write opcode first bit
  task write_opcode_first_bit;
    begin
      mdio_out = 0; // Send first bit of write opcode
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 12) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write opcode first bit detection failed.");
    end
  endtask

  // Write opcode second bit
  task write_opcode_second_bit;
    begin
      mdio_out = 1; // Send second bit of write opcode
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 13) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write opcode second bit detection failed.");
    end
  endtask

  // Invalid read opcode
  task invalid_read_opcode;
    begin
      mdio_out = 1; // Send invalid read opcode
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 14) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Invalid read opcode detection failed.");
    end
  endtask

  // Invalid write opcode
  task invalid_write_opcode;
    begin
      mdio_out = 0; // Send invalid write opcode
      @(posedge mdc); // Wait for clock edge
      // Check if DUT is in the correct state
      if (dut.cnt_32 !== 15) 
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Invalid write opcode detection failed.");
    end
  endtask

endmodule
