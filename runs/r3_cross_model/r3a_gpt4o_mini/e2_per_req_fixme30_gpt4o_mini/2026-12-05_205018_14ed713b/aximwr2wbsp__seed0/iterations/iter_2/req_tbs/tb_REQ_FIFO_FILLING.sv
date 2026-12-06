module tb_REQ_FIFO_FILLING;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;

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
    forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    i_axi_reset_n = 0;
    #10;
    i_axi_reset_n = 1;

    // Test case: Filling active
    test_filling_active();

    // Test case: Filling last beat
    test_filling_last_beat();

    // Test case: Filling not full
    test_filling_not_full();

    // Test case: Filling increment
    test_filling_increment();

    $display("PASS: [REQ_FIFO_FILLING]");
    $finish;
  end

  // Task to test filling active
  task test_filling_active();
    // Initialize signals
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'd3; // Burst length of 4
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_bready = 0; // Initially not ready

    // Wait for ready signal
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted");
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 4; i++) begin
      i_axi_wdata = 32'hDEADBEEF; // Sample data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 3); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted");
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted");
    end
  endtask

  // Task to test filling last beat
  task test_filling_last_beat();
    // Initialize signals
    i_axi_awid = 6'b000010;
    i_axi_awaddr = 28'h00000004;
    i_axi_awlen = 8'd0; // Single beat
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;

    // Wait for ready signal
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted");
    end

    // Simulate write data
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hCAFEBABE; // Sample data
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1; // Last beat
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted");
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted");
    end
  endtask

  // Task to test filling not full
  task test_filling_not_full();
    // Initialize signals
    i_axi_awid = 6'b000011;
    i_axi_awaddr = 28'h00000008;
    i_axi_awlen = 8'd2; // Burst length of 3
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;

    // Wait for ready signal
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted");
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 2; i++) begin
      i_axi_wdata = 32'hBAADF00D; // Sample data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 1); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted");
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted");
    end
  endtask

  // Task to test filling increment
  task test_filling_increment();
    // Initialize signals
    i_axi_awid = 6'b000100;
    i_axi_awaddr = 28'h0000000C;
    i_axi_awlen = 8'd3; // Burst length of 4
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;

    // Wait for ready signal
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted");
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 4; i++) begin
      i_axi_wdata = 32'h12345678 + (i * 4); // Incrementing data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 3); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted");
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted");
    end
  endtask

endmodule
