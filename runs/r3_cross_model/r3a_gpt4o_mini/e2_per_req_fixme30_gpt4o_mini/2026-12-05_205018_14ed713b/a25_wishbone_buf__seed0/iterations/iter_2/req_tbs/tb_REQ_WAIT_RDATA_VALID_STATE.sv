module tb_REQ_WAIT_RDATA_VALID_STATE;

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

    // Test case: Wait for read data valid flag to be set and cleared
    // Step 1: Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_0001; // Example address
    @(posedge i_clk);
    
    // Step 2: Check that the DUT acknowledges the request
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_valid || !o_write || (o_addr !== i_addr)) begin
      $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Initial read request not processed correctly.");
    end

    // Step 3: Simulate the bus accepting the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 4: Check that wait_rdata_valid is set (this is internal, check o_valid)
    @(posedge i_clk); // Wait for the next clock cycle
    if (!o_valid) begin
      $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid not set after read request accepted.");
    end

    // Step 5: Simulate valid read data coming back
    i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Example data
    i_rdata_valid = 1;
    @(posedge i_clk); // Wait for the next clock cycle

    // Step 6: Check that the output read data is correct
    if (o_rdata !== i_rdata) begin
      $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Output read data does not match expected value.");
    end

    // Step 7: Check that wait_rdata_valid is cleared
    i_rdata_valid = 0;
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_valid) begin
      $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid not cleared after read data valid.");
    end

    // Step 8: Complete the test
    $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
    $finish;
  end

endmodule
