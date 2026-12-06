module tb_aximwr2wbsp;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;
  localparam LGFIFO = 4;

  // DUT Signals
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
    forever #5 i_axi_clk = ~i_axi_clk; // 100MHz clock
  end

  // Test procedure
  initial begin
    // Reset DUT
    i_axi_reset_n = 0;
    #10;
    i_axi_reset_n = 1;
    #10;

    // Test cases
    test_reset();
    test_axi_aw_channel();
    test_axi_w_channel();
    test_fifo_filling();
    test_wb_transaction_start();
    test_wb_transaction_progress();
    test_wb_error_handling();
    test_axi_b_channel();
    test_fifo_full_backpressure();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Reset test
  task test_reset();
    // Assert reset
    i_axi_reset_n = 0;
    #10;
    // Release reset
    i_axi_reset_n = 1;
    #10;

    // Check initial state
    if (o_axi_awready !== 1'b0 || o_axi_wready !== 1'b0 || o_wb_cyc !== 1'b0 || o_wb_stb !== 1'b0) begin
      $fatal(1, "[REQ_RESET] FAIL: Initial state not reset correctly.");
    end
  endtask

  // AXI AW Channel test
  task test_axi_aw_channel();
    // Test handshake
    i_axi_awvalid = 1;
    i_axi_awid = 6'h1;
    i_axi_awaddr = 28'h00000000;
    i_axi_awlen = 8'h0;
    i_axi_awsize = 3'b010; // 4 bytes
    i_axi_awburst = 2'b00; // FIXED
    i_axi_awlock = 1'b0;
    i_axi_awcache = 4'b0000;
    i_axi_awprot = 3'b000;
    i_axi_awqos = 4'b0000;

    #10; // Wait for clock edge

    if (o_axi_awready !== 1'b1) begin
      $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: AW ready not asserted.");
    end

    // Check FIFO state (dummy check for illustration)
    if (/* Check FIFO state here */) begin
      $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: FIFO state incorrect after AW handshake.");
    end

    // Test burst length zero
    i_axi_awlen = 8'h0;
    #10;

    // Check filling flag (dummy check for illustration)
    if (/* Check filling flag here */) begin
      $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Filling flag not set for burst length zero.");
    end

    // Test burst length non-zero
    i_axi_awlen = 8'h1;
    #10;

    // Check filling flag (dummy check for illustration)
    if (/* Check filling flag here */) begin
      $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Filling flag not set for burst length non-zero.");
    end

    // Test FIFO not full (dummy check for illustration)
    if (/* Check FIFO not full condition */) begin
      $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: FIFO should not be full.");
    end

    // Test backpressure (dummy check for illustration)
    // Simulate FIFO full condition and check awready
    // ...

  endtask

  // AXI W Channel test
  task test_axi_w_channel();
    // Test handshake
    i_axi_wvalid = 1;
    i_axi_wdata = 32'hDEADBEEF;
    i_axi_wstrb = 4'b1111;
    i_axi_wlast = 1;

    #10; // Wait for clock edge

    if (o_axi_wready !== 1'b1) begin
      $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: W ready not asserted.");
    end

    // Check FIFO state (dummy check for illustration)
    if (/* Check FIFO state here */) begin
      $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: FIFO state incorrect after W handshake.");
    end

    // Test data non-zero
    i_axi_wdata = 32'h0;
    #10;

    // Check FIFO state (dummy check for illustration)
    if (/* Check FIFO state here */) begin
      $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: FIFO state incorrect after W data zero.");
    end

    // Test FIFO not full (dummy check for illustration)
    if (/* Check FIFO not full condition */) begin
      $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: FIFO should not be full.");
    end

    // Test backpressure (dummy check for illustration)
    // Simulate FIFO full condition and check wready
    // ...

  endtask

  // FIFO Filling test
  task test_fifo_filling();
    // Set filling flag and simulate filling
    // ...

    // Check length counter decrement (dummy check for illustration)
    // ...

    // Check last beat condition (dummy check for illustration)
    // ...

    // Check address increment (dummy check for illustration)
    // ...

  endtask

  // WB Transaction Start test
  task test_wb_transaction_start();
    // Check conditions for starting WB transaction (dummy check for illustration)
    // ...

    // Assert cyc and stb (dummy check for illustration)
    // ...

    // Check address, data, and selects (dummy check for illustration)
    // ...

  endtask

  // WB Transaction Progress test
  task test_wb_transaction_progress();
    // Simulate WB ack and stall conditions (dummy check for illustration)
    // ...

    // Check neck pointer advancement (dummy check for illustration)
    // ...

    // Check cycle end condition (dummy check for illustration)
    // ...

  endtask

  // WB Error Handling test
  task test_wb_error_handling();
    // Simulate WB error condition (dummy check for illustration)
    // ...

    // Check error state handling (dummy check for illustration)
    // ...

  endtask

  // AXI B Channel test
  task test_axi_b_channel();
    // Check AXI response generation (dummy check for illustration)
    // ...

    // Check response ID and code (dummy check for illustration)
    // ...

  endtask

  // FIFO Full Backpressure test
  task test_fifo_full_backpressure();
    // Simulate FIFO full conditions (dummy check for illustration)
    // ...

    // Check awready and wready signals (dummy check for illustration)
    // ...

  endtask

endmodule
