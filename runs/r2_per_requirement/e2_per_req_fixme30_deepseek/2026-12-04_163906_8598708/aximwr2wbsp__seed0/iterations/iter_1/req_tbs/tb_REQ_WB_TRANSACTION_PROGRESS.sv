`timescale 1ns/1ps

module tb_REQ_WB_TRANSACTION_PROGRESS;

  // Parameters
  localparam C_AXI_ID_WIDTH = 6;
  localparam C_AXI_DATA_WIDTH = 32;
  localparam C_AXI_ADDR_WIDTH = 28;
  localparam AW = 26;
  localparam LGFIFO = 4;
  localparam FIFO_DEPTH = 1 << LGFIFO;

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

  // Internal tracking
  integer wb_transfers_completed;
  integer wb_stall_count;
  integer wb_no_stall_count;
  integer wb_cycle_end_count;
  integer wb_ack_after_strobe_count;
  reg [AW-1:0] expected_addr;
  reg [C_AXI_DATA_WIDTH-1:0] expected_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
  reg [C_AXI_ID_WIDTH-1:0] expected_bid;
  reg [1:0] expected_bresp;
  reg expected_bvalid;
  reg [7:0] burst_len;
  reg [2:0] burst_size;
  reg [1:0] burst_type;
  reg [AW-1:0] base_addr;
  reg [C_AXI_DATA_WIDTH-1:0] test_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] test_strb;
  integer i;
  integer beat_count;
  reg [AW-1:0] current_addr;
  reg [C_AXI_DATA_WIDTH-1:0] current_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] current_sel;
  reg wb_cycle_active;
  reg wb_strobe_active;
  reg [LGFIFO-1:0] expected_neck;
  reg [LGFIFO-1:0] expected_torso;
  reg [LGFIFO-1:0] expected_ahead;
  reg [LGFIFO-1:0] expected_dhead;
  reg [LGFIFO-1:0] expected_tail;

  // DUT instantiation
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
    forever #5 i_axi_clk = ~i_axi_clk;
  end

  // Task: Reset DUT
  task reset_dut;
    begin
      i_axi_reset_n = 0;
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
      wb_transfers_completed = 0;
      wb_stall_count = 0;
      wb_no_stall_count = 0;
      wb_cycle_end_count = 0;
      wb_ack_after_strobe_count = 0;
      expected_bid = 0;
      expected_bresp = 0;
      expected_bvalid = 0;
      wb_cycle_active = 0;
      wb_strobe_active = 0;
      expected_neck = 0;
      expected_torso = 0;
      expected_ahead = 0;
      expected_dhead = 0;
      expected_tail = 0;
      @(posedge i_axi_clk);
      i_axi_reset_n = 1;
      @(posedge i_axi_clk);
    end
  endtask

  // Task: Send AXI write transaction
  task send_axi_write;
    input [C_AXI_ID_WIDTH-1:0] awid;
    input [C_AXI_ADDR_WIDTH-1:0] awaddr;
    input [7:0] awlen;
    input [2:0] awsize;
    input [1:0] awburst;
    input [C_AXI_DATA_WIDTH-1:0] wdata;
    input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    begin
      // Send address
      i_axi_awid = awid;
      i_axi_awaddr = awaddr;
      i_axi_awlen = awlen;
      i_axi_awsize = awsize;
      i_axi_awburst = awburst;
      i_axi_awlock = 0;
      i_axi_awcache = 0;
      i_axi_awprot = 0;
      i_axi_awqos = 0;
      i_axi_awvalid = 1;
      
      // Wait for awready with proper synchronization
      @(posedge i_axi_clk);
      while (!o_axi_awready) @(posedge i_axi_clk);
      @(posedge i_axi_clk); // Ensure DUT samples address
      i_axi_awvalid = 0;
      
      // Send data
      i_axi_wdata = wdata;
      i_axi_wstrb = wstrb;
      i_axi_wlast = 1;
      i_axi_wvalid = 1;
      
      // Wait for wready with proper synchronization
      @(posedge i_axi_clk);
      while (!o_axi_wready) @(posedge i_axi_clk);
      @(posedge i_axi_clk); // Ensure DUT samples data
      i_axi_wvalid = 0;
      i_axi_wlast = 0;
      
      // Set expected values
      expected_bid = awid;
      expected_bresp = 2'b00;
      expected_bvalid = 1;
      base_addr = awaddr;
      burst_len = awlen;
      burst_size = awsize;
      burst_type = awburst;
      test_data = wdata;
      test_strb = wstrb;
      beat_count = 0;
    end
  endtask

  // Task: Wait for Wishbone transaction start
  task wait_for_wb_start;
    begin
      wait(o_wb_cyc && o_wb_stb);
      wb_cycle_active = 1;
      wb_strobe_active = 1;
      // Check address and data
      if (o_wb_addr !== base_addr) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone address mismatch: expected %h, got %h", base_addr, o_wb_addr);
      end
      if (o_wb_data !== test_data) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone data mismatch: expected %h, got %h", test_data, o_wb_data);
      end
      if (o_wb_sel !== test_strb) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone strobe mismatch: expected %h, got %h", test_strb, o_wb_sel);
      end
    end
  endtask

  // Task: Check Wishbone transaction with ack
  task check_wb_ack;
    begin
      // Assert ack
      i_wb_ack = 1;
      i_wb_stall = 0;
      @(posedge i_axi_clk);
      i_wb_ack = 0;
      wb_transfers_completed = wb_transfers_completed + 1;
      wb_ack_after_strobe_count = wb_ack_after_strobe_count + 1;
      // Check that strobe is deasserted after ack
      if (o_wb_stb !== 0) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not deasserted after ack");
      end
    end
  endtask

  // Task: Check Wishbone transaction with stall
  task check_wb_stall;
    begin
      // Assert stall
      i_wb_stall = 1;
      i_wb_ack = 0;
      @(posedge i_axi_clk);
      wb_stall_count = wb_stall_count + 1;
      // Check that strobe is held
      if (o_wb_stb !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not held during stall");
      end
      // Check that cycle is still active
      if (o_wb_cyc !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Cycle deasserted during stall");
      end
      // Deassert stall
      i_wb_stall = 0;
      @(posedge i_axi_clk);
    end
  endtask

  // Task: Check Wishbone transaction with no stall
  task check_wb_no_stall;
    begin
      i_wb_stall = 0;
      i_wb_ack = 0;
      @(posedge i_axi_clk);
      wb_no_stall_count = wb_no_stall_count + 1;
      // Check that strobe is still asserted
      if (o_wb_stb !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe deasserted without ack");
      end
    end
  endtask

  // Task: Check cycle end
  task check_wb_cycle_end;
    begin
      // Wait for cycle to deassert
      wait(!o_wb_cyc);
      wb_cycle_end_count = wb_cycle_end_count + 1;
      wb_cycle_active = 0;
      wb_strobe_active = 0;
      // Check strobe is also deasserted
      if (o_wb_stb !== 0) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not deasserted with cycle");
      end
    end
  endtask

  // Task: Check AXI response
  task check_axi_response;
    begin
      // Wait for response
      wait(o_axi_bvalid);
      if (o_axi_bid !== expected_bid) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response ID mismatch: expected %h, got %h", expected_bid, o_axi_bid);
      end
      if (o_axi_bresp !== expected_bresp) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response code mismatch: expected %h, got %h", expected_bresp, o_axi_bresp);
      end
      // Accept response
      i_axi_bready = 1;
      @(posedge i_axi_clk);
      i_axi_bready = 0;
      expected_bvalid = 0;
    end
  endtask

  // Test 1: wb_ack_received - Single beat transaction with ack
  task test_wb_ack_received;
    begin
      $display("Starting test: wb_ack_received");
      reset_dut();
      
      // Send single beat write
      send_axi_write(3, 32'h00001000, 0, 2'b10, 2'b00, 32'hDEADBEEF, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check ack behavior
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify counts
      if (wb_transfers_completed !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 transfer completed, got %0d", wb_transfers_completed);
      end
      if (wb_ack_after_strobe_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 ack after strobe, got %0d", wb_ack_after_strobe_count);
      end
      if (wb_cycle_end_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 cycle end, got %0d", wb_cycle_end_count);
      end
    end
  endtask

  // Test 2: wb_stall_active - Transaction with stall
  task test_wb_stall_active;
    begin
      $display("Starting test: wb_stall_active");
      reset_dut();
      
      // Send single beat write
      send_axi_write(5, 32'h00002000, 0, 2'b10, 2'b00, 32'h12345678, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check stall behavior
      check_wb_stall();
      
      // Now complete with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify stall count
      if (wb_stall_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 stall, got %0d", wb_stall_count);
      end
    end
  endtask

  // Test 3: wb_no_stall - Transaction without stall
  task test_wb_no_stall;
    begin
      $display("Starting test: wb_no_stall");
      reset_dut();
      
      // Send single beat write
      send_axi_write(7, 32'h00003000, 0, 2'b10, 2'b00, 32'hABCDEF01, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check no stall behavior
      check_wb_no_stall();
      
      // Complete with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify no stall count
      if (wb_no_stall_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 no-stall, got %0d", wb_no_stall_count);
      end
    end
  endtask

  // Test 4: wb_neck_advance - Multiple beats with neck advancement
  task test_wb_neck_advance;
    begin
      $display("Starting test: wb_neck_advance");
      reset_dut();
      
      // Send 2-beat burst
      send_axi_write(9, 32'h00004000, 1, 2'b10, 2'b00, 32'h11111111, 4'hF);
      
      // Wait for first Wishbone transaction
      wait_for_wb_start();
      
      // Complete first beat with ack
      check_wb_ack();
      
      // Check that cycle remains active for second beat
      if (o_wb_cyc !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Cycle deasserted before burst complete");
      end
      
      // Wait for second beat
      wait(o_wb_stb);
      wb_strobe_active = 1;
      
      // Check address increment for second beat
      if (o_wb_addr !== (base_addr + 4)) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Second beat address mismatch: expected %h, got %h", base_addr + 4, o_wb_addr);
      end
      
      // Complete second beat with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify transfer count
      if (wb_transfers_completed !== 2) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 2 transfers completed, got %0d", wb_transfers_completed);
      end
    end
  endtask

  // Test 5: wb_cycle_end - Cycle deassertion after burst complete
  task test_wb_cycle_end;
    begin
      $display("Starting test: wb_cycle_end");
      reset_dut();
      
      // Send 3-beat burst
      send_axi_write(11, 32'h00005000, 2, 2'b10, 2'b00, 32'h22222222, 4'hF);
      
      // Process all beats
      for (i = 0; i < 3; i = i + 1) begin
        // Wait for Wishbone transaction
        wait(o_wb_cyc && o_wb_stb);
        wb_strobe_active = 1;
        
        // Check address
        current_addr = base_addr + (i * 4);
        if (o_wb_addr !== current_addr) begin
          $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Beat %0d address mismatch: expected %h, got %h", i, current_addr, o_wb_addr);
        end
        
        // Complete with ack
        check_wb_ack();
      end
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify cycle end count
      if (wb_cycle_end_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 cycle end, got %0d", wb_cycle_end_count);
      end
    end
  endtask

  // Test 6: wb_ack_after_strobe - Ack after strobe with stall in between
  task test_wb_ack_after_strobe;
    begin
      $display("Starting test: wb_ack_after_strobe");
      reset_dut();
      
      // Send single beat write
      send_axi_write(13, 32'h00006000, 0, 2'b10, 2'b00, 32'h33333333, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Apply stall first
      check_wb_stall();
      
      // Then ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify ack after strobe count
      if (wb_ack_after_strobe_count !== 1) begin
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 ack after strobe, got %0d", wb_ack_after_strobe_count);
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize
    i_axi_clk = 0;
    i_axi_reset_n = 0;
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
    
    // Run tests
    test_wb_ack_received();
    test_wb_stall_active();
    test_wb_no_stall();
    test_wb_neck_advance();
    test_wb_cycle_end();
    test_wb_ack_after_strobe();
    
    // All tests passed
    $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
    $finish;
  end

endmodule
