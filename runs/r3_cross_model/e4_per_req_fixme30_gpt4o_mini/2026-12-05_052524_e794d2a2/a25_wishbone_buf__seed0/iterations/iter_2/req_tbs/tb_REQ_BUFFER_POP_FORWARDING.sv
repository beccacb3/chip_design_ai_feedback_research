module tb_REQ_BUFFER_POP_FORWARDING;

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
    // Initialize signals
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;

    // Test pop_buffered_request
    // Step 1: Write a request to the buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_req = 0; // Clear request

    // Step 2: Simulate acceptance of the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Check if the request is buffered
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== i_wdata || o_be !== i_be || o_addr !== i_addr) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Output mismatch after buffering.");
    end

    // Step 4: Simulate acknowledgment of the buffered request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 6: Check acknowledgment
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Acknowledgment not received.");
    end

    // Step 7: Check if the buffer is now empty
    @(posedge i_clk);
    if (o_valid !== 0) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Buffer not empty after acknowledgment.");
    end

    // Test pop_with_multiple_buffered
    // Step 1: Write two requests to the buffer
    for (int i = 0; i < 2; i++) begin
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF + i;
      i_be = 16'hFFFF;
      i_addr = 32'h00000001 + i;
      @(posedge i_clk);
      i_req = 0; // Clear request
      @(posedge i_clk);
    end

    // Step 2: Simulate acceptance of the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Check if the first request is buffered
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF || o_be !== 16'hFFFF || o_addr !== 32'h00000001) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: First output mismatch.");
    end

    // Step 4: Acknowledge the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 6: Check acknowledgment for the first request
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment not received for first request.");
    end

    // Step 7: Check if the second request is now valid
    @(posedge i_clk);
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF + 1 || o_be !== 16'hFFFF || o_addr !== 32'h00000002) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Second output mismatch.");
    end

    // Step 8: Acknowledge the second request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 9: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 10: Check acknowledgment for the second request
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment not received for second request.");
    end

    // Step 11: Ensure buffer is empty after processing both requests
    @(posedge i_clk);
    if (o_valid !== 0) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Buffer not empty after processing all requests.");
    end

    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    $finish;
  end

endmodule
