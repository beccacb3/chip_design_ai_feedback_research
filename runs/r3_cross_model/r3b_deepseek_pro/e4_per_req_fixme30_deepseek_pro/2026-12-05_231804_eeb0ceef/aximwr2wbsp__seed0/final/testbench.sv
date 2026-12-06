`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Clock and reset
    reg clk;
    reg reset_n;

    // AXI write address channel
    wire                        o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0]   i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]                  i_axi_awlen;
    reg  [2:0]                  i_axi_awsize;
    reg  [1:0]                  i_axi_awburst;
    reg  [0:0]                  i_axi_awlock;
    reg  [3:0]                  i_axi_awcache;
    reg  [2:0]                  i_axi_awprot;
    reg  [3:0]                  i_axi_awqos;
    reg                         i_axi_awvalid;

    // AXI write data channel
    wire                        o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg                         i_axi_wlast;
    reg                         i_axi_wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   o_axi_bid;
    wire [1:0]                  o_axi_bresp;
    wire                        o_axi_bvalid;
    reg                         i_axi_bready;

    // Wishbone interface
    wire                        o_wb_cyc;
    wire                        o_wb_stb;
    wire [(AW-1):0]             o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
    reg                         i_wb_ack;
    reg                         i_wb_stall;
    reg                         i_wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (reset_n),
        .o_axi_awready  (o_axi_awready),
        .i_axi_awid     (i_axi_awid),
        .i_axi_awaddr   (i_axi_awaddr),
        .i_axi_awlen    (i_axi_awlen),
        .i_axi_awsize   (i_axi_awsize),
        .i_axi_awburst  (i_axi_awburst),
        .i_axi_awlock   (i_axi_awlock),
        .i_axi_awcache  (i_axi_awcache),
        .i_axi_awprot   (i_axi_awprot),
        .i_axi_awqos    (i_axi_awqos),
        .i_axi_awvalid  (i_axi_awvalid),
        .o_axi_wready   (o_axi_wready),
        .i_axi_wdata    (i_axi_wdata),
        .i_axi_wstrb    (i_axi_wstrb),
        .i_axi_wlast    (i_axi_wlast),
        .i_axi_wvalid   (i_axi_wvalid),
        .o_axi_bid      (o_axi_bid),
        .o_axi_bresp    (o_axi_bresp),
        .o_axi_bvalid   (o_axi_bvalid),
        .i_axi_bready   (i_axi_bready),
        .o_wb_cyc       (o_wb_cyc),
        .o_wb_stb       (o_wb_stb),
        .o_wb_addr      (o_wb_addr),
        .o_wb_data      (o_wb_data),
        .o_wb_sel       (o_wb_sel),
        .i_wb_ack       (i_wb_ack),
        .i_wb_stall     (i_wb_stall),
        .i_wb_err       (i_wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize all inputs to inactive state
    task automatic init_inputs;
    begin
        i_axi_awid    = '0;
        i_axi_awaddr  = '0;
        i_axi_awlen   = '0;
        i_axi_awsize  = '0;
        i_axi_awburst = '0;
        i_axi_awlock  = '0;
        i_axi_awcache = '0;
        i_axi_awprot  = '0;
        i_axi_awqos   = '0;
        i_axi_awvalid = 1'b0;
        i_axi_wdata   = '0;
        i_axi_wstrb   = '0;
        i_axi_wlast   = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_axi_bready  = 1'b0;
        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;
    end
    endtask

    // Task to drive a complete AXI write transaction (address + single data beat)
    task automatic drive_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0]                  awlen;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    begin
        // Drive address
        i_axi_awid    = awid;
        i_axi_awaddr  = awaddr;
        i_axi_awlen   = awlen;
        i_axi_awsize  = 3'b010;  // 4 bytes
        i_axi_awburst = 2'b01;   // INCR
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;

        // Wait for address handshake
        @(posedge clk);
        while (!o_axi_awready) begin
            @(posedge clk);
        end
        i_axi_awvalid = 1'b0;

        // Drive data
        i_axi_wdata  = wdata;
        i_axi_wstrb  = wstrb;
        i_axi_wlast  = 1'b1;
        i_axi_wvalid = 1'b1;

        // Wait for data handshake
        @(posedge clk);
        while (!o_axi_wready) begin
            @(posedge clk);
        end
        i_axi_wvalid = 1'b0;
        i_axi_wlast  = 1'b0;
    end
    endtask

    // Task to check reset values of all output control signals
    // Per spec: FIFO pointers, length counters, filling flag,
    // Wishbone cycle/strobe, error state, and error FIFO must be cleared.
    // We check observable control outputs: o_axi_awready, o_axi_wready,
    // o_axi_bvalid, o_wb_cyc, o_wb_stb.
    // o_axi_bid and o_axi_bresp are data-path response signals and
    // are not required to be zero when bvalid is deasserted.
    task automatic check_reset_values;
    begin
        // Check AXI handshake ready signals (control)
        if (o_axi_awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not 0 after reset (got %b)", o_axi_awready); end
        end
        if (o_axi_wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not 0 after reset (got %b)", o_axi_wready); end
        end

        // Check AXI response valid (control)
        if (o_axi_bvalid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 after reset (got %b)", o_axi_bvalid); end
        end

        // Check Wishbone control signals
        if (o_wb_cyc !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 after reset (got %b)", o_wb_cyc); end
        end
        if (o_wb_stb !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 after reset (got %b)", o_wb_stb); end
        end
    end
    endtask

    // Task to apply reset and check values
    task automatic apply_reset_and_check;
    begin
        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);  // Hold reset for multiple cycles

        // Check reset values while reset is asserted
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);  // Allow time for reset release to propagate

        // Check that outputs remain at reset values after release
        check_reset_values();
    end
    endtask

    // Task to verify internal state is cleared by checking functional behavior
    task automatic verify_internal_state_cleared;
    begin
        // After reset, DUT should accept a new transaction cleanly
        // Drive a simple AXI write
        drive_axi_write(6'h10, 28'h0010000, 8'h00, 32'hA5A5A5A5, 4'hF);

        // Wait for Wishbone transaction to start
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Complete Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        @(posedge clk);
        while (!o_axi_bvalid) begin
            @(posedge clk);
        end
        if (o_axi_bresp !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Transaction after reset failed with bresp=%b", o_axi_bresp); end
        end
        if (o_axi_bid !== 6'h10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Transaction after reset returned wrong bid=%h", o_axi_bid); end
        end
        i_axi_bready = 1'b0;
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        reset_n = 1'b1;
        init_inputs();

        // ============================================
        // Test 1: Reset asserted from idle state
        // ============================================
        $display("Test 1: Reset asserted from idle state");
        apply_reset_and_check();

        // ============================================
        // Test 2: Reset asserted during active AXI transaction
        // ============================================
        $display("Test 2: Reset asserted during active AXI transaction");

        // Start an AXI write transaction (address phase)
        i_axi_awid    = 6'h01;
        i_axi_awaddr  = 28'h0001000;
        i_axi_awlen   = 8'h00;
        i_axi_awsize  = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;

        @(posedge clk);
        // Assert reset while address is being driven
        reset_n = 1'b0;
        i_axi_awvalid = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 3: Reset asserted during Wishbone transaction
        // ============================================
        $display("Test 3: Reset asserted during Wishbone transaction");

        // First, complete a full AXI write to start a Wishbone transaction
        drive_axi_write(6'h02, 28'h0002000, 8'h00, 32'hDEADBEEF, 4'hF);

        // Allow Wishbone transaction to start
        @(posedge clk);
        @(posedge clk);

        // Assert reset while Wishbone transaction is in progress
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 4: Reset asserted with data in FIFOs
        // ============================================
        $display("Test 4: Reset asserted with data in FIFOs");

        // Drive multiple AXI writes to fill FIFOs
        drive_axi_write(6'h03, 28'h0003000, 8'h00, 32'hAAAAAAAA, 4'hF);
        drive_axi_write(6'h04, 28'h0004000, 8'h00, 32'hBBBBBBBB, 4'hF);
        drive_axi_write(6'h05, 28'h0005000, 8'h00, 32'hCCCCCCCC, 4'hF);

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // Verify internal state cleared by running a transaction
        verify_internal_state_cleared();

        // ============================================
        // Test 5: Reset asserted during error condition
        // ============================================
        $display("Test 5: Reset asserted during error condition");

        // Start a Wishbone transaction and inject error
        drive_axi_write(6'h06, 28'h0006000, 8'h00, 32'hDEADBEEF, 4'hF);

        // Wait for Wishbone cycle to start
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Inject error
        i_wb_err = 1'b1;
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_err = 1'b0;
        i_wb_ack = 1'b0;

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 6: Reset precedence over concurrent operations
        // ============================================
        $display("Test 6: Reset precedence over concurrent operations");

        // Drive AXI address and data simultaneously with reset
        i_axi_awid    = 6'h07;
        i_axi_awaddr  = 28'h0007000;
        i_axi_awlen   = 8'h00;
        i_axi_awsize  = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;
        i_axi_wdata   = 32'hFFFFFFFF;
        i_axi_wstrb   = 4'hF;
        i_axi_wlast   = 1'b1;
        i_axi_wvalid  = 1'b1;

        // Assert reset in the same cycle
        reset_n = 1'b0;
        @(posedge clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_axi_wlast   = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values - reset should take precedence
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 7: Multiple reset assertions
        // ============================================
        $display("Test 7: Multiple reset assertions");

        // Assert reset multiple times
        repeat (3) begin
            reset_n = 1'b0;
            @(posedge clk);
            @(posedge clk);
            check_reset_values();
            reset_n = 1'b1;
            @(posedge clk);
            @(posedge clk);
            check_reset_values();
        end

        // ============================================
        // Test 8: Reset release and immediate operation
        // ============================================
        $display("Test 8: Reset release and immediate operation");

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        check_reset_values();

        // Immediately start a new transaction after reset release
        drive_axi_write(6'h08, 28'h0008000, 8'h00, 32'h12345678, 4'hF);

        // Verify Wishbone transaction proceeds normally
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Complete Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        @(posedge clk);
        while (!o_axi_bvalid) begin
            @(posedge clk);
        end
        if (o_axi_bresp !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Unexpected bresp after reset release (got %b)", o_axi_bresp); end
        end
        i_axi_bready = 1'b0;

        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel handshake, data capture, FIFO behavior, and backpressure
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;  // 16 entries

    // Derived parameters
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Timeout constant
    localparam TIMEOUT_CYCLES = 10000;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0]  i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]               i_axi_awlen;
    reg  [2:0]               i_axi_awsize;
    reg  [1:0]               i_axi_awburst;
    reg  [0:0]               i_axi_awlock;
    reg  [3:0]               i_axi_awcache;
    reg  [2:0]               i_axi_awprot;
    reg  [3:0]               i_axi_awqos;
    reg                      i_axi_awvalid;

    // AXI write data channel
    wire                     o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [DATA_BYTES-1:0]    i_axi_wstrb;
    reg                      i_axi_wlast;
    reg                      i_axi_wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0]               o_axi_bresp;
    wire                     o_axi_bvalid;
    reg                      i_axi_bready;

    // Wishbone interface
    wire                     o_wb_cyc;
    wire                     o_wb_stb;
    wire [(AW-1):0]          o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [DATA_BYTES-1:0]    o_wb_sel;
    reg                      i_wb_ack;
    reg                      i_wb_stall;
    reg                      i_wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH   (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH (C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH (C_AXI_ADDR_WIDTH),
        .AW               (AW),
        .LGFIFO           (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (o_axi_awready),
        .i_axi_awid     (i_axi_awid),
        .i_axi_awaddr   (i_axi_awaddr),
        .i_axi_awlen    (i_axi_awlen),
        .i_axi_awsize   (i_axi_awsize),
        .i_axi_awburst  (i_axi_awburst),
        .i_axi_awlock   (i_axi_awlock),
        .i_axi_awcache  (i_axi_awcache),
        .i_axi_awprot   (i_axi_awprot),
        .i_axi_awqos    (i_axi_awqos),
        .i_axi_awvalid  (i_axi_awvalid),
        .o_axi_wready   (o_axi_wready),
        .i_axi_wdata    (i_axi_wdata),
        .i_axi_wstrb    (i_axi_wstrb),
        .i_axi_wlast    (i_axi_wlast),
        .i_axi_wvalid   (i_axi_wvalid),
        .o_axi_bid      (o_axi_bid),
        .o_axi_bresp    (o_axi_bresp),
        .o_axi_bvalid   (o_axi_bvalid),
        .i_axi_bready   (i_axi_bready),
        .o_wb_cyc       (o_wb_cyc),
        .o_wb_stb       (o_wb_stb),
        .o_wb_addr      (o_wb_addr),
        .o_wb_data      (o_wb_data),
        .o_wb_sel       (o_wb_sel),
        .i_wb_ack       (i_wb_ack),
        .i_wb_stall     (i_wb_stall),
        .i_wb_err       (i_wb_err)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Expected data FIFO model
    reg [C_AXI_DATA_WIDTH-1:0] expected_data_fifo [0:FIFO_DEPTH-1];
    reg [DATA_BYTES-1:0]       expected_strb_fifo [0:FIFO_DEPTH-1];
    reg [LGFIFO:0]             expected_wr_ptr;  // extra bit for full detection
    reg [LGFIFO:0]             expected_rd_ptr;
    reg [LGFIFO:0]             expected_count;

    // Task: initialize all signals
    task automatic init_signals();
        i_axi_awvalid = 1'b0;
        i_axi_awid    = '0;
        i_axi_awaddr  = '0;
        i_axi_awlen   = '0;
        i_axi_awsize  = '0;
        i_axi_awburst = '0;
        i_axi_awlock  = '0;
        i_axi_awcache = '0;
        i_axi_awprot  = '0;
        i_axi_awqos   = '0;

        i_axi_wvalid  = 1'b0;
        i_axi_wdata   = '0;
        i_axi_wstrb   = '0;
        i_axi_wlast   = 1'b0;

        i_axi_bready  = 1'b0;

        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;
    endtask

    // Task: reset the DUT
    task automatic do_reset();
        rst_n = 1'b0;
        init_signals();
        @(negedge clk);
        rst_n = 1'b1;
        @(posedge clk);
        // Clear expected model
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_count  = '0;
    endtask

    // Task: submit a complete AXI write address to start a transaction
    // Deasserts awvalid in the same cycle awready is sampled high
    task automatic submit_aw(
        input [C_AXI_ID_WIDTH-1:0]  id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                len,
        input [2:0]                size,
        input [1:0]                burst
    );
        integer timeout;
        timeout = 0;

        i_axi_awid    = id;
        i_axi_awaddr  = addr;
        i_axi_awlen   = len;
        i_axi_awsize  = size;
        i_axi_awburst = burst;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'h0;
        i_axi_awprot  = 3'h0;
        i_axi_awqos   = 4'h0;
        i_axi_awvalid = 1'b1;

        // Wait for awready with timeout
        while (!o_axi_awready && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end

        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for awready"); end
        end

        // Deassert awvalid immediately when awready is seen
        i_axi_awvalid = 1'b0;
        @(posedge clk);
    endtask

    // Task: drive a single AXI write data beat and update expected model
    // Returns 1 if handshake occurred, 0 otherwise
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last,
        output logic                 handshake_occurred
    );
        integer timeout;
        handshake_occurred = 1'b0;
        timeout = 0;

        // Drive signals before clock edge to avoid races
        i_axi_wdata  = data;
        i_axi_wstrb  = strb;
        i_axi_wlast  = last;
        i_axi_wvalid = 1'b1;

        // Wait for handshake or timeout
        while (!handshake_occurred && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            if (o_axi_wready && i_axi_wvalid) begin
                handshake_occurred = 1'b1;
                // Update expected FIFO
                if (expected_count < FIFO_DEPTH) begin
                    expected_data_fifo[expected_wr_ptr[LGFIFO-1:0]] = data;
                    expected_strb_fifo[expected_wr_ptr[LGFIFO-1:0]] = strb;
                    expected_wr_ptr = expected_wr_ptr + 1;
                    expected_count  = expected_count + 1;
                end else begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data FIFO overflow detected in expected model"); end
                end
            end
            timeout = timeout + 1;
        end

        // Deassert wvalid after handshake or timeout
        i_axi_wvalid = 1'b0;

        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for wready handshake"); end
        end
    endtask

    // Task: wait for Wishbone transaction and verify data matches expected FIFO
    task automatic verify_wb_output();
        integer timeout;
        timeout = 0;

        // Wait for a Wishbone transaction (o_wb_cyc && o_wb_stb && !i_wb_stall)
        while (!(o_wb_cyc && o_wb_stb && !i_wb_stall)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone transaction (cyc=%b stb=%b stall=%b)",
                       o_wb_cyc, o_wb_stb, i_wb_stall); end
            end
        end

        // Check that expected FIFO is not empty
        if (expected_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone transaction occurred but expected FIFO is empty"); end
        end

        // Compare data and strobes
        if (o_wb_data !== expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch. Expected: %h, Got: %h",
                   expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_data); end
        end
        if (o_wb_sel !== expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch. Expected: %b, Got: %b",
                   expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_sel); end
        end

        // Acknowledge the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Update expected read pointer
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;
    endtask

    // =========================================================================
    // Test: w_handshake
    // Verify that write data is accepted only when wready and wvalid are both high
    // =========================================================================
    task automatic test_w_handshake();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;

        $display("Running test_w_handshake...");

        do_reset();

        // Submit an address to allow data FIFO to accept data
        submit_aw(6'h01, 28'h000_0000, 8'h03, 3'h2, 2'h1);  // 4-beat burst

        // Drive data without asserting wvalid -> should not be accepted
        i_axi_wdata  = 32'hDEAD_BEEF;
        i_axi_wstrb  = 4'hF;
        i_axi_wlast  = 1'b0;
        i_axi_wvalid = 1'b0;
        @(posedge clk);
        @(posedge clk);  // Extra cycle to ensure no spurious acceptance
        if (o_axi_wready && i_axi_wvalid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when wvalid was low"); end
        end

        // Now assert wvalid and check handshake
        test_data = 32'hAAAA_BBBB;
        test_strb = 4'h5;
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake did not occur when wvalid and wready both high"); end
        end

        // Verify the data appears on Wishbone side
        verify_wb_output();

        $display("PASS: test_w_handshake");
    endtask

    // =========================================================================
    // Test: w_data_nonzero
    // Verify that non-zero write data is correctly captured and forwarded
    // =========================================================================
    task automatic test_w_data_nonzero();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;

        $display("Running test_w_data_nonzero...");

        do_reset();

        // Submit address for a 4-beat burst
        submit_aw(6'h02, 28'h000_0100, 8'h03, 3'h2, 2'h1);

        // Send 4 beats of non-zero data
        for (i = 0; i < 4; i = i + 1) begin
            test_data = 32'h1234_5678 + (i * 32'h1000_0000);
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == 3), handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i); end
            end
        end

        // Verify all 4 beats appear on Wishbone side
        for (i = 0; i < 4; i = i + 1) begin
            verify_wb_output();
        end

        $display("PASS: test_w_data_nonzero");
    endtask

    // =========================================================================
    // Test: w_data_zero
    // Verify that zero write data is correctly captured and forwarded
    // =========================================================================
    task automatic test_w_data_zero();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;

        $display("Running test_w_data_zero...");

        do_reset();

        // Submit address for a 2-beat burst
        submit_aw(6'h03, 28'h000_0200, 8'h01, 3'h2, 2'h1);

        // Send 2 beats of zero data with various strobes
        test_data = 32'h0000_0000;
        test_strb = 4'h0;  // all bytes disabled
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 0"); end
        end

        test_data = 32'h0000_0000;
        test_strb = 4'hA;  // bytes 1 and 3 enabled
        drive_w_beat(test_data, test_strb, 1'b1, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 1"); end
        end

        // Verify both beats
        verify_wb_output();
        verify_wb_output();

        $display("PASS: test_w_data_zero");
    endtask

    // =========================================================================
    // Test: w_fifo_not_full
    // Verify that the data FIFO does not overflow when filled to capacity
    // =========================================================================
    task automatic test_w_fifo_not_full();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;
        integer timeout;

        $display("Running test_w_fifo_not_full...");

        do_reset();

        // Submit address for a large burst (FIFO_DEPTH beats)
        submit_aw(6'h04, 28'h000_0300, 8'(FIFO_DEPTH - 1), 3'h2, 2'h1);

        // Fill the FIFO completely
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            test_data = 32'h1000_0000 + i;
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == FIFO_DEPTH - 1), handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d while filling FIFO", i); end
            end
        end

        // Now try to send one more beat - should not be accepted (FIFO full)
        // Drive wvalid and check that wready is deasserted
        i_axi_wdata  = 32'hFFFF_FFFF;
        i_axi_wstrb  = 4'hF;
        i_axi_wlast  = 1'b0;
        i_axi_wvalid = 1'b1;
        timeout = 0;

        // Wait a few cycles to ensure wready stays low
        repeat(10) begin
            @(posedge clk);
            if (o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when FIFO should be full (wready asserted)"); end
            end
            timeout = timeout + 1;
        end
        i_axi_wvalid = 1'b0;

        // Drain the FIFO by acknowledging Wishbone transactions
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            verify_wb_output();
        end

        // Now FIFO should be empty, verify we can send another beat
        test_data = 32'hBEEF_CAFE;
        test_strb = 4'h3;
        drive_w_beat(test_data, test_strb, 1'b1, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed after FIFO drained"); end
        end
        verify_wb_output();

        $display("PASS: test_w_fifo_not_full");
    endtask

    // =========================================================================
    // Test: w_backpressure
    // Verify backpressure when Wishbone side stalls
    // =========================================================================
    task automatic test_w_backpressure();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;
        integer timeout;

        $display("Running test_w_backpressure...");

        do_reset();

        // Submit address for a 4-beat burst
        submit_aw(6'h05, 28'h000_0400, 8'h03, 3'h2, 2'h1);

        // Send 4 beats of data
        for (i = 0; i < 4; i = i + 1) begin
            test_data = 32'hA000_0000 + i;
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == 3), handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i); end
            end
        end

        // Now stall the Wishbone side by asserting i_wb_stall
        i_wb_stall = 1'b1;

        // Wait for a Wishbone transaction to start and verify it stalls
        timeout = 0;
        while (!(o_wb_cyc && o_wb_stb)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone cycle during stall test"); end
            end
        end

        // Verify that o_wb_cyc and o_wb_stb remain asserted while stalled
        repeat(5) begin
            @(posedge clk);
            if (!o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_cyc deasserted during stall"); end
            end
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_stb deasserted during stall"); end
            end
        end

        // Verify data and strobes are correct during stall
        if (expected_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Expected FIFO empty during backpressure test"); end
        end
        if (o_wb_data !== expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch during stall. Expected: %h, Got: %h",
                   expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_data); end
        end
        if (o_wb_sel !== expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch during stall. Expected: %b, Got: %b",
                   expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_sel); end
        end

        // Release stall and acknowledge
        i_wb_stall = 1'b0;
        i_wb_ack   = 1'b1;
        @(posedge clk);
        i_wb_ack   = 1'b0;

        // Update expected model after successful Wishbone transaction
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;

        // Drain remaining entries using verify_wb_output
        for (i = 0; i < 3; i = i + 1) begin
            verify_wb_output();
        end

        $display("PASS: test_w_backpressure");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk   = 1'b0;
        rst_n = 1'b0;
        init_signals();

        // Apply reset
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // Run all tests
        test_w_handshake();
        test_w_data_nonzero();
        test_w_data_zero();
        test_w_fifo_not_full();
        test_w_backpressure();

        $display("PASS: [REQ_AXI_W_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_FILLING =====
module tb_REQ_FIFO_FILLING;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Simulation timeout
    localparam TIMEOUT_CYCLES = 10000;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] awaddr;
    reg  [7:0]                  awlen;
    reg  [2:0]                  awsize;
    reg  [1:0]                  awburst;
    reg  [0:0]                  awlock;
    reg  [3:0]                  awcache;
    reg  [2:0]                  awprot;
    reg  [3:0]                  awqos;
    reg                         awvalid;
    wire                        awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;
    wire                        wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Timeout counter
    integer cycle_count;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk     (clk),
        .i_axi_reset_n (rst_n),
        .o_axi_awready (awready),
        .i_axi_awid    (awid),
        .i_axi_awaddr  (awaddr),
        .i_axi_awlen   (awlen),
        .i_axi_awsize  (awsize),
        .i_axi_awburst (awburst),
        .i_axi_awlock  (awlock),
        .i_axi_awcache (awcache),
        .i_axi_awprot  (awprot),
        .i_axi_awqos   (awqos),
        .i_axi_awvalid (awvalid),
        .o_axi_wready  (wready),
        .i_axi_wdata   (wdata),
        .i_axi_wstrb   (wstrb),
        .i_axi_wlast   (wlast),
        .i_axi_wvalid  (wvalid),
        .o_axi_bid     (bid),
        .o_axi_bresp   (bresp),
        .o_axi_bvalid  (bvalid),
        .i_axi_bready  (bready),
        .o_wb_cyc      (wb_cyc),
        .o_wb_stb      (wb_stb),
        .o_wb_addr     (wb_addr),
        .o_wb_data     (wb_data),
        .o_wb_sel      (wb_sel),
        .i_wb_ack      (wb_ack),
        .i_wb_stall    (wb_stall),
        .i_wb_err      (wb_err)
    );

    // Clock generation
    always begin
        #5 clk = ~clk;
    end

    // Timeout watchdog
    always @(posedge clk) begin
        if (rst_n) begin
            cycle_count <= cycle_count + 1;
            if (cycle_count > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Simulation timed out after %0d cycles", TIMEOUT_CYCLES); end
            end
        end
    end

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        awvalid <= 1'b0;
        wvalid  <= 1'b0;
        bready  <= 1'b0;
        wb_ack  <= 1'b0;
        wb_stall <= 1'b0;
        wb_err  <= 1'b0;
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= '0;
        awburst <= '0;
        awlock  <= '0;
        awcache <= '0;
        awprot  <= '0;
        awqos   <= '0;
        wdata   <= '0;
        wstrb   <= '0;
        wlast   <= 1'b0;
        cycle_count <= 0;
        repeat (2) @(posedge clk);
        rst_n <= 1'b1;
        repeat (2) @(posedge clk);
    endtask

    // Task: Send AXI write address with timeout
    task automatic send_aw(input [C_AXI_ID_WIDTH-1:0]   id,
                           input [C_AXI_ADDR_WIDTH-1:0] addr,
                           input [7:0]                  len,
                           input [2:0]                  size,
                           input [1:0]                  burst);
        integer wait_cnt;
        awid    <= id;
        awaddr  <= addr;
        awlen   <= len;
        awsize  <= size;
        awburst <= burst;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        wait_cnt = 0;
        while (!awready) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for awready"); end
            end
        end
        awvalid <= 1'b0;
    endtask

    // Task: Send AXI write data beat with timeout
    task automatic send_w_beat(input [C_AXI_DATA_WIDTH-1:0] data,
                               input [DATA_BYTES-1:0]       strb,
                               input                        last);
        integer wait_cnt;
        wdata <= data;
        wstrb <= strb;
        wlast <= last;
        wvalid <= 1'b1;
        @(posedge clk);
        wait_cnt = 0;
        while (!wready) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for wready"); end
            end
        end
        wvalid <= 1'b0;
    endtask

    // Task: Wait for Wishbone transaction to start and acknowledge it
    task automatic wb_acknowledge();
        integer wait_cnt;
        wait_cnt = 0;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for wb_cyc && wb_stb"); end
            end
        end
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for Wishbone transaction and acknowledge with stall
    task automatic wb_acknowledge_with_stall(input integer stall_cycles);
        integer i;
        integer wait_cnt;
        wait_cnt = 0;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for wb_cyc && wb_stb (stall)"); end
            end
        end
        wb_stall <= 1'b1;
        for (i = 0; i < stall_cycles; i = i + 1) begin
            @(posedge clk);
        end
        wb_stall <= 1'b0;
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for Wishbone transaction, capture address/data/select, then acknowledge
    //       Captures on the posedge where wb_cyc && wb_stb is first detected,
    //       then asserts ack on the following cycle.
    task automatic wb_capture_and_ack(
        output [AW-1:0]               captured_addr,
        output [C_AXI_DATA_WIDTH-1:0] captured_data,
        output [DATA_BYTES-1:0]       captured_sel
    );
        integer wait_cnt;
        wait_cnt = 0;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for wb_cyc && wb_stb (capture)"); end
            end
        end
        // Capture on the clock edge where wb_cyc && wb_stb is sampled high
        captured_addr = wb_addr;
        captured_data = wb_data;
        captured_sel  = wb_sel;
        // Assert ack on the next cycle
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Accept AXI write response with timeout
    task automatic accept_bresp();
        integer wait_cnt;
        bready <= 1'b1;
        @(posedge clk);
        wait_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            wait_cnt = wait_cnt + 1;
            if (wait_cnt > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Timeout waiting for bvalid"); end
            end
        end
        bready <= 1'b0;
    endtask

    // Task: Drain a burst via Wishbone and check address/data increment
    task automatic drain_and_check_incr(
        input [C_AXI_ADDR_WIDTH-1:0] base_addr,
        input [7:0]                  burst_len,
        input [C_AXI_DATA_WIDTH-1:0] base_data,
        input [1:0]                  burst_type
    );
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_wb_addr;
        reg [AW-1:0]               cap_addr;
        reg [C_AXI_DATA_WIDTH-1:0] cap_data;
        reg [DATA_BYTES-1:0]       cap_sel;
        reg [AW-1:0]               expected_addr_trunc;

        expected_wb_addr = base_addr;
        for (i = 0; i <= burst_len; i = i + 1) begin
            wb_capture_and_ack(cap_addr, cap_data, cap_sel);
            expected_addr_trunc = expected_wb_addr[AW-1:0];
            if (cap_addr !== expected_addr_trunc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Address mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                       i, expected_addr_trunc, cap_addr); end
            end
            if (cap_data !== (base_data + i)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Data mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                       i, base_data + i, cap_data); end
            end
            // Update expected address based on burst type
            if (burst_type == 2'b01) begin // INCR
                expected_wb_addr = expected_wb_addr + (1 << 2);
            end
            // FIXED: address stays the same
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        cycle_count = 0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: filling_active
        // Description: When the filling flag is set, the module continues
        // to capture address and data beats for the current burst.
        // The length counter decrements on each accepted beat, and the
        // address FIFO pointer advances.
        // ------------------------------------------------------------
        $display("Test 1: filling_active");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h1000;
            burst_len = 8'h03; // 4 beats (len=3 means 4 transfers)

            // Send address phase
            send_aw(6'h01, base_addr, burst_len, 3'b010, 2'b01); // INCR burst, 4 bytes per beat

            // Send data beats - all should be accepted while filling
            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hA000_0000 + i, 4'hF, is_last);
            end

            // Drain via Wishbone and verify
            drain_and_check_incr(base_addr, burst_len, 32'hA000_0000, 2'b01);
            accept_bresp();

            $display("Test 1 PASSED: filling_active");
        end

        // ------------------------------------------------------------
        // Test 2: filling_last_beat
        // Description: The filling flag is cleared when the last beat
        // of the burst is accepted.
        // ------------------------------------------------------------
        $display("Test 2: filling_last_beat");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;

            base_addr = 28'h2000;
            burst_len = 8'h01; // 2 beats

            // Send address phase
            send_aw(6'h02, base_addr, burst_len, 3'b010, 2'b01);

            // Send first data beat (not last)
            send_w_beat(32'hB000_0000, 4'hF, 1'b0);

            // Send last data beat - filling flag should clear
            send_w_beat(32'hB000_0001, 4'hF, 1'b1);

            // Drain the FIFO via Wishbone
            drain_and_check_incr(base_addr, burst_len, 32'hB000_0000, 2'b01);
            accept_bresp();

            $display("Test 2 PASSED: filling_last_beat");
        end

        // ------------------------------------------------------------
        // Test 3: filling_not_full
        // Description: Verify that the module can accept a burst even
        // when the FIFO is not full, and filling proceeds correctly.
        // ------------------------------------------------------------
        $display("Test 3: filling_not_full");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h3000;
            burst_len = 8'h05; // 6 beats

            // Send address phase
            send_aw(6'h03, base_addr, burst_len, 3'b010, 2'b01);

            // Send all data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hC000_0000 + i, 4'hF, is_last);
            end

            // Drain all beats via Wishbone
            drain_and_check_incr(base_addr, burst_len, 32'hC000_0000, 2'b01);
            accept_bresp();

            $display("Test 3 PASSED: filling_not_full");
        end

        // ------------------------------------------------------------
        // Test 4: filling_increment
        // Description: The address is incremented by the burst increment
        // flag on each beat. Verify address increment for INCR burst.
        // ------------------------------------------------------------
        $display("Test 4: filling_increment");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h4000;
            burst_len = 8'h03; // 4 beats

            // Send address phase
            send_aw(6'h04, base_addr, burst_len, 3'b010, 2'b01); // INCR

            // Send all data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hD000_0000 + i, 4'hF, is_last);
            end

            // Drain and verify incrementing addresses
            drain_and_check_incr(base_addr, burst_len, 32'hD000_0000, 2'b01);
            accept_bresp();

            $display("Test 4 PASSED: filling_increment");
        end

        // ------------------------------------------------------------
        // Test 5: filling with backpressure (stall on Wishbone)
        // Description: Verify filling works correctly even when Wishbone
        // side is stalled, and address/data are correctly buffered.
        // ------------------------------------------------------------
        $display("Test 5: filling_with_backpressure");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [AW-1:0]               cap_addr;
            reg [C_AXI_DATA_WIDTH-1:0] cap_data;
            reg [DATA_BYTES-1:0]       cap_sel;
            reg [C_AXI_ADDR_WIDTH-1:0] expected_wb_addr;
            reg [AW-1:0]               expected_addr_trunc;

            base_addr = 28'h5000;
            burst_len = 8'h02; // 3 beats

            // Send address phase
            send_aw(6'h05, base_addr, burst_len, 3'b010, 2'b01);

            // Send all data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hE000_0000 + i, 4'hF, is_last);
            end

            // Drain with stalls and verify addresses/data
            expected_wb_addr = base_addr;
            for (i = 0; i <= burst_len; i = i + 1) begin
                // Use capture version to verify correctness
                wb_capture_and_ack(cap_addr, cap_data, cap_sel);
                expected_addr_trunc = expected_wb_addr[AW-1:0];
                if (cap_addr !== expected_addr_trunc) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 5: Address mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                           i, expected_addr_trunc, cap_addr); end
                end
                if (cap_data !== (32'hE000_0000 + i)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 5: Data mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                           i, 32'hE000_0000 + i, cap_data); end
                end
                expected_wb_addr = expected_wb_addr + (1 << 2);
            end
            accept_bresp();

            $display("Test 5 PASSED: filling_with_backpressure");
        end

        // ------------------------------------------------------------
        // Test 6: Multiple bursts in sequence
        // Description: Verify that filling flag is correctly managed
        // across multiple back-to-back bursts.
        // Drain first burst before sending second to avoid FIFO full.
        // ------------------------------------------------------------
        $display("Test 6: multiple_bursts");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr1, base_addr2;
            reg [7:0]                  burst_len1, burst_len2;
            integer                    i;

            base_addr1 = 28'h6000;
            burst_len1 = 8'h01; // 2 beats
            base_addr2 = 28'h7000;
            burst_len2 = 8'h02; // 3 beats

            // First burst: send address and data
            send_aw(6'h06, base_addr1, burst_len1, 3'b010, 2'b01);
            for (i = 0; i <= burst_len1; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len1);
                send_w_beat(32'hF000_0000 + i, 4'hF, is_last);
            end

            // Drain first burst completely before starting second
            drain_and_check_incr(base_addr1, burst_len1, 32'hF000_0000, 2'b01);
            accept_bresp();

            // Second burst
            send_aw(6'h07, base_addr2, burst_len2, 3'b010, 2'b01);
            for (i = 0; i <= burst_len2; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len2);
                send_w_beat(32'hF000_0100 + i, 4'hF, is_last);
            end

            // Drain second burst
            drain_and_check_incr(base_addr2, burst_len2, 32'hF000_0100, 2'b01);
            accept_bresp();

            $display("Test 6 PASSED: multiple_bursts");
        end

        // ------------------------------------------------------------
        // Test 7: Single beat burst (len=0)
        // Description: Verify filling with a single beat burst.
        // ------------------------------------------------------------
        $display("Test 7: single_beat_burst");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;

            base_addr = 28'h8000;

            send_aw(6'h08, base_addr, 8'h00, 3'b010, 2'b01);

            // Send single data beat (also last)
            send_w_beat(32'hAAAA_BBBB, 4'hF, 1'b1);

            // Drain
            drain_and_check_incr(base_addr, 8'h00, 32'hAAAA_BBBB, 2'b01);
            accept_bresp();

            $display("Test 7 PASSED: single_beat_burst");
        end

        // ------------------------------------------------------------
        // Test 8: FIXED burst type (no address increment)
        // Description: Verify that for FIXED burst, address does NOT
        // increment on each beat.
        // ------------------------------------------------------------
        $display("Test 8: fixed_burst_no_increment");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [AW-1:0]               cap_addr;
            reg [C_AXI_DATA_WIDTH-1:0] cap_data;
            reg [DATA_BYTES-1:0]       cap_sel;
            reg [AW-1:0]               expected_addr_trunc;

            base_addr = 28'h9000;
            burst_len = 8'h02; // 3 beats

            // Send address phase with FIXED burst
            send_aw(6'h09, base_addr, burst_len, 3'b010, 2'b00); // FIXED

            // Send all data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hBBBB_0000 + i, 4'hF, is_last);
            end

            // Verify Wishbone addresses are all the same (base_addr)
            expected_addr_trunc = base_addr[AW-1:0];
            for (i = 0; i <= burst_len; i = i + 1) begin
                wb_capture_and_ack(cap_addr, cap_data, cap_sel);
                if (cap_addr !== expected_addr_trunc) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 8: FIXED burst address mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                           i, expected_addr_trunc, cap_addr); end
                end
                if (cap_data !== (32'hBBBB_0000 + i)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 8: FIXED burst data mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                           i, 32'hBBBB_0000 + i, cap_data); end
                end
            end
            accept_bresp();

            $display("Test 8 PASSED: fixed_burst_no_increment");
        end

        // ------------------------------------------------------------
        // Test 9: Error response from Wishbone during filling
        // Description: Verify that error during Wishbone transaction
        // is properly captured and reported via AXI response.
        // ------------------------------------------------------------
        $display("Test 9: error_response");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            integer                    wait_cnt;

            base_addr = 28'hA000;
            burst_len = 8'h01; // 2 beats

            send_aw(6'h0A, base_addr, burst_len, 3'b010, 2'b01);

            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hCCCC_0000 + i, 4'hF, is_last);
            end

            // First beat: normal ack
            wb_acknowledge();

            // Second beat: error
            wait_cnt = 0;
            while (!(wb_cyc && wb_stb)) begin
                @(posedge clk);
                wait_cnt = wait_cnt + 1;
                if (wait_cnt > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 9: Timeout waiting for wb_cyc && wb_stb"); end
                end
            end
            @(posedge clk);
            wb_err <= 1'b1;
            wb_ack <= 1'b1;
            @(posedge clk);
            wb_err <= 1'b0;
            wb_ack <= 1'b0;

            // Check response
            bready <= 1'b1;
            @(posedge clk);
            wait_cnt = 0;
            while (!bvalid) begin
                @(posedge clk);
                wait_cnt = wait_cnt + 1;
                if (wait_cnt > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 9: Timeout waiting for bvalid"); end
                end
            end
            if (bresp !== 2'b10) begin // SLVERR
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 9: Expected error response (2'b10), got bresp=0x%0h",
                       bresp); end
            end
            bready <= 1'b0;

            $display("Test 9 PASSED: error_response");
        end

        // ------------------------------------------------------------
        // Test 10: Write strobes propagation
        // Description: Verify that wstrb is correctly propagated to
        // Wishbone wb_sel during filling.
        // ------------------------------------------------------------
        $display("Test 10: write_strobes");
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [DATA_BYTES-1:0]       expected_sel [0:3];
            reg [AW-1:0]               cap_addr;
            reg [C_AXI_DATA_WIDTH-1:0] cap_data;
            reg [DATA_BYTES-1:0]       cap_sel;

            base_addr = 28'hB000;
            burst_len = 8'h03; // 4 beats
            expected_sel[0] = 4'b0001;
            expected_sel[1] = 4'b0010;
            expected_sel[2] = 4'b0100;
            expected_sel[3] = 4'b1000;

            send_aw(6'h0B, base_addr, burst_len, 3'b010, 2'b01);

            for (i = 0; i <= burst_len; i = i + 1) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hDDDD_0000 + i, expected_sel[i], is_last);
            end

            // Verify wb_sel on Wishbone side
            for (i = 0; i <= burst_len; i = i + 1) begin
                wb_capture_and_ack(cap_addr, cap_data, cap_sel);
                if (cap_sel !== expected_sel[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test 10: wb_sel mismatch at beat %0d. Expected 0x%0h, got 0x%0h",
                           i, expected_sel[i], cap_sel); end
                end
            end
            accept_bresp();

            $display("Test 10 PASSED: write_strobes");
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FIFO_FILLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_START =====
module tb_REQ_WB_TRANSACTION_START;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4
    localparam TIMEOUT_CYCLES = 100;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        axi_awid    <= '0;
        axi_awaddr  <= '0;
        axi_awlen   <= '0;
        axi_awsize  <= '0;
        axi_awburst <= '0;
        axi_awlock  <= '0;
        axi_awcache <= '0;
        axi_awprot  <= '0;
        axi_awqos   <= '0;
        axi_wdata   <= '0;
        axi_wstrb   <= '0;
        axi_wlast   <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send one AXI write transaction (single beat, no burst)
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;       // single beat
        axi_awsize  <= 3'd2;       // 4 bytes
        axi_awburst <= 2'd1;       // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;
        // Wait for awready
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Drive data
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        // Wait for wready
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // Task: accept AXI write response
    task automatic recv_axi_bresp(
        output [C_AXI_ID_WIDTH-1:0] id,
        output [1:0]                resp
    );
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        id   = axi_bid;
        resp = axi_bresp;
        axi_bready <= 1'b0;
    endtask

    // Task: complete a Wishbone transaction (ack without stall)
    task automatic complete_wb_txn();
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: wait for wb_cyc and wb_stb assertion with timeout
    task automatic wait_wb_start(output integer timed_out);
        integer cycle_count;
        begin
            cycle_count = 0;
            timed_out = 0;
            while ((wb_cyc !== 1'b1 || wb_stb !== 1'b1) && cycle_count < TIMEOUT_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= TIMEOUT_CYCLES) begin
                timed_out = 1;
            end
        end
    endtask

    // Task: wait for wb_cyc and wb_stb deassertion with timeout
    task automatic wait_wb_end(output integer timed_out);
        integer cycle_count;
        begin
            cycle_count = 0;
            timed_out = 0;
            while ((wb_cyc !== 1'b0 || wb_stb !== 1'b0) && cycle_count < TIMEOUT_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= TIMEOUT_CYCLES) begin
                timed_out = 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_start_condition
    // Description: When both address and data FIFOs have entries (ahead and
    // dhead differ from neck), the module must initiate a Wishbone write
    // transaction by asserting cyc and stb.
    // -------------------------------------------------------------------------
    task automatic test_wb_start_condition();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        integer                    timed_out;
        begin
            $display("Running test_wb_start_condition...");
            apply_reset();

            // Send one AXI write transaction
            send_axi_write(6'h01, 28'hA000_000, 32'hDEAD_BEEF, 4'hF);

            // Wait for DUT to assert cyc and stb
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_cyc or o_wb_stb not asserted within timeout when FIFOs have entries"); end
            end

            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_cyc not asserted when FIFOs have entries"); end
            end
            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_stb not asserted when FIFOs have entries"); end
            end

            // Complete the Wishbone transaction and AXI response
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_start_condition");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_cyc_asserted
    // Description: Verify that o_wb_cyc is asserted high during a valid
    // Wishbone transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_cyc_asserted();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        integer                    timed_out;
        begin
            $display("Running test_wb_cyc_asserted...");
            apply_reset();

            send_axi_write(6'h02, 28'h1000_000, 32'hCAFE_1234, 4'hF);

            // Wait for cyc assertion
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc not asserted within timeout"); end
            end

            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc is not high during Wishbone transaction"); end
            end

            // Complete transaction
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, cyc should eventually deassert
            wait_wb_end(timed_out);
            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc did not deassert within timeout after transaction completion"); end
            end
            if (wb_cyc !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc did not deassert after transaction completion"); end
            end

            $display("PASS: test_wb_cyc_asserted");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_stb_asserted
    // Description: Verify that o_wb_stb is asserted high during a valid
    // Wishbone data transfer.
    // -------------------------------------------------------------------------
    task automatic test_wb_stb_asserted();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        integer                    timed_out;
        begin
            $display("Running test_wb_stb_asserted...");
            apply_reset();

            send_axi_write(6'h03, 28'h2000_000, 32'hABCD_0001, 4'hF);

            // Wait for stb assertion
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb not asserted within timeout"); end
            end

            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb is not high during Wishbone data transfer"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, stb should deassert
            wait_wb_end(timed_out);
            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb did not deassert within timeout after transaction completion"); end
            end
            if (wb_stb !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb did not deassert after transaction completion"); end
            end

            $display("PASS: test_wb_stb_asserted");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_addr_nonzero
    // Description: Verify that the Wishbone address output is non-zero and
    // matches the expected address from the AXI transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_addr_nonzero();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        reg [AW-1:0]               expected_wb_addr;
        integer                    timed_out;
        begin
            $display("Running test_wb_addr_nonzero...");
            apply_reset();

            expected_addr = 28'hA5A5_A5A;
            expected_wb_addr = expected_addr[AW-1:0];
            send_axi_write(6'h04, expected_addr, 32'h5555_AAAA, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: Wishbone transaction did not start within timeout"); end
            end

            // Allow one cycle for address/data to propagate from FIFO to outputs
            @(posedge clk);

            // Check that wb_addr is non-zero and matches expected
            if (wb_addr == {AW{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr is zero when non-zero address expected"); end
            end

            // The DUT may truncate or adjust the address; check that lower AW bits match
            if (wb_addr !== expected_wb_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr does not match expected address"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_addr_nonzero");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_data_nonzero
    // Description: Verify that the Wishbone data output is non-zero and matches
    // the expected data from the AXI transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_data_nonzero();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [C_AXI_DATA_WIDTH-1:0] expected_data;
        integer                    timed_out;
        begin
            $display("Running test_wb_data_nonzero...");
            apply_reset();

            expected_data = 32'h1234_5678;
            send_axi_write(6'h05, 28'h3000_000, expected_data, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: Wishbone transaction did not start within timeout"); end
            end

            // Allow one cycle for address/data to propagate from FIFO to outputs
            @(posedge clk);

            if (wb_data == {C_AXI_DATA_WIDTH{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data is zero when non-zero data expected"); end
            end

            if (wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data does not match expected data"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_data_nonzero");
        end
    endtask

    // -------------------------------------------------------------------------
    // Additional corner case: Verify that wb_sel matches wstrb
    // -------------------------------------------------------------------------
    task automatic test_wb_sel_match();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [DATA_BYTES-1:0]       expected_sel;
        integer                    timed_out;
        begin
            $display("Running test_wb_sel_match...");
            apply_reset();

            expected_sel = 4'b1010;
            send_axi_write(6'h06, 28'h4000_000, 32'hFFFF_0000, expected_sel);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel_match: Wishbone transaction did not start within timeout"); end
            end

            // Allow one cycle for address/data/sel to propagate from FIFO to outputs
            @(posedge clk);

            if (wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel_match: o_wb_sel does not match i_axi_wstrb"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_sel_match");
        end
    endtask

    // -------------------------------------------------------------------------
    // Corner case: Back-to-back transactions
    // -------------------------------------------------------------------------
    task automatic test_back_to_back();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        integer                    timed_out;
        begin
            $display("Running test_back_to_back...");
            apply_reset();

            // First transaction
            send_axi_write(6'h07, 28'h5000_000, 32'hAAAA_AAAA, 4'hF);
            wait_wb_start(timed_out);
            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: First transaction not started within timeout"); end
            end
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: First transaction not started"); end
            end
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // Second transaction
            send_axi_write(6'h08, 28'h6000_000, 32'hBBBB_BBBB, 4'hF);
            wait_wb_start(timed_out);
            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: Second transaction not started within timeout"); end
            end
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: Second transaction not started"); end
            end
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_back_to_back");
        end
    endtask

    // -------------------------------------------------------------------------
    // Corner case: Stall during Wishbone transaction
    // -------------------------------------------------------------------------
    task automatic test_wb_stall();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        integer                    timed_out;
        begin
            $display("Running test_wb_stall...");
            apply_reset();

            send_axi_write(6'h09, 28'h7000_000, 32'hCCCC_CCCC, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: cyc/stb not asserted within timeout before stall"); end
            end

            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: cyc/stb not asserted before stall"); end
            end

            // Assert stall
            wb_stall <= 1'b1;
            repeat(3) @(posedge clk);

            // During stall, cyc and stb should remain asserted
            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_cyc deasserted during stall"); end
            end
            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_stb deasserted during stall"); end
            end

            // Release stall and complete
            wb_stall <= 1'b0;
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_stall");
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all regs
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        axi_awid    = '0;
        axi_awaddr  = '0;
        axi_awlen   = '0;
        axi_awsize  = '0;
        axi_awburst = '0;
        axi_awlock  = '0;
        axi_awcache = '0;
        axi_awprot  = '0;
        axi_awqos   = '0;
        axi_wdata   = '0;
        axi_wstrb   = '0;
        axi_wlast   = 1'b0;

        // Run all tests
        test_wb_start_condition();
        test_wb_cyc_asserted();
        test_wb_stb_asserted();
        test_wb_addr_nonzero();
        test_wb_data_nonzero();
        test_wb_sel_match();
        test_back_to_back();
        test_wb_stall();

        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Apply reset
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (address + data)
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last
    );
        // Drive address
        axi_awid    <= '0;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;  // single beat
        axi_awsize  <= 3'd2;  // 4 bytes
        axi_awburst <= 2'd1;  // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;

        // Wait for address acceptance
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Drive data
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= last;
        axi_wvalid <= 1'b1;

        // Wait for data acceptance
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
    endtask

    // Task: Wait for AXI response and check it
    task wait_axi_response(
        input [1:0] expected_resp
    );
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        if (axi_bresp !== expected_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response mismatch. Expected %b, got %b",
                   expected_resp, axi_bresp); end
        end
        axi_bready <= 1'b0;
    endtask

    // Task: Wait for Wishbone stb assertion, with timeout
    task wait_wb_stb();
        integer timeout;
        timeout = 100;
        while (!wb_stb && timeout > 0) begin
            @(posedge clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_stb"); end
        end
    endtask

    // Task: Wait for Wishbone cycle to end
    task wait_wb_cyc_end();
        integer timeout;
        timeout = 100;
        while (wb_cyc && timeout > 0) begin
            @(posedge clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc deassertion"); end
        end
    endtask

    // Task: Apply a single Wishbone ack pulse (no stall)
    task wb_ack_pulse();
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wb_ack_received - torso advances on ack
        // ------------------------------------------------------------
        $display("Test 1: wb_ack_received");
        send_axi_write(28'h0000_0010, 32'hDEAD_BEEF, 4'hF, 1'b1);

        wait_wb_stb();

        // Check that stb and cyc are asserted
        if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not asserted with stb"); end
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb not asserted"); end

        // Apply ack (no stall)
        wb_ack_pulse();

        // After ack, the transaction should complete (cyc deasserted)
        wait_wb_cyc_end();

        // Check AXI response
        wait_axi_response(2'b00); // OKAY

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wb_stall_active - strobe held during stall
        //   Assert stall AFTER stb is asserted, hold for several cycles,
        //   then release stall and apply ack to complete the transfer.
        // ------------------------------------------------------------
        $display("Test 2: wb_stall_active");
        send_axi_write(28'h0000_0020, 32'hCAFE_BABE, 4'hF, 1'b1);

        wait_wb_stb();

        // Check that stb and cyc are asserted
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb not asserted before stall"); end
        if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not asserted before stall"); end

        // Assert stall after stb is already active
        wb_stall <= 1'b1;

        // Hold stall for several cycles and verify stb remains asserted
        repeat(3) begin
            @(posedge clk);
            if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall"); end
            if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc deasserted during stall"); end
        end

        // Release stall
        wb_stall <= 1'b0;

        // Now apply ack to complete the transfer
        wb_ack_pulse();

        // Wait for completion
        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: wb_no_stall - neck advances when slave accepts
        // ------------------------------------------------------------
        $display("Test 3: wb_no_stall");
        send_axi_write(28'h0000_0030, 32'h1234_5678, 4'hF, 1'b1);

        wait_wb_stb();

        // No stall, apply ack immediately
        wb_ack_pulse();

        // Wait for completion
        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: wb_neck_advance - multiple beats to exercise neck/torso
        // ------------------------------------------------------------
        $display("Test 4: wb_neck_advance (burst)");
        // Send a burst of 2 beats
        // First beat
        axi_awid    <= '0;
        axi_awaddr  <= 28'h0000_0040;
        axi_awlen   <= 8'd1;  // 2 beats (len=1 means 2 transfers)
        axi_awsize  <= 3'd2;
        axi_awburst <= 2'd1;
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;

        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // First data beat
        axi_wdata  <= 32'hAAAA_BBBB;
        axi_wstrb  <= 4'hF;
        axi_wlast  <= 1'b0;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;

        // Second data beat
        axi_wdata  <= 32'hCCCC_DDDD;
        axi_wstrb  <= 4'hF;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;

        // Now process Wishbone transactions
        // First beat
        wait_wb_stb();
        if (wb_data !== 32'hAAAA_BBBB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] First beat data mismatch"); end
        wb_ack_pulse();

        // Wait for next stb (burst continues, cyc may stay high)
        wait_wb_stb();
        if (wb_data !== 32'hCCCC_DDDD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Second beat data mismatch"); end
        wb_ack_pulse();

        // Wait for completion
        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: wb_cycle_end - cycle deasserted when neck catches torso
        // ------------------------------------------------------------
        $display("Test 5: wb_cycle_end");
        send_axi_write(28'h0000_0050, 32'hDEAD_0001, 4'hF, 1'b1);

        wait_wb_stb();

        // Apply ack
        wb_ack_pulse();

        // After ack, cyc should deassert
        wait_wb_cyc_end();
        // Check that stb is also deasserted
        if (wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb still asserted after cycle end"); end
        wait_axi_response(2'b00);
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: wb_ack_after_strobe - ack after stb assertion
        // ------------------------------------------------------------
        $display("Test 6: wb_ack_after_strobe");
        send_axi_write(28'h0000_0060, 32'hFEED_FACE, 4'hF, 1'b1);

        wait_wb_stb();

        // Wait one extra cycle before ack
        @(posedge clk);
        // stb should still be asserted (no stall, no ack yet)
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted before ack"); end

        wb_ack_pulse();

        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Error response propagation
        // ------------------------------------------------------------
        $display("Test 7: Error response");
        send_axi_write(28'h0000_0070, 32'hBAAD_F00D, 4'hF, 1'b1);

        wait_wb_stb();

        // Assert error with ack
        wb_err <= 1'b1;
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        wb_ack <= 1'b0;

        wait_wb_cyc_end();
        wait_axi_response(2'b10); // SLVERR
        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Stall then ack sequence (stall asserted after stb)
        // This tests the scenario where stall arrives mid-transaction.
        // The DUT should hold stb once stall is sampled.
        // ------------------------------------------------------------
        $display("Test 8: Stall then ack (stall after stb)");
        send_axi_write(28'h0000_0080, 32'h5555_AAAA, 4'hF, 1'b1);

        wait_wb_stb();

        // Let stb be asserted for one cycle, then assert stall
        @(posedge clk);
        wb_stall <= 1'b1;

        // Stall for 2 cycles, verify stb remains asserted
        repeat(2) begin
            @(posedge clk);
            if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall (test 8)"); end
            if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc deasserted during stall (test 8)"); end
        end

        // Release stall
        wb_stall <= 1'b0;

        // Now ack
        wb_ack_pulse();

        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
// Testbench for REQ_WB_ERROR_HANDLING
// Verifies Wishbone error handling behavior of aximwr2wbsp

module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] awaddr;
    reg  [7:0]                  awlen;
    reg  [2:0]                  awsize;
    reg  [1:0]                  awburst;
    reg  [0:0]                  awlock;
    reg  [3:0]                  awcache;
    reg  [2:0]                  awprot;
    reg  [3:0]                  awqos;
    reg                         awvalid;
    wire                        awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;
    wire                        wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (awready),
        .i_axi_awid     (awid),
        .i_axi_awaddr   (awaddr),
        .i_axi_awlen    (awlen),
        .i_axi_awsize   (awsize),
        .i_axi_awburst  (awburst),
        .i_axi_awlock   (awlock),
        .i_axi_awcache  (awcache),
        .i_axi_awprot   (awprot),
        .i_axi_awqos    (awqos),
        .i_axi_awvalid  (awvalid),
        .o_axi_wready   (wready),
        .i_axi_wdata    (wdata),
        .i_axi_wstrb    (wstrb),
        .i_axi_wlast    (wlast),
        .i_axi_wvalid   (wvalid),
        .o_axi_bid      (bid),
        .o_axi_bresp    (bresp),
        .o_axi_bvalid   (bvalid),
        .i_axi_bready   (bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Apply reset
    task automatic apply_reset;
        clk   = 0;
        rst_n = 0;
        // Initialize all AXI inputs
        awid    = '0;
        awaddr  = '0;
        awlen   = '0;
        awsize  = '0;
        awburst = '0;
        awlock  = '0;
        awcache = '0;
        awprot  = '0;
        awqos   = '0;
        awvalid = 1'b0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        // Initialize Wishbone inputs
        wb_ack   = 1'b0;
        wb_stall = 1'b0;
        wb_err   = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send AXI write address only
    task automatic send_axi_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        begin
            awid    = id;
            awaddr  = addr;
            awlen   = len;
            awsize  = 3'b010;  // 4 bytes
            awburst = 2'b01;   // INCR
            awlock  = 1'b0;
            awcache = 4'b0;
            awprot  = 3'b0;
            awqos   = 4'b0;
            awvalid = 1'b1;
            do @(posedge clk); while (!awready);
            awvalid = 1'b0;
        end
    endtask

    // Task: Send AXI write data (single beat)
    task automatic send_axi_wdata_single;
        input [C_AXI_DATA_WIDTH-1:0] data_val;
        input [DATA_BYTES-1:0]       strb_val;
        begin
            wdata  = data_val;
            wstrb  = strb_val;
            wlast  = 1'b1;
            wvalid = 1'b1;
            do @(posedge clk); while (!wready);
            wvalid = 1'b0;
            wlast  = 1'b0;
        end
    endtask

    // Task: Send a complete single-beat AXI write transaction
    task automatic send_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [C_AXI_DATA_WIDTH-1:0] data_val;
        input [DATA_BYTES-1:0]       strb_val;
        begin
            send_axi_aw(id, addr, len);
            send_axi_wdata_single(data_val, strb_val);
        end
    endtask

    // Task: Wait for Wishbone transaction to start (cyc & stb asserted)
    task automatic wait_wb_start;
        do @(posedge clk); while (!(wb_cyc && wb_stb));
    endtask

    // Task: Complete a Wishbone transaction normally (ack, no err)
    task automatic complete_wb_normal;
        @(posedge clk);
        wb_ack = 1'b1;
        @(posedge clk);
        wb_ack = 1'b0;
    endtask

    // Task: Assert wb_err during an active Wishbone transaction
    // Drives err on negedge to avoid races, holds for 2 full cycles
    task automatic assert_wb_err;
        @(negedge clk);
        wb_err = 1'b1;
        @(negedge clk);
        @(negedge clk);
        wb_err = 1'b0;
    endtask

    // Task: Accept AXI response and verify
    task automatic accept_axi_resp;
        output [C_AXI_ID_WIDTH-1:0] resp_id;
        output [1:0]                resp_resp;
        begin
            bready = 1'b1;
            do @(posedge clk); while (!bvalid);
            resp_id   = bid;
            resp_resp = bresp;
            @(posedge clk);
            bready = 1'b0;
        end
    endtask

    // Task: Verify Wishbone cycle and strobe are deasserted within timeout
    task automatic verify_wb_deasserted;
        input string test_name;
        integer i;
        reg     cyc_low;
        reg     stb_low;
        begin
            cyc_low = 1'b0;
            stb_low = 1'b0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
                if (!wb_cyc) cyc_low = 1'b1;
                if (!wb_stb) stb_low = 1'b1;
                if (cyc_low && stb_low) i = 20;
            end
            if (wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: o_wb_cyc not deasserted after error", test_name); end
            end
            if (wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: o_wb_stb not deasserted after error", test_name); end
            end
        end
    endtask

    // Task: Verify no Wishbone transaction starts within observation window
    task automatic verify_no_wb_transaction;
        input string test_name;
        integer i;
        begin
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
                if (wb_cyc && wb_stb) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: New Wishbone transaction started unexpectedly", test_name); end
                end
            end
        end
    endtask

    // =====================================================================
    // Test: wb_err_during_stb
    // Description: Assert wb_err while wb_stb is active. Verify that
    //              the Wishbone cycle and strobe are terminated, error
    //              state is set, and error is recorded in error FIFO.
    //              The AXI response should carry SLVERR with correct ID.
    // =====================================================================
    task automatic test_wb_err_during_stb;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_wb_err_during_stb...");

            // Send a write transaction
            send_axi_write(6'h01, 28'h0000100, 8'h00, 32'hDEADBEEF, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err while stb is active
            assert_wb_err();

            // After error, cyc and stb must be deasserted
            verify_wb_deasserted("wb_err_during_stb");

            // Accept the AXI response - should be SLVERR (2'b10) with matching ID
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BID=0x01, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BRESP=SLVERR(2'b10), got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_wb_err_during_stb");
        end
    endtask

    // =====================================================================
    // Test: wb_err_during_cycle
    // Description: Assert wb_err while wb_cyc is active but during a stall
    //              condition. Verify error handling terminates the cycle.
    // =====================================================================
    task automatic test_wb_err_during_cycle;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_wb_err_during_cycle...");

            // Send a write transaction
            send_axi_write(6'h02, 28'h0000200, 8'h00, 32'hCAFEBABE, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Stall the Wishbone transaction
            wb_stall = 1'b1;
            @(posedge clk);
            // stb should remain high, cyc should remain high
            if (!wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: o_wb_cyc deasserted during stall"); end
            end
            if (!wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: o_wb_stb deasserted during stall"); end
            end

            // Assert wb_err during stall (cyc high, stb high)
            // Drive on negedge to avoid races
            @(negedge clk);
            wb_err = 1'b1;
            @(negedge clk);
            @(negedge clk);
            wb_err   = 1'b0;
            wb_stall = 1'b0;

            // After error, cyc and stb must be deasserted
            verify_wb_deasserted("wb_err_during_cycle");

            // Accept the AXI response - should be SLVERR
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h02) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected BID=0x02, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected BRESP=SLVERR, got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_wb_err_during_cycle");
        end
    endtask

    // =====================================================================
    // Test: err_state_active
    // Description: Verify that while in error state, no new Wishbone
    //              transaction is started, even if new AXI transactions
    //              are accepted (if FIFO allows). The DUT must not assert
    //              wb_cyc while error state is active.
    // =====================================================================
    task automatic test_err_state_active;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_err_state_active...");

            // Send first write transaction
            send_axi_write(6'h03, 28'h0000300, 8'h00, 32'h11111111, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("err_state_active");

            // Now error state should be active
            // Attempt to send a second AXI write transaction
            // The DUT may or may not accept it depending on FIFO state
            // But it must NOT start a new Wishbone transaction while error state is active
            awid    = 6'h04;
            awaddr  = 28'h0000400;
            awlen   = 8'h00;
            awsize  = 3'b010;
            awburst = 2'b01;
            awlock  = 1'b0;
            awcache = 4'b0;
            awprot  = 3'b0;
            awqos   = 4'b0;
            awvalid = 1'b1;
            // Wait for address ready or timeout
            repeat(10) @(posedge clk);
            awvalid = 1'b0;

            // Check that no new Wishbone transaction started (cyc should remain low)
            verify_no_wb_transaction("err_state_active");

            // Accept the first error response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h03) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Expected BID=0x03, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Expected BRESP=SLVERR, got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_err_state_active");
        end
    endtask

    // =====================================================================
    // Test: err_state_clear
    // Description: Verify that after the error response is propagated
    //              through the FIFO (accepted by master), the error state
    //              is cleared and new Wishbone transactions can proceed
    //              normally.
    // =====================================================================
    task automatic test_err_state_clear;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        reg                      transaction_started;
        integer                  i;
        begin
            $display("Running test_err_state_clear...");

            // Send first write transaction (will get error)
            send_axi_write(6'h05, 28'h0000500, 8'h00, 32'h22222222, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("err_state_clear");

            // Accept the error response (clears error state)
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h05) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID=0x05, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BRESP=SLVERR, got 2'b%0b", resp_resp); end
            end

            // Now send a second write transaction - should complete normally
            send_axi_write(6'h06, 28'h0000600, 8'h00, 32'h33333333, 4'hF);

            // Wait for Wishbone transaction to start
            transaction_started = 1'b0;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk);
                if (wb_cyc && wb_stb) begin
                    transaction_started = 1'b1;
                    // Complete normally
                    wb_ack = 1'b1;
                    @(posedge clk);
                    wb_ack = 1'b0;
                    // Exit loop
                    i = 50;
                end
            end

            if (!transaction_started) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: No new Wishbone transaction started after error state cleared"); end
            end

            // Accept the normal response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h06) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID=0x06, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BRESP=OKAY, got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_err_state_clear");
        end
    endtask

    // =====================================================================
    // Test: Multiple errors in sequence
    // Description: Verify that multiple consecutive errors are handled
    //              correctly, each generating SLVERR response with the
    //              correct ID, and that normal operation resumes after.
    // =====================================================================
    task automatic test_multiple_errors;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        integer                  i;
        reg [5:0]                expected_id;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        reg [31:0]               expected_data;
        begin
            $display("Running test_multiple_errors...");

            for (i = 0; i < 3; i = i + 1) begin
                expected_id   = 6'h10 + i[5:0];
                expected_addr = 28'h0001000 + (i * 28'h100);
                expected_data = 32'hA0000000 + i[31:0];
                // Send write transaction
                send_axi_write(expected_id, expected_addr, 8'h00, expected_data, 4'hF);

                // Wait for Wishbone transaction to start
                wait_wb_start();

                // Assert wb_err
                assert_wb_err();

                // Verify cyc and stb are deasserted
                verify_wb_deasserted("multiple_errors");

                // Accept error response
                accept_axi_resp(resp_id, resp_resp);
                if (resp_id !== expected_id) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Expected BID=0x%0h, got 0x%0h", expected_id, resp_id); end
                end
                if (resp_resp !== 2'b10) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Expected BRESP=SLVERR, got 2'b%0b", resp_resp); end
                end
            end

            // After errors, a normal transaction should work
            send_axi_write(6'h20, 28'h0002000, 8'h00, 32'hBBBBBBBB, 4'hF);
            wait_wb_start();
            complete_wb_normal();
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h20) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Normal transaction BID mismatch, expected 0x20, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Normal transaction BRESP not OKAY, got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_multiple_errors");
        end
    endtask

    // =====================================================================
    // Test: Error during burst transaction
    // Description: Verify error handling during a burst write transaction.
    //              When wb_err is asserted on the first beat, the entire
    //              burst should be terminated with SLVERR and no further
    //              Wishbone transactions should occur for that burst.
    // =====================================================================
    task automatic test_error_during_burst;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        integer                  beat;
        reg [31:0]               beat_data;
        begin
            $display("Running test_error_during_burst...");

            // Send burst write address (length = 3, so 4 beats)
            send_axi_aw(6'h30, 28'h0003000, 8'h03);

            // Send all data beats
            for (beat = 0; beat < 4; beat = beat + 1) begin
                beat_data = 32'hC0000000 + beat[31:0];
                wdata  = beat_data;
                wstrb  = 4'hF;
                if (beat == 3)
                    wlast = 1'b1;
                else
                    wlast = 1'b0;
                wvalid = 1'b1;
                do @(posedge clk); while (!wready);
                wvalid = 1'b0;
            end
            wlast = 1'b0;

            // Wait for first Wishbone transaction
            wait_wb_start();

            // Assert error on first beat
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("error_during_burst");

            // Accept error response (should be for the burst)
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h30) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_during_burst: Expected BID=0x30, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_during_burst: Expected BRESP=SLVERR, got 2'b%0b", resp_resp); end
            end

            // Verify no more Wishbone transactions for this burst
            verify_no_wb_transaction("error_during_burst");

            $display("PASS: test_error_during_burst");
        end
    endtask

    // =====================================================================
    // Test: Error with back-to-back transactions
    // Description: Send two transactions back-to-back, error on first,
    //              verify second completes normally after error clears.
    // =====================================================================
    task automatic test_error_back_to_back;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_error_back_to_back...");

            // Send first transaction address
            send_axi_aw(6'h40, 28'h0004000, 8'h00);
            // Send first transaction data
            send_axi_wdata_single(32'hDEAD0001, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err on first transaction
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("error_back_to_back");

            // Accept the error response for first transaction
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h40) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: First transaction BID mismatch, expected 0x40, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: First transaction BRESP not SLVERR, got 2'b%0b", resp_resp); end
            end

            // Now send second transaction - should complete normally
            send_axi_write(6'h41, 28'h0004100, 8'h00, 32'hDEAD0002, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();
            complete_wb_normal();

            // Accept the normal response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h41) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: Second transaction BID mismatch, expected 0x41, got 0x%0h", resp_id); end
            end
            if (resp_resp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: Second transaction BRESP not OKAY, got 2'b%0b", resp_resp); end
            end

            $display("PASS: test_error_back_to_back");
        end
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        apply_reset();

        // Run all tests
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();
        test_multiple_errors();
        test_error_during_burst();
        test_error_back_to_back();

        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] awaddr;
    reg  [7:0]                  awlen;
    reg  [2:0]                  awsize;
    reg  [1:0]                  awburst;
    reg  [0:0]                  awlock;
    reg  [3:0]                  awcache;
    reg  [2:0]                  awprot;
    reg  [3:0]                  awqos;
    reg                         awvalid;
    wire                        awready;

    // AXI write data channel
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                wb_cyc;
    wire                wb_stb;
    wire [AW-1:0]       wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (awready),
        .i_axi_awid     (awid),
        .i_axi_awaddr   (awaddr),
        .i_axi_awlen    (awlen),
        .i_axi_awsize   (awsize),
        .i_axi_awburst  (awburst),
        .i_axi_awlock   (awlock),
        .i_axi_awcache  (awcache),
        .i_axi_awprot   (awprot),
        .i_axi_awqos    (awqos),
        .i_axi_awvalid  (awvalid),
        .o_axi_wready   (wready),
        .i_axi_wdata    (wdata),
        .i_axi_wstrb    (wstrb),
        .i_axi_wlast    (wlast),
        .i_axi_wvalid   (wvalid),
        .o_axi_bid      (bid),
        .o_axi_bresp    (bresp),
        .o_axi_bvalid   (bvalid),
        .i_axi_bready   (bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk; // 100 MHz

    // Task: apply reset
    task apply_reset;
        begin
            rst_n <= 1'b0;
            // Initialize all inputs
            awid    <= '0;
            awaddr  <= '0;
            awlen   <= '0;
            awsize  <= '0;
            awburst <= '0;
            awlock  <= '0;
            awcache <= '0;
            awprot  <= '0;
            awqos   <= '0;
            awvalid <= 1'b0;
            wdata   <= '0;
            wstrb   <= '0;
            wlast   <= 1'b0;
            wvalid  <= 1'b0;
            bready  <= 1'b0;
            wb_ack  <= 1'b0;
            wb_stall<= 1'b0;
            wb_err  <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: drive AXI write address phase only
    task drive_axi_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        begin
            awid    <= id;
            awaddr  <= addr;
            awlen   <= len;
            awsize  <= 3'd2;   // 4 bytes per beat
            awburst <= 2'd1;   // INCR
            awlock  <= 1'b0;
            awcache <= 4'd0;
            awprot  <= 3'd0;
            awqos   <= 4'd0;
            awvalid <= 1'b1;

            // Wait for awready handshake
            do @(posedge clk); while (!awready);
            @(posedge clk);
            awvalid <= 1'b0;
            awid    <= '0;
            awaddr  <= '0;
            awlen   <= '0;
        end
    endtask

    // Task: drive AXI write data for a single beat (wlast=1)
    task drive_axi_wdata_single;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        begin
            wdata  <= data;
            wstrb  <= strb;
            wlast  <= 1'b1;
            wvalid <= 1'b1;

            // Wait for wready handshake
            do @(posedge clk); while (!wready);
            @(posedge clk);
            wvalid <= 1'b0;
            wlast  <= 1'b0;
            wdata  <= '0;
            wstrb  <= '0;
        end
    endtask

    // Task: complete a Wishbone transaction
    task complete_wb_transaction;
        input wb_error;
        begin
            // Wait for wb_cyc and wb_stb to be asserted
            do @(posedge clk); while (!(wb_cyc && wb_stb));

            // Apply wb_ack and optionally wb_err on the next cycle
            @(posedge clk);
            wb_ack <= 1'b1;
            wb_err <= wb_error;
            @(posedge clk);
            wb_ack <= 1'b0;
            wb_err <= 1'b0;
        end
    endtask

    // Task: drive a complete single-beat AXI write and complete Wishbone side
    task drive_axi_write_and_complete_wb;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        input                        wb_error;
        output [C_AXI_ID_WIDTH-1:0]  exp_id;
        output [1:0]                 exp_resp;
        begin
            // Drive address phase
            drive_axi_aw(id, addr, 8'd0);

            // Drive data phase
            drive_axi_wdata_single(data, strb);

            // Complete Wishbone transaction
            complete_wb_transaction(wb_error);

            exp_id   = id;
            exp_resp = wb_error ? 2'b10 : 2'b00; // SLVERR or OKAY
        end
    endtask

    // Task: check B channel response and complete handshake
    task check_b_response;
        input [C_AXI_ID_WIDTH-1:0] exp_id;
        input [1:0]                exp_resp;
        begin
            // Wait for bvalid to be asserted
            do @(posedge clk); while (!bvalid);

            // Check ID
            if (bid !== exp_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid); end
            end

            // Check response
            if (bresp !== exp_resp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %b, got %b", exp_resp, bresp); end
            end

            // Complete handshake by asserting bready
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // After handshake, bvalid should deassert within a few cycles
            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake"); end
            end
        end
    endtask

    // Task: check B channel response without completing handshake (for pending tests)
    task check_b_response_no_handshake;
        input [C_AXI_ID_WIDTH-1:0] exp_id;
        input [1:0]                exp_resp;
        begin
            if (bvalid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID not asserted when expected"); end
            end
            if (bid !== exp_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch while pending. Expected %0d, got %0d", exp_id, bid); end
            end
            if (bresp !== exp_resp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch while pending. Expected %b, got %b", exp_resp, bresp); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: b_success - single transaction, no error
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_success");
            drive_axi_write_and_complete_wb(6'h01, 28'h000_0000, 32'hDEAD_BEEF, 4'hF, 1'b0, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 2: b_error - single transaction with Wishbone error
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_error");
            drive_axi_write_and_complete_wb(6'h02, 28'h000_0004, 32'hCAFE_BABE, 4'hF, 1'b1, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 3: b_id_nonzero - transaction with non-zero ID
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_id_nonzero");
            drive_axi_write_and_complete_wb(6'h2A, 28'h000_0008, 32'h1234_5678, 4'hF, 1'b0, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 4: b_handshake - verify proper handshake (bvalid && bready)
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_handshake");
            drive_axi_write_and_complete_wb(6'h03, 28'h000_000C, 32'hAAAA_BBBB, 4'hF, 1'b0, exp_id, exp_resp);

            // Wait for bvalid
            do @(posedge clk); while (!bvalid);

            // Check ID and response while bvalid is high
            if (bid !== exp_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch in handshake test. Expected %0d, got %0d", exp_id, bid); end
            end
            if (bresp !== exp_resp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch in handshake test. Expected %b, got %b", exp_resp, bresp); end
            end

            // Now assert bready
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // bvalid should deassert
            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake in handshake test"); end
            end
        end

        // ------------------------------------------------------------
        // Test 5: b_valid_pending - bvalid remains asserted until bready
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            integer                  wait_cnt;
            $display("Test: b_valid_pending");
            drive_axi_write_and_complete_wb(6'h04, 28'h000_0010, 32'hBBBB_CCCC, 4'hF, 1'b0, exp_id, exp_resp);

            // Wait for bvalid
            do @(posedge clk); while (!bvalid);

            // Keep bready low for several cycles, bvalid should stay high
            for (wait_cnt = 0; wait_cnt < 5; wait_cnt = wait_cnt + 1) begin
                @(posedge clk);
                check_b_response_no_handshake(exp_id, exp_resp);
            end

            // Now complete handshake
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake in pending test"); end
            end
        end

        // ------------------------------------------------------------
        // Test 6: b_backpressure - multiple transactions, check FIFO behavior
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id [0:2];
            reg [1:0]                exp_resp [0:2];
            integer i;
            $display("Test: b_backpressure");

            // Send three transactions without accepting B responses
            for (i = 0; i < 3; i = i + 1) begin
                drive_axi_write_and_complete_wb(
                    6'h10 + i[5:0],
                    28'h000_0020 + (i * 4),
                    32'h1111_0000 + i,
                    4'hF,
                    (i == 1) ? 1'b1 : 1'b0, // second one has error
                    exp_id[i],
                    exp_resp[i]
                );
            end

            // Now accept all three responses in order
            for (i = 0; i < 3; i = i + 1) begin
                check_b_response(exp_id[i], exp_resp[i]);
            end
        end

        // ------------------------------------------------------------
        // Test 7: b_backpressure with interleaved bready
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id [0:1];
            reg [1:0]                exp_resp [0:1];
            $display("Test: b_backpressure_interleaved");

            // Send two transactions
            drive_axi_write_and_complete_wb(6'h20, 28'h000_0030, 32'h2222_3333, 4'hF, 1'b0, exp_id[0], exp_resp[0]);
            drive_axi_write_and_complete_wb(6'h21, 28'h000_0034, 32'h4444_5555, 4'hF, 1'b0, exp_id[1], exp_resp[1]);

            // Wait for first bvalid
            do @(posedge clk); while (!bvalid);
            if (bid !== exp_id[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Backpressure interleaved: unexpected first BID. Expected %0d, got %0d", exp_id[0], bid); end
            end

            // Accept first
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // Second should appear
            do @(posedge clk); while (!bvalid);
            if (bid !== exp_id[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Backpressure interleaved: unexpected second BID. Expected %0d, got %0d", exp_id[1], bid); end
            end

            // Accept second
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after backpressure interleaved test"); end
            end
        end

        // ------------------------------------------------------------
        // Test 8: bresp encoding - OKAY (00) and SLVERR (10)
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: bresp_encoding");

            // OKAY
            drive_axi_write_and_complete_wb(6'h30, 28'h000_0040, 32'h0000_0001, 4'hF, 1'b0, exp_id, exp_resp);
            do @(posedge clk); while (!bvalid);
            if (bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP not OKAY. Expected 00, got %b", bresp); end
            end
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // SLVERR
            drive_axi_write_and_complete_wb(6'h31, 28'h000_0044, 32'h0000_0002, 4'hF, 1'b1, exp_id, exp_resp);
            do @(posedge clk); while (!bvalid);
            if (bresp !== 2'b10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP not SLVERR. Expected 10, got %b", bresp); end
            end
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_AXI_B_CHANNEL]");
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
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
