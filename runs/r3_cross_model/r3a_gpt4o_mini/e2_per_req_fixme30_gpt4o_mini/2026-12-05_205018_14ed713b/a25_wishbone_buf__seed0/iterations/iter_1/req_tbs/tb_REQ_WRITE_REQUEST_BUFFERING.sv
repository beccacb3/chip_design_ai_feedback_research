module tb_REQ_WRITE_REQUEST_BUFFERING;

  // Parameters
  localparam ADDR_WIDTH = 32;
  localparam DATA_WIDTH = 128;
  localparam BE_WIDTH = 16;

  // DUT signals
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

    // Test scenarios
    test_write_request_with_buffer_space();
    test_write_request_buffer_one_slot();
    test_write_request_buffer_full();
    test_buffered_read_request();
    test_buffered_write_request();

    $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
    $finish;
  end

  // Task to test write request with buffer space
  task test_write_request_with_buffer_space();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check outputs
    @(posedge i_clk); // Wait for the DUT to process
    if (o_ack !== 1) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged when buffer has space.");
    
    // Reset request
    i_req = 0;
    @(posedge i_clk);
  endtask

  // Task to test write request when buffer has one slot
  task test_write_request_buffer_one_slot();
    // Prepare first write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check outputs
    @(posedge i_clk); // Wait for the DUT to process
    if (o_ack !== 1) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write request not acknowledged.");

    // Prepare second write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check outputs
    @(posedge i_clk); // Wait for the DUT to process
    if (o_ack !== 1) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write request not acknowledged when buffer has one slot.");
    
    // Reset request
    i_req = 0;
    @(posedge i_clk);
  endtask

  // Task to test write request when buffer is full
  task test_write_request_buffer_full();
    // Prepare first write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000004;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Prepare second write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    i_be = 16'hFFFF;
    i_addr = 32'h00000005;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Prepare third write request (should not be accepted)
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000006;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 0; // No acceptance

    // Check outputs
    @(posedge i_clk); // Wait for the DUT to process
    if (o_ack !== 0) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third write request acknowledged when buffer is full.");
    
    // Reset request
    i_req = 0;
    @(posedge i_clk);
  endtask

  // Task to test buffered read request
  task test_buffered_read_request();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000007;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Prepare read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h00000008;

    // Simulate clock cycles
    @(posedge i_clk);
    i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF; // Simulated read data
    i_rdata_valid = 1; // Simulate valid read data

    // Check outputs
    @(posedge i_clk); // Wait for the DUT to process
    if (o_rdata !== i_rdata) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read data mismatch.");

    // Check acknowledgment
    if (o_ack !== 1) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not acknowledged.");

    // Reset request
    i_req = 0;
    @(posedge i_clk);
  endtask

  // Task to test buffered write request
  task test_buffered_write_request();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000009;

    // Simulate clock cycles
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check acknowledgment
    @(posedge i_clk); // Wait for the DUT to process
    if (o_ack !== 1) 
      $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Buffered write request not acknowledged.");

    // Reset request
    i_req = 0;
    @(posedge i_clk);
  endtask

endmodule
