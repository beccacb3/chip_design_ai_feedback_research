`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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

  // Reset and test procedure
  initial begin
    // Initialize signals
    i_axi_reset_n = 0;
    i_axi_awvalid = 0;
    i_axi_bready = 0;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;

    // Assert reset
    #10;
    i_axi_reset_n = 1; // Release reset

    // Wait for DUT to stabilize after reset
    #10;

    // Check reset behavior
    if (o_axi_awready !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready should be 0 after reset"); end
    if (o_axi_wready !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready should be 0 after reset"); end
    if (o_wb_cyc !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc should be 0 after reset"); end
    if (o_wb_stb !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb should be 0 after reset"); end
    if (o_axi_bvalid !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid should be 0 after reset"); end

    // End of test
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;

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
    forever #5 i_axi_clk = ~i_axi_clk; // 100MHz clock
  end

  // Reset procedure
  initial begin
    i_axi_reset_n = 0;
    #20;
    i_axi_reset_n = 1;
  end

  // Test procedure
  initial begin
    // Initialize signals
    i_axi_awid = 0;
    i_axi_awaddr = 0;
    i_axi_awlen = 0;
    i_axi_awsize = 0;
    i_axi_awburst = 0;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 0;
    i_axi_wdata = 0;
    i_axi_wstrb = 0;
    i_axi_wlast = 0;
    i_axi_wvalid = 0;
    i_axi_bready = 0;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;

    // Test AXI Write Handshake
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI AW handshake failed."); end
    end
    i_axi_awvalid = 0;

    // Test Write Data Non-Zero
    @(posedge i_axi_clk);
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1; // Last beat of burst
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI W handshake failed."); end
    end
    i_axi_wvalid = 0;

    // Wait for response
    @(posedge i_axi_clk);
    i_axi_bready = 1; // Assert bready after the write data is sent
    @(posedge i_axi_clk);
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response not valid."); end
    end
    if (o_axi_bresp != 2'b00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response indicates error."); end
    end

    // Test Write Data Zero
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    i_axi_awid = 6'b000010;
    i_axi_awaddr = 28'h00000004;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI AW handshake failed."); end
    end
    i_axi_awvalid = 0;

    @(posedge i_axi_clk);
    i_axi_wvalid = 1;
    i_axi_wdata = 32'h00000000; // Zero data
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1; // Last beat of burst
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI W handshake failed."); end
    end
    i_axi_wvalid = 0;

    // Wait for response
    @(posedge i_axi_clk);
    i_axi_bready = 1; // Assert bready after the write data is sent
    @(posedge i_axi_clk);
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response not valid."); end
    end
    if (o_axi_bresp != 2'b00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response indicates error."); end
    end

    // Test FIFO Not Full and Backpressure
    for (int i = 0; i < 16; i++) begin
      @(posedge i_axi_clk);
      i_axi_awvalid = 1;
      i_axi_awid = 6'b000011 + i;
      i_axi_awaddr = 28'h00000008 + (i * 4);
      i_axi_awlen = 8'h01;
      i_axi_awsize = 3'b010; // 4 bytes
      i_axi_awburst = 2'b01; // INCR
      @(posedge i_axi_clk);
      if (!o_axi_awready) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI AW handshake failed."); end
      end
      i_axi_awvalid = 0;

      @(posedge i_axi_clk);
      i_axi_wvalid = 1;
      i_axi_wdata = 32'hCAFEBABE + i; // Unique data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = 1; // Last beat of burst
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI W handshake failed."); end
      end
      i_axi_wvalid = 0;

      // Wait for response
      @(posedge i_axi_clk);
      i_axi_bready = 1; // Assert bready after the write data is sent
      @(posedge i_axi_clk);
      if (!o_axi_bvalid) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response not valid."); end
      end
      if (o_axi_bresp != 2'b00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI B response indicates error."); end
      end
    end

    // Simulate backpressure
    i_wb_stall = 1; // Indicate stall
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    i_axi_awid = 6'b000100;
    i_axi_awaddr = 28'h00000040;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b01; // INCR
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] AXI AW handshake failed during stall."); end
    end
    i_axi_awvalid = 0;

    // Release stall
    @(posedge i_axi_clk);
    i_wb_stall = 0;

    // Final check for successful completion
    @(posedge i_axi_clk);
    if (o_wb_cyc) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone cycle should not be active during stall."); end
    end

    // All tests passed
    $display("PASS: [REQ_AXI_W_CHANNEL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_FIFO_FILLING =====
module tb_REQ_FIFO_FILLING;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted"); end
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 4; i++) begin
      i_axi_wdata = 32'hDEADBEEF; // Sample data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 3); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted"); end
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted"); end
    end

    // Simulate write data
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hCAFEBABE; // Sample data
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1; // Last beat
    @(posedge i_axi_clk);
    if (!o_axi_wready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted"); end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted"); end
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 2; i++) begin
      i_axi_wdata = 32'hBAADF00D; // Sample data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 1); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted"); end
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_awready not asserted"); end
    end

    // Simulate write data
    i_axi_wvalid = 1;
    for (int i = 0; i < 4; i++) begin
      i_axi_wdata = 32'h12345678 + (i * 4); // Incrementing data
      i_axi_wstrb = 4'b1111; // All bytes valid
      i_axi_wlast = (i == 3); // Last beat
      @(posedge i_axi_clk);
      if (!o_axi_wready) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_wready not asserted"); end
      end
    end

    // Assert bready after the last write data beat
    i_axi_bready = 1;
    @(posedge i_axi_clk); // Wait for the next clock cycle

    // Check response
    @(posedge i_axi_clk); // Wait for the response
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] o_axi_bvalid not asserted"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_START =====
module tb_REQ_WB_TRANSACTION_START;
    reg __req_done = 1'b0;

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

  // Test procedure
  initial begin
    // Reset DUT
    i_axi_reset_n = 0;
    #10;
    i_axi_reset_n = 1;

    // Test case: Initiate a write transaction
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000001;
    i_axi_awlen = 8'h01; // Burst length of 1
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // Fixed burst
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111; // All bytes valid
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 1;

    // Wait for the DUT to process the inputs
    @(posedge i_axi_clk);
    wait(o_axi_awready);
    @(posedge i_axi_clk);
    wait(o_axi_wready);
    
    // Introduce a delay to allow the DUT to process the FIFO entries
    #10;

    // Check Wishbone transaction initiation
    if (!o_wb_cyc) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted"); end
    end
    if (!o_wb_stb) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted"); end
    end
    if (o_wb_addr == 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr is zero"); end
    end
    if (o_wb_data == 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data is zero"); end
    end

    // Acknowledge the Wishbone transaction
    i_wb_ack = 1;
    @(posedge i_axi_clk);
    i_wb_ack = 0;

    // Allow time for the DUT to process the acknowledgment
    #10;

    // Check AXI response
    @(posedge i_axi_clk);
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] o_axi_bvalid not asserted"); end
    end
    if (o_axi_bresp != 2'b00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] o_axi_bresp indicates error"); end
    end

    // End of test
    $display("PASS: [REQ_WB_TRANSACTION_START]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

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
        i_axi_awid = 0;
        i_axi_awaddr = 0;
        i_axi_awlen = 0;
        i_axi_awsize = 0;
        i_axi_awburst = 0;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 0;
        i_axi_wdata = 0;
        i_axi_wstrb = 0;
        i_axi_wlast = 0;
        i_axi_wvalid = 0;
        i_axi_bready = 0;
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;

        // Test scenario 1: wb_ack_received
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000001;
        i_axi_awaddr = 28'h00000000;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hDEADBEEF;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        i_wb_ack = 1; // Simulate Wishbone ack
        @(posedge i_axi_clk);
        if (dut.fifo_torso != 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] torso pointer did not advance after ack"); end

        // Test scenario 2: wb_stall_active
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000010;
        i_axi_awaddr = 28'h00000004;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hBAADF00D;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_wb_stall = 1; // Simulate stall
        @(posedge i_axi_clk);
        if (dut.fifo_neck != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] neck pointer advanced during stall"); end

        // Test scenario 3: wb_no_stall
        @(posedge i_axi_clk);
        i_wb_stall = 0; // Release stall
        @(posedge i_axi_clk);
        i_wb_ack = 1; // Simulate ack
        @(posedge i_axi_clk);
        if (dut.fifo_neck != 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] neck pointer did not advance after ack with no stall"); end

        // Test scenario 4: wb_cycle_end
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        if (o_wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] cycle should be deasserted after neck catches torso"); end

        // Test scenario 5: wb_ack_after_strobe
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000011;
        i_axi_awaddr = 28'h00000008;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        i_wb_ack = 1; // Simulate ack after strobe
        @(posedge i_axi_clk);
        if (dut.fifo_torso != 2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] torso pointer did not advance after ack received after strobe"); end

        // End of tests
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;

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
    forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
  end

  // Reset and stimulus generation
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task for b_handshake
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
    i_axi_bready = 1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Wait for write response
    @(posedge i_axi_clk);
    i_wb_ack = 1; // Simulate Wishbone acknowledgment
    @(posedge i_axi_clk); // Allow time for DUT to process
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] B valid not asserted"); end
    end
  endtask

  // Task for b_valid_pending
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
    i_axi_bready = 1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Wait for write response
    @(posedge i_axi_clk);
    i_wb_ack = 1; // Simulate Wishbone acknowledgment
    @(posedge i_axi_clk); // Allow time for DUT to process
    if (!o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] B valid not asserted"); end
    end
  endtask

  // Task for b_success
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
    i_axi_bready = 1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Simulate successful write response
    i_wb_ack = 1;
    @(posedge i_axi_clk);
    @(posedge i_axi_clk); // Allow time for DUT to process
    if (o_axi_bresp !== 2'b00) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Expected success response"); end
    end
  endtask

  // Task for b_error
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
    i_axi_bready = 1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Simulate error response
    i_wb_err = 1;
    i_wb_ack = 1; // Acknowledge the write
    @(posedge i_axi_clk);
    @(posedge i_axi_clk); // Allow time for DUT to process
    if (o_axi_bresp !== 2'b10) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Expected error response"); end
    end
  endtask

  // Task for b_id_nonzero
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
    i_axi_bready = 1;

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Wait for write response
    @(posedge i_axi_clk);
    i_wb_ack = 1; // Simulate Wishbone acknowledgment
    @(posedge i_axi_clk); // Allow time for DUT to process
    if (o_axi_bid !== i_axi_awid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID does not match AWID"); end
    end
  endtask

  // Task for b_backpressure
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
    i_axi_wdata = 32'hBEEFBEEF;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    i_axi_bready = 0; // Simulate backpressure

    // Wait for DUT to be ready
    @(posedge i_axi_clk);
    if (!o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] AW not ready"); end
    end

    // Check if bvalid is not asserted due to backpressure
    @(posedge i_axi_clk);
    if (o_axi_bvalid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] B valid should not be asserted due to backpressure"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;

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
    forever #5 i_axi_clk = ~i_axi_clk; // 100MHz clock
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
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    i_axi_awid = 6'b000001;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'h0F; // Burst length
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // Fixed burst
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;

    // Fill the address FIFO
    repeat(16) begin
      @(posedge i_axi_clk);
      if (o_axi_awready) begin
        i_axi_awvalid = 1;
        i_axi_awid = i_axi_awid + 1;
        i_axi_awaddr = i_axi_awaddr + 4;
      end else begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo should not be full"); end
      end
    end

    // Check awready when FIFO is full
    @(posedge i_axi_clk);
    i_axi_awvalid = 1;
    if (o_axi_awready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should not be asserted when FIFO is full"); end
    end

    // Test w_fifo_full condition
    @(posedge i_axi_clk);
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;

    // Fill the data FIFO
    repeat(16) begin
      @(posedge i_axi_clk);
      if (o_axi_wready) begin
        i_axi_wvalid = 1;
        i_axi_wdata = i_axi_wdata + 1;
      end else begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo should not be full"); end
      end
    end

    // Check wready when FIFO is full
    @(posedge i_axi_clk);
    i_axi_wvalid = 1;
    if (o_axi_wready) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should not be asserted when FIFO is full"); end
    end

    // End of tests
    $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_W_CHANNEL u_REQ_AXI_W_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
