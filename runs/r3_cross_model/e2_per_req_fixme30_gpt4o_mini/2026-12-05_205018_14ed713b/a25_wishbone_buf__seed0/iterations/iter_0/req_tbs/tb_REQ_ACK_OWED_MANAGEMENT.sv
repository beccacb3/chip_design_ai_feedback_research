module tb_REQ_ACK_OWED_MANAGEMENT;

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

    // Test case 1: ack_owed_set
    // Issue a write request
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;

    // Wait for the DUT to process the request
    @(posedge i_clk);
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Acknowledgment not asserted after write request.");
    end

    // Check if ack_owed is set
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set: Acknowledgment should be owed after write request.");
    end

    // Clear request
    i_req = 0;

    // Wait for acknowledgment to be asserted
    @(posedge i_clk);
    if (o_ack) begin
      // Acknowledgment should clear the owed acknowledgment
      @(posedge i_clk);
      if (o_ack) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Acknowledgment should not be asserted after clearing request.");
      end
    end

    // Test case 2: ack_owed_clear
    // Issue another write request
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFCAFEDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;

    // Wait for the DUT to process the request
    @(posedge i_clk);
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Acknowledgment not asserted after second write request.");
    end

    // Clear request
    i_req = 0;

    // Wait for acknowledgment to be asserted
    @(posedge i_clk);
    if (o_ack) begin
      // Acknowledgment should clear the owed acknowledgment
      @(posedge i_clk);
      if (o_ack) begin
        $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear: Acknowledgment should not be asserted after clearing request.");
      end
    end

    // All tests passed
    $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
    $finish;
  end

endmodule
