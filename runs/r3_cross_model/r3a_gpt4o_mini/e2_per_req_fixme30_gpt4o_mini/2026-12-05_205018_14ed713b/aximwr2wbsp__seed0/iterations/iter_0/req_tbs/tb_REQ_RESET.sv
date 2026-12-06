module tb_REQ_RESET;

  // Parameters for DUT
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;
  localparam LGFIFO = 4;

  // DUT signals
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

  // Reset and test procedure
  initial begin
    // Initialize signals
    i_axi_reset_n = 0;
    i_axi_awvalid = 0;
    i_axi_bready = 0;
    o_wb_cyc = 0;
    o_wb_stb = 0;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;

    // Assert reset
    #10;
    i_axi_reset_n = 1; // Release reset

    // Check reset behavior
    #10;
    if (o_axi_awready !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] o_axi_awready should be 0 after reset");
    if (o_axi_wready !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] o_axi_wready should be 0 after reset");
    if (o_wb_cyc !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc should be 0 after reset");
    if (o_wb_stb !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] o_wb_stb should be 0 after reset");
    if (o_axi_bvalid !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid should be 0 after reset");

    // Additional checks can be added here for other internal states if needed

    // End of test
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
