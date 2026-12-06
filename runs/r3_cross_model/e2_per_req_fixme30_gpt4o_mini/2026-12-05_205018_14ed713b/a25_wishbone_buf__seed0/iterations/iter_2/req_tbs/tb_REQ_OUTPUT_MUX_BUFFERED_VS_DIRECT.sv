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
    // Write request to buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check buffered output
    @(posedge i_clk);
    i_req = 0; // No new request
    @(posedge i_clk); // Wait for the DUT to process
    if (!o_valid || o_wdata !== i_wdata || o_write !== 1 || o_addr !== i_addr || o_be !== i_be) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer check failed");
    end

    // Test direct write output
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234567890ABCDEF1234567890ABCDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Wait for acknowledgment before checking outputs
    @(posedge o_ack); // Wait for DUT to acknowledge the write
    @(posedge i_clk); // Ensure outputs are stable
    if (!o_valid || o_wdata !== i_wdata || o_write !== 1 || o_addr !== i_addr || o_be !== i_be) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write check failed");
    end

    // Test direct read output
    i_req = 1;
    i_write = 0; // Read request
    i_addr = 32'h00000003;
    @(posedge i_clk);
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE; // Simulated read data
    i_rdata_valid = 1; // Indicate read data is valid
    @(posedge i_clk);
    i_rdata_valid = 0; // Reset read data valid

    // Check direct read output
    @(posedge i_clk); // Wait for the DUT to process
    if (!o_valid || o_addr !== i_addr || o_write !== 0 || o_be !== 16'hFFFF) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read check failed");
    end
    if (o_rdata !== i_rdata) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read data mismatch");
    end

    // If all checks pass
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    $finish;
  end

endmodule
