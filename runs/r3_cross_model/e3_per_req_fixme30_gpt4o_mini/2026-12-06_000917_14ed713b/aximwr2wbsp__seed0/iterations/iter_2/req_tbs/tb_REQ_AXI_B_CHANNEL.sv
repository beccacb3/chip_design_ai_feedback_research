module tb_REQ_AXI_B_CHANNEL;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;

  // DUT Signals
  reg i_axi_clk;
  reg i_axi_reset_n;
  reg [C_AXI_ID_WIDTH-1:0] i_axi_awid;
  reg [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
  reg [7:0] i_axi_awlen;
  reg [2:0] i_axi_awsize;
  reg [1:0] i_axi_awburst;
  reg [0:0] i_axi_awlock;
  reg [3:0] i_axi_awcache;
  reg [2:0] i_axi_awprot;
  reg [3:0] i_axi_awqos;
  reg i_axi_awvalid;
  reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
  reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
  reg i_axi_wlast;
  reg i_axi_wvalid;
  reg i_axi_bready;

  wire o_axi_awready;
  wire o_axi_wready;
  wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
  wire [1:0] o_axi_bresp;
  wire o_axi_bvalid;
  wire o_wb_cyc;
  wire o_wb_stb;
  wire [AW-1:0] o_wb_addr;
  wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
  wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
  reg i_wb_ack;
  reg i_wb_stall;
  reg i_wb_err;

  // Instantiate the DUT
  aximwr2wbsp #(
    .C_AXI_ID_WIDTH(C_AXI_ID_WIDTH),
    .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
    .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
    .AW(AW)
  ) dut (
    .i_axi_clk(i_axi_clk),
    .i_axi_reset_n(i_axi_reset_n),
    .o_axi_awready(o_axi_awready),
    .i_axi_awid(i_axi_awid),
    .i_axi_awaddr(i_axi_awaddr),
    .i_axi_awlen(i_axi_awlen),
    .i_axi_awsize(i_axi_awsize),
    .i_axi_awburst(i_axi_awburst),
    .i_axi_awlock(i_axi_awlock),
    .i_axi_awcache(i_axi_awcache),
    .i_axi_awprot(i_axi_awprot),
    .i_axi_awqos(i_axi_awqos),
    .i_axi_awvalid(i_axi_awvalid),
    .o_axi_wready(o_axi_wready),
    .i_axi_wdata(i_axi_wdata),
    .i_axi_wstrb(i_axi_wstrb),
    .i_axi_wlast(i_axi_wlast),
    .i_axi_wvalid(i_axi_wvalid),
    .o_axi_bid(o_axi_bid),
    .o_axi_bresp(o_axi_bresp),
    .o_axi_bvalid(o_axi_bvalid),
    .i_axi_bready(i_axi_bready),
    .o_wb_cyc(o_wb_cyc),
    .o_wb_stb(o_wb_stb),
    .o_wb_addr(o_wb_addr),
    .o_wb_data(o_wb_data),
    .o_wb_sel(o_wb_sel),
    .i_wb_ack(i_wb_ack),
    .i_wb_stall(i_wb_stall),
    .i_wb_err(i_wb_err)
  );

  // Clock generation
  initial begin
    i_axi_clk = 0;
    forever #5 i_axi_clk = ~i_axi_clk; // 100MHz clock
  end

  // Test procedure
  initial begin
    // Reset DUT
    i_axi_reset_n = 0;
    #10;
    i_axi_reset_n = 1;

    // Test scenarios
    test_b_handshake();
    test_b_valid_pending();
    test_b_success();
    test_b_error();
    test_b_id_nonzero();
    test_b_backpressure();

    $display("PASS: [REQ_AXI_B_CHANNEL]");
    $finish;
  end

  // Task to test b_handshake
  task test_b_handshake();
    // Initialize signals
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Check bvalid is not asserted yet
    @(posedge i_axi_clk);
    if (o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid asserted too early");
    end

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
  endtask

  // Task to test b_valid_pending
  task test_b_valid_pending();
    // Initialize signals
    i_axi_awid = 6'b000010;
    i_axi_awaddr = 28'h00000004;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hCAFEBABE;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Wait for a clock cycle to allow DUT to process
    @(posedge i_axi_clk);

    // Check bvalid is pending
    if (!o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted after transaction");
    end

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
  endtask

  // Task to test b_success
  task test_b_success();
    // Initialize signals
    i_axi_awid = 6'b000011;
    i_axi_awaddr = 28'h00000008;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hBAADF00D;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Simulate successful Wishbone acknowledgment
    i_wb_ack = 1;
    @(posedge i_axi_clk);
    i_wb_ack = 0;

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    if (o_axi_bresp !== 2'b00) begin // Check for success response
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp indicates failure");
    end
    i_axi_bready = 0;
  endtask

  // Task to test b_error
  task test_b_error();
    // Initialize signals
    i_axi_awid = 6'b000100;
    i_axi_awaddr = 28'h0000000C;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Simulate error condition
    i_wb_err = 1; // Indicate an error on the Wishbone side

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    if (o_axi_bresp !== 2'b10) begin // Check for error response
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp does not indicate error");
    end
    i_axi_bready = 0;
    i_wb_err = 0; // Clear error condition
  endtask

  // Task to test b_id_nonzero
  task test_b_id_nonzero();
    // Initialize signals
    i_axi_awid = 6'b000101;
    i_axi_awaddr = 28'h00000010;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hFEEDFACE;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    if (o_axi_bid !== i_axi_awid) begin // Check if response ID matches
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Response ID does not match");
    end
    i_axi_bready = 0;
  endtask

  // Task to test b_backpressure
  task test_b_backpressure();
    // Initialize signals
    i_axi_awid = 6'b000110;
    i_axi_awaddr = 28'h00000014;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hBEEFCAFE;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0;

    // Wait for AW ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready");
    end

    // Wait for W ready
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] W not ready");
    end

    // Simulate backpressure
    i_wb_stall = 1; // Indicate stall on Wishbone side

    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    if (o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid asserted during backpressure");
    end
    i_axi_bready = 0;
    i_wb_stall = 0; // Clear stall condition
  endtask

endmodule
