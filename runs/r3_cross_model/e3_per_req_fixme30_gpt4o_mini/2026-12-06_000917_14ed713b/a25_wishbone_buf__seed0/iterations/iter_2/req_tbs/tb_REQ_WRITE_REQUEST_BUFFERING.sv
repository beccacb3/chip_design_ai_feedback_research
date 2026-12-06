module tb_REQ_WRITE_REQUEST_BUFFERING;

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
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .i_accepted(i_accepted),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid)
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

    // Test: write_request_with_buffer_space
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_req = 0; // Release request
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_ack) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Expected o_ack to be high after write request accepted.");

    // Test: write_request_buffer_one_slot
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFCAFEDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_req = 0; // Release request
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_ack) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Expected o_ack to be high after second write request accepted.");

    // Test: write_request_buffer_full
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCAFEBABEDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;
    @(posedge i_clk);
    i_req = 0; // Release request
    // Simulate that the buffer is full by not accepting the request
    @(posedge i_clk);
    if (o_ack) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Expected o_ack to be low when buffer is full.");

    // Allow time for the buffer to process previous requests
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance of first request
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_ack) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Expected o_ack to be high after first buffered write request accepted.");

    // Test: buffered_read_request
    @(posedge i_clk);
    i_req = 1;
    i_write = 0; // Read request
    i_addr = 32'h00000001; // Address of the first write
    @(posedge i_clk);
    i_req = 0; // Release request
    i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Simulated read data
    i_rdata_valid = 1; // Indicate read data is valid
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_rdata !== i_rdata) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read data mismatch.");

    // Test: buffered_write_request
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFCAFEDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_req = 0; // Release request
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_ack) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Expected o_ack to be high after buffered write request accepted.");

    // End of tests
    $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
    $finish;
  end

endmodule
