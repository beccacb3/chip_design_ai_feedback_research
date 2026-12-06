module tb_REQ_VALID_OUTPUT_CONTROL;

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

    // Wait for reset
    @(posedge i_clk);
    
    // Test valid_with_buffered
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid should be asserted.");

    // Test valid_with_new_request
    i_req = 1; i_write = 0; i_addr = 32'h00000002; // New read request
    @(posedge i_clk);
    i_rdata = 128'hCAFEBABE; i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid should be asserted.");

    // Test valid_suppressed_waiting_rdata
    i_req = 1; i_write = 1; i_wdata = 128'hBEEFCAFE; i_be = 16'hFFFF; i_addr = 32'h00000003;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid should be asserted.");

    // Wait for read data to be valid
    i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    
    // Check o_valid is still asserted
    if (!o_valid) 
      $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid should be asserted after read data valid.");

    // End of tests
    $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
    $finish;
  end

endmodule
