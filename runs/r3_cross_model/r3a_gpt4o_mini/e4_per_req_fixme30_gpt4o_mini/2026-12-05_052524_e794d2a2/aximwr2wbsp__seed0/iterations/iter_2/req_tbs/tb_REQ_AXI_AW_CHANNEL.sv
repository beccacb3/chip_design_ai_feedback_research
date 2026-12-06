module tb_REQ_AXI_AW_CHANNEL;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;
  localparam LGFIFO = 4;

  // DUT signals
  reg i_axi_clk;
  reg i_axi_reset_n;
  wire o_axi_awready;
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
  wire o_axi_wready;
  reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
  reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
  reg i_axi_wlast;
  reg i_axi_wvalid;
  wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
  wire [1:0] o_axi_bresp;
  wire o_axi_bvalid;
  reg i_axi_bready;
  reg o_wb_cyc;
  reg o_wb_stb;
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
    .AW(AW),
    .LGFIFO(LGFIFO)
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
    forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    i_axi_reset_n = 0;
    #10;
    i_axi_reset_n = 1;

    // Test scenarios
    test_aw_handshake();
    test_aw_burst_len_zero();
    test_aw_burst_len_nonzero();
    test_aw_fifo_not_full();
    test_aw_backpressure();

    $display("PASS: [REQ_AXI_AW_CHANNEL]");
    $finish;
  end

  // Task for AXI write address handshake
  task test_aw_handshake();
    // Initialize signals
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1'b1;
    i_axi_bready = 1'b1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted");
    end

    // Check FIFO write
    @(posedge i_axi_clk);
    i_axi_awvalid = 1'b0; // Deassert valid after handshake
    @(posedge i_axi_clk); // Wait for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AWID mismatch");
    end
  endtask

  // Task for AXI write burst length zero
  task test_aw_burst_len_zero();
    // Initialize signals
    i_axi_awid = 6'b000010;
    i_axi_awaddr = 28'h00000004;
    i_axi_awlen = 8'h00; // Burst length zero
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1'b1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted for burst length zero");
    end

    // Check FIFO write
    @(posedge i_axi_clk);
    i_axi_awvalid = 1'b0; // Deassert valid after handshake
    @(posedge i_axi_clk); // Wait for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AWID mismatch for burst length zero");
    end
  endtask

  // Task for AXI write burst length non-zero
  task test_aw_burst_len_nonzero();
    // Initialize signals
    i_axi_awid = 6'b000011;
    i_axi_awaddr = 28'h00000008;
    i_axi_awlen = 8'h02; // Burst length non-zero
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1'b1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted for burst length non-zero");
    end

    // Check FIFO write
    @(posedge i_axi_clk);
    i_axi_awvalid = 1'b0; // Deassert valid after handshake
    @(posedge i_axi_clk); // Wait for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AWID mismatch for burst length non-zero");
    end
  endtask

  // Task for AXI write FIFO not full
  task test_aw_fifo_not_full();
    // Initialize signals
    i_axi_awid = 6'b000100;
    i_axi_awaddr = 28'h0000000C;
    i_axi_awlen = 8'h01; // Non-zero length
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1'b1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted for FIFO not full");
    end

    // Check FIFO write
    @(posedge i_axi_clk);
    i_axi_awvalid = 1'b0; // Deassert valid after handshake
    @(posedge i_axi_clk); // Wait for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AWID mismatch for FIFO not full");
    end
  endtask

  // Task for AXI write backpressure
  task test_aw_backpressure();
    // Initialize signals
    i_axi_awid = 6'b000101;
    i_axi_awaddr = 28'h00000010;
    i_axi_awlen = 8'h01; // Non-zero length
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1'b1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted during backpressure");
    end

    // Assert backpressure
    i_wb_stall = 1'b1; // Simulate stall condition
    @(posedge i_axi_clk);
    if (o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready asserted during backpressure");
    end

    // Release backpressure
    i_wb_stall = 1'b0;
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted after backpressure released");
    end

    // Check FIFO write
    @(posedge i_axi_clk);
    i_axi_awvalid = 1'b0; // Deassert valid after handshake
    @(posedge i_axi_clk); // Wait for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AWID mismatch after backpressure");
    end
  endtask

endmodule
