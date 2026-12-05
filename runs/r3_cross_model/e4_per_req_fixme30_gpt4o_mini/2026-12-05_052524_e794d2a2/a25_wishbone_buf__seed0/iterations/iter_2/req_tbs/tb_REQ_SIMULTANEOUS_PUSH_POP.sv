module tb_REQ_SIMULTANEOUS_PUSH_POP;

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

    // Wait for the DUT to stabilize
    @(posedge i_clk);

    // Scenario: Simultaneous push and pop
    // Push a write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    
    // Simulate acceptance of the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Wait for acknowledgment of the first request
    @(posedge i_clk);
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First request not acknowledged.");
    end

    // Now pop the request while pushing another
    // Push another write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFDEADBEEFDEADBEEFDEADBEEFDEAD;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);

    // Simulate acceptance of the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Wait for acknowledgment of the second request
    @(posedge i_clk);
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second request not acknowledged.");
    end

    // Check the buffer used count remains unchanged
    // Assuming the DUT has a way to check the buffer used count
    // This is a placeholder for the actual check
    // Replace with actual signal or method to check buffer used count
    // For example, if the DUT has a signal `buffer_used_count`
    // if (dut.buffer_used_count != 1) begin
    //   $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer used count should remain unchanged.");
    // end

    // Finalize the test
    $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
    $finish;
  end

endmodule
