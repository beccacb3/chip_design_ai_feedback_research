module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;

  // Parameters
  localparam ADDR_WIDTH = 32;
  localparam DATA_WIDTH = 128;
  localparam BE_WIDTH = 16;

  // DUT Signals
  reg i_clk;
  reg i_req;
  reg i_write;
  reg [DATA_WIDTH-1:0] i_wdata;
  reg [BE_WIDTH-1:0] i_be;
  reg [ADDR_WIDTH-1:0] i_addr;
  reg i_accepted;
  reg [DATA_WIDTH-1:0] i_rdata;
  reg i_rdata_valid;

  wire [DATA_WIDTH-1:0] o_rdata;
  wire o_ack;
  wire o_valid;
  wire o_write;
  wire [DATA_WIDTH-1:0] o_wdata;
  wire [BE_WIDTH-1:0] o_be;
  wire [ADDR_WIDTH-1:0] o_addr;

  // Instantiate the DUT
  a25_wishbone_buf dut (
    .i_clk(i_clk),
    .i_req(i_req),
    .i_write(i_write),
    .i_wdata(i_wdata),
    .i_be(i_be),
    .i_addr(i_addr),
    .i_accepted(i_accepted),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid),
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr)
  );

  // Clock generation
  initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize inputs
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;

    // Test output from buffer
    test_output_from_buffer();

    // Test output direct write
    test_output_direct_write();

    // Test output direct read
    test_output_direct_read();

    // If all tests pass
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    $finish;
  end

  // Task to test output from buffer
  task test_output_from_buffer;
    begin
      // Write request to buffer
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
      i_be = 16'hFFFF;
      i_addr = 32'h00000001;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Second write request
      i_req = 1;
      i_wdata = 128'hBEEFDEADBEEFDEADBEEFDEADBEEFDEAD;
      i_addr = 32'h00000002;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Read request
      i_req = 1;
      i_write = 0; // Read
      i_addr = 32'h00000001;
      #10; // Wait for a clock edge
      i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Simulate read data
      i_rdata_valid = 1; // Indicate read data is valid
      #10; // Wait for a clock edge
      i_rdata_valid = 0; // Clear read data valid

      // Check outputs after sufficient delay
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output from buffer mismatch");
      if (o_write !== 0) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 0 for read");
      if (o_addr !== 32'h00000001) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for read");
      if (o_be !== 16'hFFFF) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable should be all ones for read");
    end
  endtask

  // Task to test output direct write
  task test_output_direct_write;
    begin
      // Prepare for direct write
      i_req = 1;
      i_write = 1; // Write
      i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
      i_be = 16'hFFFF;
      i_addr = 32'h00000003;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Check outputs
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'h0) // Expecting no read data for write
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Unexpected read data during write");
      if (o_write !== 1) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 1 for write");
      if (o_addr !== 32'h00000003) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for write");
      if (o_be !== 16'hFFFF) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable mismatch for write");
      if (o_wdata !== 128'hCAFEBABECAFEBABECAFEBABECAFEBABE) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write data mismatch");
    end
  endtask

  // Task to test output direct read
  task test_output_direct_read;
    begin
      // Prepare for direct read
      i_req = 1;
      i_write = 0; // Read
      i_addr = 32'h00000004;
      #10; // Wait for a clock edge
      i_rdata = 128'hBADC0FFEEDFACE; // Simulate read data
      i_rdata_valid = 1; // Indicate read data is valid
      #10; // Wait for a clock edge
      i_rdata_valid = 0; // Clear read data valid

      // Check outputs
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'hBADC0FFEEDFACE) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output read data mismatch");
      if (o_write !== 0) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 0 for read");
      if (o_addr !== 32'h00000004) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for read");
      if (o_be !== 16'hFFFF) 
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable should be all ones for read");
    end
  endtask

endmodule
