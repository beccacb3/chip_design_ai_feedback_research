module tb_REQ_ACKNOWLEDGMENT_GENERATION;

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
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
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

    // Test 1: Acknowledge direct write
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk); // Wait for next clock cycle
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write not asserted");
    end

    // Test 2: Acknowledge read data valid
    @(posedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    @(posedge i_clk);
    i_rdata_valid = 0; // Reset read data valid
    @(posedge i_clk); // Wait for next clock cycle
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid not asserted");
    end

    // Test 3: Acknowledge owed pop
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_accepted = 0; // Reset acceptance
    // Simulate pop of the previous write
    @(posedge i_clk);
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop not asserted");
    end

    // End of tests
    $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
    $finish;
  end

endmodule
