module tb_REQ_FIFO_FULL_BACKPRESSURE;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;
  localparam LGFIFO = 4;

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

  // Reset procedure
  initial begin
    i_axi_reset_n = 0;
    #15;
    i_axi_reset_n = 1;
  end

  // Test procedure
  initial begin
    // Initialize signals
    i_axi_awvalid = 0;
    i_axi_wvalid = 0;
    i_axi_bready = 0;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;

    // Test aw_fifo_full condition
    // Fill the address FIFO
    for (int i = 0; i < (1 << (LGFIFO - 1)); i++) begin
      @(posedge i_axi_clk);
      i_axi_awid = i;
      i_axi_awaddr = 32'h0000_0000 + i * 4;
      i_axi_awlen = 8'h01;
      i_axi_awsize = 3'b010; // 4 bytes
      i_axi_awburst = 2'b00; // FIXED
      i_axi_awlock = 1'b0;
      i_axi_awcache = 4'b0000;
      i_axi_awprot = 3'b000;
      i_axi_awqos = 4'b0000;
      i_axi_awvalid = 1;

      // Wait for the DUT to process the address
      @(posedge i_axi_clk);
      if (o_axi_awready) begin
        i_axi_awvalid = 0; // Clear valid after ready
      end else begin
        $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo should not be full yet.");
      end
    end

    // Now the address FIFO should be full, try to send another address
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    i_axi_awid = 6'b111111;
    i_axi_awaddr = 32'h0000_0000 + 4 * 4; // Next address
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;

    // Wait for a clock cycle to check awready
    @(posedge i_axi_clk);
    if (o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo should be full, but accepted new address.");
    end

    // Now test w_fifo_full condition
    // Fill the data FIFO
    for (int i = 0; i < (1 << (LGFIFO - 1)); i++) begin
      @(posedge i_axi_clk);
      i_axi_wdata = 32'hDEADBEEF + i;
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == (1 << (LGFIFO - 1)) - 1) ? 1 : 0; // Last data
      i_axi_wvalid = 1;

      // Wait for the DUT to process the data
      @(posedge i_axi_clk);
      if (o_axi_wready) begin
        i_axi_wvalid = 0; // Clear valid after ready
      end else begin
        $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo should not be full yet.");
      end
    end

    // Now the data FIFO should be full, try to send another data
    @(posedge i_axi_clk);
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hCAFEBABE; // Next data
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1;

    // Wait for a clock cycle to check wready
    @(posedge i_axi_clk);
    if (o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo should be full, but accepted new data.");
    end

    // If we reach here, all tests passed
    $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
    $finish;
  end

endmodule
