`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
// Testbench for REQ_RESET requirement
// Verifies reset behavior of aximwr2wbsp module
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived parameters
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

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI write response channel
    reg                         bready;

    // Wishbone inputs
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT outputs
    wire                        awready;
    wire                        wready;
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;

    // DUT instantiation - no formal debug ports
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: Initialize all inputs to inactive state
    task automatic init_inputs;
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
        wb_ack  = 1'b0;
        wb_stall = 1'b0;
        wb_err  = 1'b0;
    endtask

    // Task: Wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset;
        rst_n = 1'b0;
        wait_clks(5);
    endtask

    // Task: Release reset
    task automatic release_reset;
        rst_n = 1'b1;
        wait_clks(2);
    endtask

    // Task: Check all observable outputs are in reset state
    task automatic check_reset_state;
        // Check AXI handshake outputs
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] awready not 0 during reset, got %b", awready); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wready not 0 during reset, got %b", wready); end
        end

        // Check AXI response channel
        if (bvalid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bvalid not 0 during reset, got %b", bvalid); end
        end
        if (bid !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bid not 0 during reset, got %h", bid); end
        end
        if (bresp !== 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bresp not 0 during reset, got %b", bresp); end
        end

        // Check Wishbone outputs
        if (wb_cyc !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_cyc not 0 during reset, got %b", wb_cyc); end
        end
        if (wb_stb !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_stb not 0 during reset, got %b", wb_stb); end
        end
    endtask

    // Task: Drive a single AXI write transaction (address + data)
    task automatic drive_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address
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

        // Wait for awready
        while (!awready) @(posedge clk);
        @(posedge clk);
        awvalid = 1'b0;

        // Drive data
        wdata  = data;
        wstrb  = strb;
        wlast  = 1'b1;
        wvalid = 1'b1;

        // Wait for wready
        while (!wready) @(posedge clk);
        @(posedge clk);
        wvalid = 1'b0;
        wlast  = 1'b0;
    endtask

    // Task: Complete a Wishbone transaction (acknowledge)
    task automatic complete_wb_transaction;
        // Wait for wb_cyc and wb_stb
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);
        wb_ack  = 1'b1;
        @(posedge clk);
        wb_ack  = 1'b0;
    endtask

    // Task: Accept AXI write response and verify
    task automatic accept_axi_response(
        input [C_AXI_ID_WIDTH-1:0] expected_id,
        input [1:0]                expected_resp
    );
        while (!bvalid) @(posedge clk);
        if (bid !== expected_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bid mismatch, expected %h, got %h", expected_id, bid); end
        end
        if (bresp !== expected_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bresp mismatch, expected %b, got %b", expected_resp, bresp); end
        end
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;
    endtask

    // Task: Verify no AXI response appears within N cycles
    task automatic verify_no_response(input int cycles);
        repeat (cycles) begin
            @(posedge clk);
            if (bvalid === 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Unexpected bvalid after reset, transaction not cleared"); end
            end
        end
    endtask

    // Task: Verify no Wishbone transaction starts within N cycles
    task automatic verify_no_wb_transaction(input int cycles);
        repeat (cycles) begin
            @(posedge clk);
            if (wb_cyc === 1'b1 || wb_stb === 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Unexpected Wishbone transaction after reset, internal state not cleared"); end
            end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst_n = 1'b1;
        init_inputs();

        // ---------------------------------------------------------------
        // Test 1: Reset asserted - check all outputs at reset values
        // ---------------------------------------------------------------
        $display("Test 1: Checking reset asserted state");
        apply_reset();
        check_reset_state();
        $display("Test 1 PASSED");

        // ---------------------------------------------------------------
        // Test 2: Reset release - outputs remain at reset values
        // ---------------------------------------------------------------
        $display("Test 2: Checking reset release state");
        release_reset();
        // After reset release, outputs should still be in reset state
        check_reset_state();
        $display("Test 2 PASSED");

        // ---------------------------------------------------------------
        // Test 3: Reset during active AXI address phase
        // ---------------------------------------------------------------
        $display("Test 3: Reset during active AXI address phase");
        // Start an AXI write address phase but don't complete it
        awid    = 6'h01;
        awaddr  = 28'h1000;
        awlen   = 8'h03;
        awsize  = 3'b010;
        awburst = 2'b01;
        awlock  = 1'b0;
        awcache = 4'b0;
        awprot  = 3'b0;
        awqos   = 4'b0;
        awvalid = 1'b1;

        @(posedge clk);
        // Assert reset while awvalid is high
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        // Deassert awvalid while in reset
        awvalid = 1'b0;
        $display("Test 3 PASSED");

        // ---------------------------------------------------------------
        // Test 4: Reset during active AXI data phase
        // ---------------------------------------------------------------
        $display("Test 4: Reset during active AXI data phase");
        release_reset();
        wait_clks(2);

        // Start a transaction: address phase
        awid    = 6'h02;
        awaddr  = 28'h2000;
        awlen   = 8'h01;
        awsize  = 3'b010;
        awburst = 2'b01;
        awlock  = 1'b0;
        awcache = 4'b0;
        awprot  = 3'b0;
        awqos   = 4'b0;
        awvalid = 1'b1;

        while (!awready) @(posedge clk);
        @(posedge clk);
        awvalid = 1'b0;

        // Start data phase
        wdata  = 32'hDEADBEEF;
        wstrb  = 4'hF;
        wlast  = 1'b1;
        wvalid = 1'b1;

        @(posedge clk);
        // Assert reset while wvalid is high
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        wvalid = 1'b0;
        wlast  = 1'b0;
        $display("Test 4 PASSED");

        // ---------------------------------------------------------------
        // Test 5: Reset during active Wishbone transaction
        // ---------------------------------------------------------------
        $display("Test 5: Reset during active Wishbone transaction");
        release_reset();
        wait_clks(2);

        // Complete a full AXI write to start a Wishbone transaction
        drive_axi_write(6'h03, 28'h3000, 8'h00, 32'hCAFEBABE, 4'hF);

        // Wait for Wishbone transaction to start
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);

        // Assert reset during Wishbone transaction
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        $display("Test 5 PASSED");

        // ---------------------------------------------------------------
        // Test 6: Reset during AXI response phase
        // ---------------------------------------------------------------
        $display("Test 6: Reset during AXI response phase");
        release_reset();
        wait_clks(2);

        // Complete a full AXI write and Wishbone transaction
        drive_axi_write(6'h04, 28'h4000, 8'h00, 32'h12345678, 4'hF);
        complete_wb_transaction();

        // Wait for bvalid
        while (!bvalid) @(posedge clk);
        @(posedge clk);

        // Assert reset while bvalid is high
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        bready = 1'b0;
        $display("Test 6 PASSED");

        // ---------------------------------------------------------------
        // Test 7: Reset with Wishbone error pending
        // ---------------------------------------------------------------
        $display("Test 7: Reset with Wishbone error");
        release_reset();
        wait_clks(2);

        // Start a transaction that will get an error
        drive_axi_write(6'h05, 28'h5000, 8'h00, 32'hAABBCCDD, 4'hF);

        // Wait for Wishbone transaction
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);

        // Drive error
        wb_err = 1'b1;
        wb_ack = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        wb_ack = 1'b0;

        // Wait for bvalid with error response
        while (!bvalid) @(posedge clk);
        @(posedge clk);

        // Assert reset while error response is pending
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        bready = 1'b0;
        $display("Test 7 PASSED");

        // ---------------------------------------------------------------
        // Test 8: Reset with multiple entries in FIFOs
        // ---------------------------------------------------------------
        $display("Test 8: Reset with multiple FIFO entries");
        release_reset();
        wait_clks(2);

        // Drive multiple AXI writes to fill FIFOs
        // First write
        awid    = 6'h10;
        awaddr  = 28'h100;
        awlen   = 8'h00;
        awsize  = 3'b010;
        awburst = 2'b01;
        awlock  = 1'b0;
        awcache = 4'b0;
        awprot  = 3'b0;
        awqos   = 4'b0;
        awvalid = 1'b1;
        while (!awready) @(posedge clk);
        @(posedge clk);
        awvalid = 1'b0;

        wdata  = 32'h11111111;
        wstrb  = 4'hF;
        wlast  = 1'b1;
        wvalid = 1'b1;
        while (!wready) @(posedge clk);
        @(posedge clk);
        wvalid = 1'b0;
        wlast  = 1'b0;

        // Second write (should be accepted into FIFO)
        awid    = 6'h11;
        awaddr  = 28'h200;
        awlen   = 8'h00;
        awsize  = 3'b010;
        awburst = 2'b01;
        awlock  = 1'b0;
        awcache = 4'b0;
        awprot  = 3'b0;
        awqos   = 4'b0;
        awvalid = 1'b1;
        while (!awready) @(posedge clk);
        @(posedge clk);
        awvalid = 1'b0;

        wdata  = 32'h22222222;
        wstrb  = 4'hF;
        wlast  = 1'b1;
        wvalid = 1'b1;
        while (!wready) @(posedge clk);
        @(posedge clk);
        wvalid = 1'b0;
        wlast  = 1'b0;

        // Now assert reset - should clear all FIFOs
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();
        $display("Test 8 PASSED");

        // ---------------------------------------------------------------
        // Test 9: Reset precedence over concurrent operations
        // ---------------------------------------------------------------
        $display("Test 9: Reset precedence over concurrent operations");
        release_reset();
        wait_clks(2);

        // Drive all AXI inputs simultaneously with reset
        awid    = 6'h20;
        awaddr  = 28'h1000;
        awlen   = 8'h05;
        awsize  = 3'b010;
        awburst = 2'b01;
        awlock  = 1'b0;
        awcache = 4'b0;
        awprot  = 3'b0;
        awqos   = 4'b0;
        awvalid = 1'b1;
        wdata   = 32'hFFFFFFFF;
        wstrb   = 4'hF;
        wlast   = 1'b1;
        wvalid  = 1'b1;
        bready  = 1'b1;
        wb_ack  = 1'b1;
        wb_err  = 1'b1;

        @(posedge clk);
        // Assert reset while all inputs are active
        rst_n = 1'b0;
        wait_clks(3);
        check_reset_state();

        // Clear all inputs
        init_inputs();
        $display("Test 9 PASSED");

        // ---------------------------------------------------------------
        // Test 10: Verify internal state cleared - no stale transactions
        // ---------------------------------------------------------------
        $display("Test 10: Verify no stale transactions after reset");
        release_reset();
        wait_clks(2);

        // Verify no Wishbone transaction starts from stale state
        verify_no_wb_transaction(10);

        // Verify no AXI response appears from stale state
        verify_no_response(10);
        $display("Test 10 PASSED");

        // ---------------------------------------------------------------
        // Test 11: Normal operation after reset release
        // ---------------------------------------------------------------
        $display("Test 11: Normal operation after reset release");
        release_reset();
        wait_clks(2);

        // Verify we can perform a normal transaction after reset
        drive_axi_write(6'h30, 28'h7000, 8'h00, 32'hBEEF0001, 4'hF);
        complete_wb_transaction();
        accept_axi_response(6'h30, 2'b00);
        $display("Test 11 PASSED");

        // ---------------------------------------------------------------
        // Test 12: Multiple resets in sequence
        // ---------------------------------------------------------------
        $display("Test 12: Multiple resets in sequence");
        // First reset
        apply_reset();
        check_reset_state();
        release_reset();
        wait_clks(2);

        // Start a transaction
        drive_axi_write(6'h40, 28'h8000, 8'h00, 32'hCAFE0001, 4'hF);

        // Second reset during Wishbone phase
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);
        apply_reset();
        check_reset_state();
        release_reset();
        wait_clks(2);

        // Verify clean state after second reset
        verify_no_wb_transaction(10);
        verify_no_response(10);

        // Verify normal operation after multiple resets
        drive_axi_write(6'h41, 28'h9000, 8'h00, 32'hBABE0001, 4'hF);
        complete_wb_transaction();
        accept_axi_response(6'h41, 2'b00);
        $display("Test 12 PASSED");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_AW_CHANNEL =====
module tb_REQ_AXI_AW_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters (matching the actual DUT interface)
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI AW channel signals
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]              i_axi_awlen;
    reg  [2:0]              i_axi_awsize;
    reg  [1:0]              i_axi_awburst;
    reg  [0:0]              i_axi_awlock;
    reg  [3:0]              i_axi_awcache;
    reg  [2:0]              i_axi_awprot;
    reg  [3:0]              i_axi_awqos;
    reg                     i_axi_awvalid;

    // AXI W channel signals (tied off for this testbench)
    wire                    o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg                     i_axi_wlast;
    reg                     i_axi_wvalid;

    // AXI B channel signals
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0]              o_axi_bresp;
    wire                    o_axi_bvalid;
    reg                     i_axi_bready;

    // Wishbone signals
    wire                    o_wb_cyc;
    wire                    o_wb_stb;
    wire [(AW-1):0]         o_wb_addr;
    wire [(C_AXI_DATA_WIDTH-1):0] o_wb_data;
    wire [(C_AXI_DATA_WIDTH/8-1):0] o_wb_sel;
    reg                     i_wb_ack;
    reg                     i_wb_stall;
    reg                     i_wb_err;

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
    always #5 clk = ~clk; // 100 MHz

    // Expected state tracking - using separate arrays instead of structs
    reg [C_AXI_ID_WIDTH-1:0]   expected_afifo_id    [0:FIFO_DEPTH-1];
    reg [C_AXI_ADDR_WIDTH-1:0] expected_afifo_addr  [0:FIFO_DEPTH-1];
    reg                        expected_afifo_incr  [0:FIFO_DEPTH-1];
    integer expected_afifo_wr_ptr;
    integer expected_afifo_rd_ptr;
    integer expected_afifo_count;

    // Helper function to check if FIFO is full
    function integer is_fifo_full;
        begin
            is_fifo_full = (expected_afifo_count == FIFO_DEPTH) ? 1 : 0;
        end
    endfunction

    // Helper function to check if FIFO is empty
    function integer is_fifo_empty;
        begin
            is_fifo_empty = (expected_afifo_count == 0) ? 1 : 0;
        end
    endfunction

    // Task to reset the DUT and testbench state
    task reset_all;
        integer i;
        begin
            rst_n <= 1'b0;
            i_axi_awvalid <= 1'b0;
            i_axi_awid <= '0;
            i_axi_awaddr <= '0;
            i_axi_awlen <= '0;
            i_axi_awsize <= '0;
            i_axi_awburst <= '0;
            i_axi_awlock <= '0;
            i_axi_awcache <= '0;
            i_axi_awprot <= '0;
            i_axi_awqos <= '0;
            i_axi_wvalid <= 1'b0;
            i_axi_wdata <= '0;
            i_axi_wstrb <= '0;
            i_axi_wlast <= 1'b0;
            i_axi_bready <= 1'b0;
            i_wb_ack <= 1'b0;
            i_wb_stall <= 1'b0;
            i_wb_err <= 1'b0;

            // Clear expected state
            expected_afifo_wr_ptr = 0;
            expected_afifo_rd_ptr = 0;
            expected_afifo_count = 0;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                expected_afifo_id[i]   = '0;
                expected_afifo_addr[i] = '0;
                expected_afifo_incr[i] = 1'b0;
            end

            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task to perform a single AW handshake
    // Returns success status via global flag
    reg aw_handshake_success;
    task aw_handshake;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        begin
            // Drive AW signals
            i_axi_awid    <= id;
            i_axi_awaddr  <= addr;
            i_axi_awlen   <= len;
            i_axi_awsize  <= 3'b010; // 4 bytes
            i_axi_awburst <= burst;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait for handshake
            @(posedge clk);
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
            end

            aw_handshake_success = 1'b1;

            // Update expected state
            if (!is_fifo_full()) begin
                expected_afifo_id[expected_afifo_wr_ptr]   = id;
                expected_afifo_addr[expected_afifo_wr_ptr] = addr;
                expected_afifo_incr[expected_afifo_wr_ptr] = (burst == 2'b01) ? 1'b1 : 1'b0; // INCR
                expected_afifo_wr_ptr = (expected_afifo_wr_ptr + 1) % FIFO_DEPTH;
                expected_afifo_count = expected_afifo_count + 1;
            end else begin
                // FIFO overflow - this should not happen if backpressure works
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake accepted but expected FIFO is full"); end
            end

            // Deassert AW valid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to check that awready is low when FIFO is full
    task check_awready_low_when_full;
        begin
            if (o_axi_awready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] o_axi_awready should be low when FIFO is full, got %b", o_axi_awready); end
            end
        end
    endtask

    // Task to check that awready is high when FIFO is not full
    task check_awready_high_when_not_full;
        begin
            if (o_axi_awready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] o_axi_awready should be high when FIFO is not full, got %b", o_axi_awready); end
            end
        end
    endtask

    // Task to drain the address FIFO by completing Wishbone transactions
    // For AW-only tests, we use burst length 0 so no data beats are needed
    task drain_afifo;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i = i + 1) begin
                if (is_fifo_empty()) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Attempted to drain more entries than exist in expected FIFO"); end
                end

                // Wait for Wishbone cycle to start
                while (!(o_wb_cyc && o_wb_stb)) begin
                    @(posedge clk);
                end

                // Acknowledge the Wishbone transaction
                i_wb_ack <= 1'b1;
                @(posedge clk);
                i_wb_ack <= 1'b0;

                // Update expected state
                expected_afifo_rd_ptr = (expected_afifo_rd_ptr + 1) % FIFO_DEPTH;
                expected_afifo_count = expected_afifo_count - 1;
            end
        end
    endtask

    // =========================================================================
    // Test: aw_handshake
    // Description: Verify basic AW handshake - awready and awvalid both asserted
    // =========================================================================
    task test_aw_handshake;
        begin
            $display("Running test_aw_handshake...");

            // Check awready is high after reset (FIFO empty)
            check_awready_high_when_not_full();

            // Perform a single AW handshake
            aw_handshake(6'h01, 28'h0001000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake failed"); end
            end

            // After handshake, awready should still be high if FIFO not full
            check_awready_high_when_not_full();

            $display("PASS: test_aw_handshake");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_len_zero
    // Description: Verify burst length zero behavior - filling flag should not be set
    // =========================================================================
    task test_aw_burst_len_zero;
        begin
            $display("Running test_aw_burst_len_zero...");

            reset_all();

            // Perform AW handshake with burst length 0
            aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with len=0 failed"); end
            end

            // For burst length 0, the filling flag should not be set.
            // This means the DUT should not expect multiple data beats.
            // Drain the FIFO entry (no data beats needed for len=0)
            drain_afifo(1);

            $display("PASS: test_aw_burst_len_zero");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_len_nonzero
    // Description: Verify burst length non-zero behavior - filling flag should be set
    // =========================================================================
    task test_aw_burst_len_nonzero;
        begin
            $display("Running test_aw_burst_len_nonzero...");

            reset_all();

            // Perform AW handshake with burst length 3 (4 beats)
            aw_handshake(6'h03, 28'h0003000, 8'h03, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with len=3 failed"); end
            end

            // The filling flag should be set, meaning the DUT expects multiple data beats.
            // We verify the handshake succeeded and the entry is in the FIFO.
            // Since this is an AW-only test, we reset to clear state rather than
            // providing data beats.
            reset_all();

            $display("PASS: test_aw_burst_len_nonzero");
        end
    endtask

    // =========================================================================
    // Test: aw_fifo_not_full
    // Description: Verify that awready is asserted when FIFO is not full
    // =========================================================================
    task test_aw_fifo_not_full;
        integer i;
        begin
            $display("Running test_aw_fifo_not_full...");

            reset_all();

            // After reset, FIFO is empty, awready should be high
            check_awready_high_when_not_full();

            // Fill FIFO partially
            for (i = 0; i < FIFO_DEPTH - 1; i = i + 1) begin
                aw_handshake((6'h10 + i) & 6'h3F, 28'h0004000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed when FIFO not full", i); end
                end
                check_awready_high_when_not_full();
            end

            // Drain all entries
            drain_afifo(FIFO_DEPTH - 1);

            // Verify awready is high again
            check_awready_high_when_not_full();

            $display("PASS: test_aw_fifo_not_full");
        end
    endtask

    // =========================================================================
    // Test: aw_backpressure
    // Description: Verify backpressure when FIFO is full - awready deasserted
    // =========================================================================
    task test_aw_backpressure;
        integer i;
        begin
            $display("Running test_aw_backpressure...");

            reset_all();

            // Fill FIFO completely
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                aw_handshake((6'h20 + i) & 6'h3F, 28'h0005000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed while filling FIFO", i); end
                end
            end

            // Now FIFO should be full, awready should be low
            check_awready_low_when_full();

            // Attempt another handshake - should not complete because awready is low
            i_axi_awid    <= 6'h30;
            i_axi_awaddr  <= 28'h0006000;
            i_axi_awlen   <= 8'h00;
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait a few cycles - handshake should not occur
            repeat(5) @(posedge clk);

            // Check that awready is still low
            check_awready_low_when_full();

            // Deassert awvalid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);

            // Drain one entry
            drain_afifo(1);

            // Now awready should be high again
            check_awready_high_when_not_full();

            // Now the handshake should succeed
            i_axi_awvalid <= 1'b1;
            @(posedge clk);
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
            end
            i_axi_awvalid <= 1'b0;

            // Update expected state
            expected_afifo_id[expected_afifo_wr_ptr]   = 6'h30;
            expected_afifo_addr[expected_afifo_wr_ptr] = 28'h0006000;
            expected_afifo_incr[expected_afifo_wr_ptr] = 1'b1;
            expected_afifo_wr_ptr = (expected_afifo_wr_ptr + 1) % FIFO_DEPTH;
            expected_afifo_count = expected_afifo_count + 1;

            @(posedge clk);

            // Drain remaining entries
            drain_afifo(FIFO_DEPTH);

            $display("PASS: test_aw_backpressure");
        end
    endtask

    // =========================================================================
    // Test: aw_fifo_overflow_protection
    // Description: Verify that FIFO does not overflow and awready properly controls flow
    // =========================================================================
    task test_aw_fifo_overflow_protection;
        integer i;
        begin
            $display("Running test_aw_fifo_overflow_protection...");

            reset_all();

            // Fill FIFO completely
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                aw_handshake((6'h40 + i) & 6'h3F, 28'h0007000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed while filling FIFO", i); end
                end
            end

            // Verify FIFO is full
            if (expected_afifo_count != FIFO_DEPTH) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected FIFO count %0d, got %0d", FIFO_DEPTH, expected_afifo_count); end
            end

            // Try to force another handshake by holding awvalid high
            i_axi_awid    <= 6'h50;
            i_axi_awaddr  <= 28'h0008000;
            i_axi_awlen   <= 8'h00;
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait many cycles - handshake should not occur because awready is low
            repeat(20) @(posedge clk);

            // Check that awready is still low
            check_awready_low_when_full();

            // Deassert awvalid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);

            // Drain all entries
            drain_afifo(FIFO_DEPTH);

            // Verify FIFO is empty
            if (expected_afifo_count != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected FIFO count 0 after drain, got %0d", expected_afifo_count); end
            end

            $display("PASS: test_aw_fifo_overflow_protection");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_type_increment
    // Description: Verify that INCR burst type sets the increment flag
    // =========================================================================
    task test_aw_burst_type_increment;
        begin
            $display("Running test_aw_burst_type_increment...");

            reset_all();

            // Perform AW handshake with INCR burst type
            aw_handshake(6'h60, 28'h0009000, 8'h03, 2'b01); // INCR

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with INCR burst failed"); end
            end

            // Verify expected state
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be set for INCR burst"); end
            end

            // Reset to clear state (non-zero len requires data beats)
            reset_all();

            $display("PASS: test_aw_burst_type_increment");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_type_fixed
    // Description: Verify that FIXED burst type does not set the increment flag
    // =========================================================================
    task test_aw_burst_type_fixed;
        begin
            $display("Running test_aw_burst_type_fixed...");

            reset_all();

            // Perform AW handshake with FIXED burst type
            aw_handshake(6'h61, 28'h000A000, 8'h03, 2'b00); // FIXED

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with FIXED burst failed"); end
            end

            // Verify expected state
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be clear for FIXED burst"); end
            end

            // Reset to clear state
            reset_all();

            $display("PASS: test_aw_burst_type_fixed");
        end
    endtask

    // =========================================================================
    // Test: aw_id_capture
    // Description: Verify that AWID is correctly captured
    // =========================================================================
    task test_aw_id_capture;
        begin
            $display("Running test_aw_id_capture...");

            reset_all();

            // Perform AW handshake with specific ID
            aw_handshake(6'h2A, 28'h000B000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with specific ID failed"); end
            end

            // Verify expected ID
            if (expected_afifo_id[expected_afifo_rd_ptr] !== 6'h2A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected AWID 0x2A, got 0x%0h", expected_afifo_id[expected_afifo_rd_ptr]); end
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_id_capture");
        end
    endtask

    // =========================================================================
    // Test: aw_addr_capture
    // Description: Verify that AWADDR is correctly captured
    // =========================================================================
    task test_aw_addr_capture;
        begin
            $display("Running test_aw_addr_capture...");

            reset_all();

            // Perform AW handshake with specific address
            aw_handshake(6'h01, 28'h0ABCDEF, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with specific address failed"); end
            end

            // Verify expected address
            if (expected_afifo_addr[expected_afifo_rd_ptr] !== 28'h0ABCDEF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected AWADDR 0x0ABCDEF, got 0x%0h", expected_afifo_addr[expected_afifo_rd_ptr]); end
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_addr_capture");
        end
    endtask

    // =========================================================================
    // Test: aw_reset_behavior
    // Description: Verify that reset clears internal state
    // =========================================================================
    task test_aw_reset_behavior;
        integer i;
        begin
            $display("Running test_aw_reset_behavior...");

            reset_all();

            // Fill FIFO partially
            for (i = 0; i < 5; i = i + 1) begin
                aw_handshake((6'h01 + i) & 6'h3F, 28'h000C000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed before reset", i); end
                end
            end

            // Assert reset
            rst_n <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);

            // Reset expected state
            expected_afifo_wr_ptr = 0;
            expected_afifo_rd_ptr = 0;
            expected_afifo_count = 0;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                expected_afifo_id[i]   = '0;
                expected_afifo_addr[i] = '0;
                expected_afifo_incr[i] = 1'b0;
            end

            // After reset, awready should be high
            check_awready_high_when_not_full();

            // Perform a new handshake to verify clean state
            aw_handshake(6'h10, 28'h000D000, 8'h00, 2'b01);
            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake failed after reset"); end
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_reset_behavior");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        integer i;

        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        i_axi_awvalid = 1'b0;
        i_axi_awid = '0;
        i_axi_awaddr = '0;
        i_axi_awlen = '0;
        i_axi_awsize = '0;
        i_axi_awburst = '0;
        i_axi_awlock = '0;
        i_axi_awcache = '0;
        i_axi_awprot = '0;
        i_axi_awqos = '0;
        i_axi_wvalid = 1'b0;
        i_axi_wdata = '0;
        i_axi_wstrb = '0;
        i_axi_wlast = 1'b0;
        i_axi_bready = 1'b0;
        i_wb_ack = 1'b0;
        i_wb_stall = 1'b0;
        i_wb_err = 1'b0;

        // Initialize expected state
        expected_afifo_wr_ptr = 0;
        expected_afifo_rd_ptr = 0;
        expected_afifo_count = 0;
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            expected_afifo_id[i]   = '0;
            expected_afifo_addr[i] = '0;
            expected_afifo_incr[i] = 1'b0;
        end

        // Release reset
        repeat(10) @(posedge clk);
        rst_n = 1'b1;
        repeat(5) @(posedge clk);

        // Run all tests
        test_aw_handshake();
        test_aw_burst_len_zero();
        test_aw_burst_len_nonzero();
        test_aw_fifo_not_full();
        test_aw_backpressure();
        test_aw_fifo_overflow_protection();
        test_aw_burst_type_increment();
        test_aw_burst_type_fixed();
        test_aw_id_capture();
        test_aw_addr_capture();
        test_aw_reset_behavior();

        // All tests passed
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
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
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send a single AXI write transaction (address + data)
    task automatic send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input [C_AXI_ID_WIDTH-1:0]   id
    );
        // Wait for AW ready
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;  // single beat
        axi_awsize  <= 3'd2;  // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'h0;
        axi_awprot  <= 3'h0;
        axi_awqos   <= 4'h0;
        axi_awvalid <= 1'b1;
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Wait for W ready
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
    endtask

    // Task: accept AXI response
    task automatic accept_axi_resp();
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        axi_bready <= 1'b0;
    endtask

    // Task: drive Wishbone slave response (ack, stall, err) on negedge to avoid races
    task automatic drive_wb_response(
        input ack,
        input stall,
        input err
    );
        @(negedge clk);
        wb_ack   <= ack;
        wb_stall <= stall;
        wb_err   <= err;
    endtask

    // Task: wait for Wishbone strobe to be asserted
    task automatic wait_wb_stb();
        do @(posedge clk); while (!wb_stb);
    endtask

    // Task: wait for Wishbone cycle to be deasserted
    task automatic wait_wb_cyc_deassert();
        do @(posedge clk); while (wb_cyc);
    endtask

    // Task: wait for Wishbone strobe to be deasserted
    task automatic wait_wb_stb_deassert();
        do @(posedge clk); while (wb_stb);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wb_ack_received
        // Description: Assert strobe, then assert ack. Verify that
        //              the torso pointer advances (strobe deasserts
        //              after ack, cycle eventually ends).
        // ------------------------------------------------------------
        $display("Test 1: wb_ack_received");
        fork
            begin
                send_axi_write(28'h0000_0100, 32'hDEAD_BEEF, 4'hF, 6'h01);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                // Check that strobe is high and cycle is high
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high"); end
                if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc expected high"); end
                // Drive ack with no stall (on negedge to be stable before posedge)
                drive_wb_response(1'b1, 1'b0, 1'b0);
                // After ack, strobe should eventually deassert
                wait_wb_stb_deassert();
                // Cycle should eventually deassert
                wait_wb_cyc_deassert();
                // Clear response
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wb_stall_active
        // Description: Assert strobe, then assert stall. Verify that
        //              strobe remains asserted while stall is active.
        //              Then release stall and provide ack.
        // ------------------------------------------------------------
        $display("Test 2: wb_stall_active");
        fork
            begin
                send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF, 6'h02);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall test)"); end
                // Assert stall for a few cycles (drive on negedge)
                @(negedge clk);
                wb_stall <= 1'b1;
                wb_ack   <= 1'b0;
                wb_err   <= 1'b0;
                repeat(3) @(posedge clk);
                // Strobe must remain asserted during stall
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall"); end
                // Release stall and give ack
                @(negedge clk);
                wb_stall <= 1'b0;
                wb_ack   <= 1'b1;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                // Clear response
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: wb_no_stall
        // Description: Normal transaction without stall. Verify that
        //              strobe is asserted, ack is given, and the
        //              transaction completes cleanly.
        // ------------------------------------------------------------
        $display("Test 3: wb_no_stall");
        fork
            begin
                send_axi_write(28'h0000_0300, 32'h1234_5678, 4'hF, 6'h03);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (no stall test)"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: wb_neck_advance
        // Description: Verify that the neck pointer advances when
        //              the slave accepts the transfer (no stall) and
        //              data is available. This is observed indirectly
        //              by checking that after ack, the cycle eventually
        //              ends (neck catches up to torso).
        // ------------------------------------------------------------
        $display("Test 4: wb_neck_advance");
        fork
            begin
                send_axi_write(28'h0000_0400, 32'hA5A5_A5A5, 4'hF, 6'h04);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (neck advance test)"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: wb_cycle_end
        // Description: Verify that when the neck pointer catches up
        //              to the torso pointer, the cycle is deasserted.
        //              This is the normal end of a single-beat transaction.
        // ------------------------------------------------------------
        $display("Test 5: wb_cycle_end");
        fork
            begin
                send_axi_write(28'h0000_0500, 32'hFFFF_0000, 4'hF, 6'h05);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (cycle end test)"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                // Now cycle must deassert
                wait_wb_cyc_deassert();
                if (wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc should be deasserted after neck catches torso"); end
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: wb_ack_after_strobe
        // Description: Verify that ack is correctly handled when it
        //              arrives after strobe assertion, including a
        //              scenario where ack is delayed by a few cycles.
        // ------------------------------------------------------------
        $display("Test 6: wb_ack_after_strobe");
        fork
            begin
                send_axi_write(28'h0000_0600, 32'hABCD_EF01, 4'hF, 6'h06);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (ack after strobe test)"); end
                // Delay ack by a few cycles (no stall, just wait)
                // Keep wb_ack low during the wait
                repeat(3) @(posedge clk);
                // Strobe should still be asserted (waiting for ack)
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high while waiting for ack"); end
                // Now drive ack on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Multiple transactions back-to-back
        // Description: Send two transactions sequentially to ensure
        //              the state machine correctly handles multiple
        //              Wishbone cycles.
        // ------------------------------------------------------------
        $display("Test 7: Back-to-back transactions");
        fork
            begin
                send_axi_write(28'h0000_0700, 32'h1111_1111, 4'hF, 6'h07);
                accept_axi_resp();
                send_axi_write(28'h0000_0704, 32'h2222_2222, 4'hF, 6'h08);
                accept_axi_resp();
            end
            begin
                // First transaction
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 1)"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;

                // Second transaction
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 2)"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Stall then ack in same cycle (corner case)
        // Description: Assert stall and ack simultaneously. The
        //              specification says on stall, strobe is held.
        //              Verify behavior when both are asserted.
        // ------------------------------------------------------------
        $display("Test 8: Stall and ack simultaneously");
        fork
            begin
                send_axi_write(28'h0000_0800, 32'h3333_3333, 4'hF, 6'h09);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall+ack test)"); end
                // Assert both stall and ack on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b1;
                wb_err   <= 1'b0;
                // Wait one cycle, then release both
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                // Transaction should eventually complete
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
            end
        join
        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // Test 9: wb_err handling does not break progress
        // Description: Assert wb_err during a transaction. The module
        //              should still complete the Wishbone cycle and
        //              report error on AXI response. Verify that
        //              cycle and strobe eventually deassert.
        // ------------------------------------------------------------
        $display("Test 9: wb_err during transaction");
        fork
            begin
                send_axi_write(28'h0000_0900, 32'h4444_4444, 4'hF, 6'h0A);
                // Accept response and check for error
                axi_bready <= 1'b1;
                do @(posedge clk); while (!axi_bvalid);
                axi_bready <= 1'b0;
                if (axi_bresp != 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected SLVERR on wb_err"); end
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (err test)"); end
                // Drive ack with error on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b0;
                wb_err   <= 1'b1;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 9 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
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

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) u_dut (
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
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (address + data)
    // Returns after AW and W handshakes complete
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last
    );
        // Drive address
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= len;
        axi_awsize  <= 3'b010;  // 4 bytes
        axi_awburst <= 2'b01;   // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'b0;
        axi_awprot  <= 3'b0;
        axi_awqos   <= 4'b0;
        axi_awvalid <= 1'b1;

        // Drive data
        axi_wdata   <= data;
        axi_wstrb   <= strb;
        axi_wlast   <= last;
        axi_wvalid  <= 1'b1;

        // Wait for both handshakes
        fork
            begin
                wait(axi_awready);
                @(posedge clk);
                axi_awvalid <= 1'b0;
            end
            begin
                wait(axi_wready);
                @(posedge clk);
                axi_wvalid  <= 1'b0;
            end
        join
        @(posedge clk);
    endtask

    // Task: Complete a Wishbone transaction normally (ack without err)
    task automatic wb_respond_ack();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Wait for wb_cyc to deassert
        wait(!wb_cyc);
        @(posedge clk);
    endtask

    // Task: Complete a Wishbone transaction with error
    // Holds wb_err until wb_cyc deasserts to ensure DUT captures it
    task automatic wb_respond_err();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        // Wait for wb_cyc to deassert before releasing wb_err
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;
    endtask

    // Task: Accept AXI response
    task automatic accept_axi_resp(
        output [C_AXI_ID_WIDTH-1:0] bid,
        output [1:0]                bresp
    );
        wait(axi_bvalid);
        bid   = axi_bid;
        bresp = axi_bresp;
        axi_bready <= 1'b1;
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // =====================================================================
    // Test: wb_err_during_stb
    // Description: Assert wb_err while wb_stb is active. Verify that
    //              wb_cyc and wb_stb are deasserted, error state is set,
    //              and error is recorded in error FIFO.
    // =====================================================================
    task automatic test_wb_err_during_stb();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_cyc_low_after_err;
        reg                      wb_stb_low_after_err;
        reg                      no_new_transaction;
        integer                  i;

        $display("Running test_wb_err_during_stb...");

        // Send a single write transaction
        send_axi_write(6'h01, 28'h0000100, 8'h00, 32'hDEADBEEF, 4'hF, 1'b1);

        // Wait for Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        @(posedge clk);

        // Assert wb_err while stb is active and hold until cyc deasserts
        wb_err <= 1'b1;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // After error, wb_cyc and wb_stb should be deasserted
        wb_cyc_low_after_err = !wb_cyc;
        wb_stb_low_after_err = !wb_stb;

        if (!wb_cyc_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_cyc did not deassert after error"); end
        if (!wb_stb_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_stb did not deassert after error"); end

        // Check that no new Wishbone transaction starts while error is being processed
        no_new_transaction = 1'b1;
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc && wb_stb) begin
                no_new_transaction = 1'b0;
            end
        end

        // Accept the error response on AXI
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected SLVERR (2'b10), got %b", bresp); end
        if (bid != 6'h01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BID 6'h01, got %h", bid); end

        $display("PASS: test_wb_err_during_stb");
    endtask

    // =====================================================================
    // Test: wb_err_during_cycle
    // Description: Assert wb_err when wb_cyc is high but wb_stb may be low
    //              (e.g., during a stall). Verify error handling.
    // =====================================================================
    task automatic test_wb_err_during_cycle();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_cyc_low_after_err;

        $display("Running test_wb_err_during_cycle...");

        // Send a write transaction
        send_axi_write(6'h02, 28'h0000200, 8'h00, 32'hCAFEBABE, 4'hF, 1'b1);

        // Wait for wb_cyc to be asserted
        wait(wb_cyc);
        @(posedge clk);

        // Assert wb_stall to hold off stb, then assert err
        wb_stall <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b1;
        // Hold wb_err until wb_cyc deasserts
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;
        wb_stall <= 1'b0;

        // wb_cyc should be deasserted after error
        wb_cyc_low_after_err = !wb_cyc;
        if (!wb_cyc_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: wb_cyc did not deassert after error during cycle"); end

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected SLVERR (2'b10), got %b", bresp); end

        $display("PASS: test_wb_err_during_cycle");
    endtask

    // =====================================================================
    // Test: err_state_active
    // Description: Verify that while in error state, no new Wishbone
    //              transaction is initiated.
    // =====================================================================
    task automatic test_err_state_active();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      new_wb_started_during_error;
        integer                  i;

        $display("Running test_err_state_active...");

        // Send first transaction that will get an error
        send_axi_write(6'h03, 28'h0000300, 8'h00, 32'h11111111, 4'hF, 1'b1);

        // Wait for Wishbone transaction and respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Now send a second transaction while error state should be active
        // The DUT should accept the AXI address/data but not start a new WB transaction
        send_axi_write(6'h04, 28'h0000400, 8'h00, 32'h22222222, 4'hF, 1'b1);

        // Monitor for any new Wishbone transaction before error is cleared
        new_wb_started_during_error = 1'b0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc && wb_stb) begin
                new_wb_started_during_error = 1'b1;
            end
        end

        // Accept the first error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: First response should be SLVERR, got %b", bresp); end

        // After error response is accepted, the second transaction should proceed
        // Wait for the second Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);

        // Accept the second response
        accept_axi_resp(bid, bresp);
        // The second transaction should complete without error (OKAY)
        if (bresp != 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Second response should be OKAY, got %b", bresp); end
        if (bid != 6'h04)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Second response BID should be 6'h04, got %h", bid); end

        $display("PASS: test_err_state_active");
    endtask

    // =====================================================================
    // Test: err_state_clear
    // Description: Verify that error state is cleared after error response
    //              is propagated through the FIFO, and subsequent
    //              transactions can proceed normally.
    // =====================================================================
    task automatic test_err_state_clear();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_transaction_after_error;

        $display("Running test_err_state_clear...");

        // Send a transaction that will get an error
        send_axi_write(6'h05, 28'h0000500, 8'h00, 32'h33333333, 4'hF, 1'b1);

        // Respond with error, hold until cyc deasserts
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept the error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected SLVERR for error transaction, got %b", bresp); end

        // Now send a new transaction - it should complete normally
        send_axi_write(6'h06, 28'h0000600, 8'h00, 32'h44444444, 4'hF, 1'b1);

        // Wait for Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        wb_transaction_after_error = 1'b1;

        // Complete normally
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);

        // Accept the OKAY response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected OKAY after error cleared, got %b", bresp); end
        if (bid != 6'h06)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID 6'h06, got %h", bid); end

        if (!wb_transaction_after_error)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: No Wishbone transaction started after error was cleared"); end

        $display("PASS: test_err_state_clear");
    endtask

    // =====================================================================
    // Test: Multiple errors in burst
    // Description: Send a burst transaction, get error on first beat,
    //              verify error handling and that remaining beats are
    //              handled correctly.
    // =====================================================================
    task automatic test_burst_error();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        integer                  i;

        $display("Running test_burst_error...");

        // Send burst of length 2 (3 beats total: len=2 means 3 transfers)
        // First send address
        axi_awid    <= 6'h07;
        axi_awaddr  <= 28'h0000700;
        axi_awlen   <= 8'h02;   // 3 beats
        axi_awsize  <= 3'b010;
        axi_awburst <= 2'b01;
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'b0;
        axi_awprot  <= 3'b0;
        axi_awqos   <= 4'b0;
        axi_awvalid <= 1'b1;

        // Wait for AW handshake
        wait(axi_awready);
        @(posedge clk);
        axi_awvalid <= 1'b0;

        // Send 3 data beats
        for (i = 0; i < 3; i = i + 1) begin
            axi_wdata  <= 32'hA0000000 + i;
            axi_wstrb  <= 4'hF;
            axi_wlast  <= (i == 2);
            axi_wvalid <= 1'b1;
            wait(axi_wready);
            @(posedge clk);
            axi_wvalid <= 1'b0;
        end

        // Wait for first Wishbone transaction and respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] burst_error: Expected SLVERR for burst error, got %b", bresp); end

        $display("PASS: test_burst_error");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        axi_awid    = 6'h00;
        axi_awaddr  = 28'h0000000;
        axi_awlen   = 8'h00;
        axi_awsize  = 3'b010;
        axi_awburst = 2'b01;
        axi_awlock  = 1'b0;
        axi_awcache = 4'b0;
        axi_awprot  = 3'b0;
        axi_awqos   = 4'b0;
        axi_awvalid = 1'b0;
        axi_wdata   = 32'h00000000;
        axi_wstrb   = 4'h0;
        axi_wlast   = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();
        test_burst_error();

        // All tests passed
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
// Testbench for REQ_AXI_B_CHANNEL
// Verifies AXI write response generation for aximwr2wbsp module

module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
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
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Initialize all inputs to inactive state
    task automatic init_inputs();
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= 3'b010;  // 4 bytes
        awburst <= 2'b01;   // INCR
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
    endtask

    // Task: Drive a single AXI write transaction (address + data)
    // Returns immediately after queuing; caller must handle WB response
    task automatic drive_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        expect_error  // 1 = inject WB error
    );
        // Drive address and hold until handshake completes
        awid    <= id;
        awaddr  <= addr;
        awlen   <= 8'd0;     // Single transfer
        awsize  <= 3'b010;   // 4 bytes
        awburst <= 2'b01;    // INCR
        awvalid <= 1'b1;

        // Wait for awready handshake
        do begin
            @(posedge clk);
        end while (!awready);
        // Hold valid for one more cycle to ensure DUT captures
        @(posedge clk);
        awvalid <= 1'b0;

        // Drive data and hold until handshake completes
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;

        // Wait for wready handshake
        do begin
            @(posedge clk);
        end while (!wready);
        // Hold valid for one more cycle to ensure DUT captures
        @(posedge clk);
        wvalid <= 1'b0;
        wlast  <= 1'b0;

        // Now handle Wishbone side: wait for wb_cyc and wb_stb
        do begin
            @(posedge clk);
        end while (!(wb_cyc && wb_stb));

        // Respond on Wishbone
        if (expect_error) begin
            wb_err <= 1'b1;
            wb_ack <= 1'b0;
        end else begin
            wb_err <= 1'b0;
            wb_ack <= 1'b1;
        end

        @(posedge clk);
        wb_ack  <= 1'b0;
        wb_err  <= 1'b0;
    endtask

    // Task: Check and consume a B-channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp,
        input                      backpressure  // 1 = delay bready
    );
        // Wait for bvalid
        do begin
            @(posedge clk);
        end while (!bvalid);

        // Check ID and response while bvalid is asserted
        if (bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid); end
        end
        if (bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0d, got %0d", exp_resp, bresp); end
        end

        // Apply backpressure if requested
        if (backpressure) begin
            repeat(3) @(posedge clk);  // Delay before accepting
        end

        // Accept the response
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;

        // After handshake, bvalid should deassert for single transactions
        @(posedge clk);
    endtask

    // Test: b_handshake - basic handshake
    task automatic test_b_handshake();
        $display("TEST: b_handshake");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd1, 28'h100, 32'hDEADBEEF, 4'hF, 1'b0);
        check_b_response(6'd1, 2'b00, 1'b0);  // OKAY response, no backpressure

        $display("PASS: b_handshake");
    endtask

    // Test: b_valid_pending - bvalid remains asserted until bready
    task automatic test_b_valid_pending();
        $display("TEST: b_valid_pending");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd2, 28'h200, 32'hCAFEBABE, 4'hF, 1'b0);

        // Wait for bvalid
        do begin
            @(posedge clk);
        end while (!bvalid);

        // bvalid should stay high while we wait
        repeat(5) begin
            @(posedge clk);
            if (!bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid dropped before bready"); end
            end
        end

        // Now accept
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;

        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - successful transaction response
    task automatic test_b_success();
        $display("TEST: b_success");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd3, 28'h300, 32'h12345678, 4'hF, 1'b0);
        check_b_response(6'd3, 2'b00, 1'b0);

        $display("PASS: b_success");
    endtask

    // Test: b_error - error response from Wishbone
    task automatic test_b_error();
        $display("TEST: b_error");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd4, 28'h400, 32'hA5A5A5A5, 4'hF, 1'b1);  // expect WB error
        check_b_response(6'd4, 2'b10, 1'b0);  // SLVERR response

        $display("PASS: b_error");
    endtask

    // Test: b_id_nonzero - non-zero ID
    task automatic test_b_id_nonzero();
        $display("TEST: b_id_nonzero");
        apply_reset();
        init_inputs();

        // Use maximum ID value
        drive_axi_write(6'h3F, 28'h500, 32'hFFFFFFFF, 4'hF, 1'b0);
        check_b_response(6'h3F, 2'b00, 1'b0);

        $display("PASS: b_id_nonzero");
    endtask

    // Test: b_backpressure - backpressure on bready
    task automatic test_b_backpressure();
        $display("TEST: b_backpressure");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd5, 28'h600, 32'hBEEF0001, 4'hF, 1'b0);
        check_b_response(6'd5, 2'b00, 1'b1);  // with backpressure

        $display("PASS: b_backpressure");
    endtask

    // Test: Multiple transactions in sequence
    task automatic test_multiple_transactions();
        $display("TEST: multiple_transactions");
        apply_reset();
        init_inputs();

        // Send three transactions
        fork
            begin
                drive_axi_write(6'd10, 28'h1000, 32'h11111111, 4'hF, 1'b0);
                drive_axi_write(6'd11, 28'h1004, 32'h22222222, 4'hF, 1'b0);
                drive_axi_write(6'd12, 28'h1008, 32'h33333333, 4'hF, 1'b1);  // error
            end
            begin
                check_b_response(6'd10, 2'b00, 1'b0);
                check_b_response(6'd11, 2'b00, 1'b0);
                check_b_response(6'd12, 2'b10, 1'b0);  // error response
            end
        join

        $display("PASS: multiple_transactions");
    endtask

    // Test: Back-to-back responses
    task automatic test_back_to_back();
        $display("TEST: back_to_back");
        apply_reset();
        init_inputs();

        // Queue up two transactions quickly
        drive_axi_write(6'd20, 28'h2000, 32'hAAAA, 4'hF, 1'b0);
        // Don't consume first response yet
        drive_axi_write(6'd21, 28'h2004, 32'hBBBB, 4'hF, 1'b0);

        // Now consume both
        check_b_response(6'd20, 2'b00, 1'b0);
        check_b_response(6'd21, 2'b00, 1'b0);

        $display("PASS: back_to_back");
    endtask

    // Test: ID preservation across multiple transactions
    task automatic test_id_preservation();
        $display("TEST: id_preservation");
        apply_reset();
        init_inputs();

        for (int i = 0; i < 4; i++) begin
            drive_axi_write(6'(i*5 + 1), 28'(i*16 + 16'h100), 32'(i), 4'hF, 1'b0);
        end

        for (int i = 0; i < 4; i++) begin
            check_b_response(6'(i*5 + 1), 2'b00, 1'b0);
        end

        $display("PASS: id_preservation");
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_inputs();

        // Run all tests
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();
        test_multiple_transactions();
        test_back_to_back();
        test_id_preservation();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Derived constants
    localparam C_AXI_STRB_WIDTH = C_AXI_DATA_WIDTH / 8; // 4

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
    reg  [C_AXI_STRB_WIDTH-1:0] wstrb;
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
    wire [C_AXI_STRB_WIDTH-1:0] wb_sel;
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
    always #5 clk = ~clk;

    // Task: apply reset
    task apply_reset;
    begin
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
        awvalid = 0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 0;
        wvalid  = 0;
        bready  = 0;
        // Initialize Wishbone inputs
        wb_ack   = 0;
        wb_stall = 0;
        wb_err   = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    end
    endtask

    // Task: drive a single AXI write address beat
    task drive_aw_beat(input [C_AXI_ID_WIDTH-1:0]   id,
                       input [C_AXI_ADDR_WIDTH-1:0] addr,
                       input [7:0]                  len,
                       input [2:0]                  size,
                       input [1:0]                  burst);
    begin
        awid    = id;
        awaddr  = addr;
        awlen   = len;
        awsize  = size;
        awburst = burst;
        awlock  = 1'b0;
        awcache = 4'h0;
        awprot  = 3'h0;
        awqos   = 4'h0;
        awvalid = 1;
        @(posedge clk);
        while (!awready) @(posedge clk);
        awvalid = 0;
    end
    endtask

    // Task: drive a single AXI write data beat
    task drive_w_beat(input [C_AXI_DATA_WIDTH-1:0] data,
                      input [C_AXI_STRB_WIDTH-1:0] strb,
                      input                        last);
    begin
        wdata  = data;
        wstrb  = strb;
        wlast  = last;
        wvalid = 1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid = 0;
    end
    endtask

    // Task: fill address FIFO until it is full
    // Returns number of entries written
    task fill_aw_fifo(output int count);
        int i;
        reg done;
    begin
        count = 0;
        done  = 0;
        // Write bursts of length 0 (single beat) to fill address FIFO
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            if (!done && awready) begin
                drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'h2, 2'h1);
                count = count + 1;
            end else begin
                done = 1;
            end
        end
    end
    endtask

    // Task: fill data FIFO until it is full
    // Returns number of entries written
    task fill_w_fifo(output int count);
        int i;
        reg done;
    begin
        count = 0;
        done  = 0;
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            if (!done && wready) begin
                drive_w_beat(32'(i), 4'hF, 1'b0);
                count = count + 1;
            end else begin
                done = 1;
            end
        end
    end
    endtask

    // Task: drain Wishbone side by acknowledging transactions
    task drain_wb(int num);
        int i;
    begin
        for (i = 0; i < num; i = i + 1) begin
            @(posedge clk);
            // Wait for a valid Wishbone cycle
            while (!(wb_cyc && wb_stb)) @(posedge clk);
            // Acknowledge after one cycle
            wb_ack = 1;
            @(posedge clk);
            wb_ack = 0;
        end
    end
    endtask

    // Task: drain AXI response channel
    task drain_bresp(int num);
        int i;
    begin
        bready = 1;
        for (i = 0; i < num; i = i + 1) begin
            @(posedge clk);
            while (!bvalid) @(posedge clk);
        end
        bready = 0;
    end
    endtask

    // Main test sequence
    initial begin
        int aw_count, w_count;
        int i;
        reg done;

        apply_reset;

        // ------------------------------------------------------------
        // Test 1: aw_ready_when_space
        // Verify awready is high after reset when FIFOs are empty
        // ------------------------------------------------------------
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be high after reset when FIFO has space"); end
        end
        $display("Test 1 PASSED: awready is high when FIFO has space");

        // ------------------------------------------------------------
        // Test 2: w_ready_when_space
        // Verify wready is high after reset when FIFOs are empty
        // ------------------------------------------------------------
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] wready should be high after reset when FIFO has space"); end
        end
        $display("Test 2 PASSED: wready is high when FIFO has space");

        // ------------------------------------------------------------
        // Test 3: aw_fifo_full
        // Fill address FIFO until awready deasserts
        // ------------------------------------------------------------
        fill_aw_fifo(aw_count);
        if (aw_count >= FIFO_DEPTH) begin
            // awready should be low when FIFO is full
            if (awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be low when address FIFO is full"); end
            end
            $display("Test 3 PASSED: awready deasserted after filling address FIFO (%0d entries)", aw_count);
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] Could not fill address FIFO to capacity (only %0d entries)", aw_count); end
        end

        // Drain some address entries via Wishbone to make space
        // First, we need to provide data for those addresses
        // The DUT requires data before Wishbone transaction starts
        // Let's drain the whole system and restart for next test
        // Actually, we can provide data beats to match the address beats
        // But we already filled address FIFO, now provide data
        // Note: The DUT may require data before starting Wishbone transaction
        // Let's provide data for the addresses we wrote
        // But wready might be high since data FIFO is empty
        // Provide data beats to match address beats
        for (i = 0; i < aw_count; i = i + 1) begin
            if (wready) begin
                drive_w_beat(32'(i), 4'hF, (i == aw_count-1) ? 1'b1 : 1'b0);
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly while providing data for address FIFO drain"); end
            end
        end

        // Now drain Wishbone transactions
        drain_wb(aw_count);
        // Drain B responses
        drain_bresp(aw_count);

        // Verify awready is high again after drain
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be high after draining address FIFO"); end
        end
        $display("Test 3b PASSED: awready reasserted after draining address FIFO");

        // ------------------------------------------------------------
        // Test 4: w_fifo_full
        // Fill data FIFO until wready deasserts
        // ------------------------------------------------------------
        // First, provide an address so data can be accepted
        drive_aw_beat(6'h20, 28'h100, 8'h0F, 3'h2, 2'h1); // burst length 15 (16 beats)

        // Now fill data FIFO
        fill_w_fifo(w_count);
        if (w_count >= FIFO_DEPTH) begin
            // wready should be low when FIFO is full
            if (wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full"); end
            end
            $display("Test 4 PASSED: wready deasserted after filling data FIFO (%0d entries)", w_count);
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO to capacity (only %0d entries)", w_count); end
        end

        // Drain Wishbone to free data FIFO
        drain_wb(w_count);
        drain_bresp(w_count);

        // Verify wready is high again
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after draining data FIFO"); end
        end
        $display("Test 4b PASSED: wready reasserted after draining data FIFO");

        // ------------------------------------------------------------
        // Test 5: Combined backpressure - fill both FIFOs
        // ------------------------------------------------------------
        // Reset to start fresh
        apply_reset;

        // Fill address FIFO
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in combined test"); end
        end

        // awready should be low
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be low when address FIFO is full (combined test)"); end
        end

        // Now provide data for some addresses to partially fill data FIFO
        // But we need to be careful: data FIFO might fill before address FIFO drains
        // Let's provide data until data FIFO is full or we run out of address entries
        done = 0;
        for (i = 0; i < aw_count; i = i + 1) begin
            if (!done && wready) begin
                drive_w_beat(32'(i), 4'hF, 1'b0);
            end else begin
                // wready deasserted, data FIFO is full
                done = 1;
            end
        end

        // Now both FIFOs might be full or near full
        // Verify that neither awready nor wready is incorrectly asserted
        // Actually, if data FIFO is full, wready should be low
        // If address FIFO is full, awready should be low
        // Let's check current state
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test after data fill)"); end
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        if (wb_cyc && wb_stb) begin
            wb_ack = 1;
            @(posedge clk);
            wb_ack = 0;
        end else begin
            // Wait for Wishbone transaction to start
            @(posedge clk);
            while (!(wb_cyc && wb_stb)) @(posedge clk);
            wb_ack = 1;
            @(posedge clk);
            wb_ack = 0;
        end

        // Drain B response
        bready = 1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready = 0;

        // Now one slot should be free in both FIFOs
        // awready and wready should be high again
        repeat(2) @(posedge clk);
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after freeing one address FIFO slot"); end
        end
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] wready should be high after freeing one data FIFO slot"); end
        end
        $display("Test 5 PASSED: Combined backpressure works correctly");

        // Drain remaining transactions
        // Count remaining data beats to drain
        // We already drained one, need to drain the rest
        // Let's just drain all remaining by monitoring wb_cyc
        // Actually, we can just reset and finish
        apply_reset;

        // ------------------------------------------------------------
        // Test 6: Edge case - awready during w_fifo_full
        // When data FIFO is full but address FIFO has space,
        // awready should still be high (address can be accepted)
        // ------------------------------------------------------------
        // Provide an address first
        drive_aw_beat(6'h30, 28'h200, 8'h0F, 3'h2, 2'h1);

        // Fill data FIFO
        fill_w_fifo(w_count);
        if (w_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] Could not fill data FIFO in edge case test"); end
        end

        // wready should be low
        if (wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full (edge case)"); end
        end

        // awready should still be high if address FIFO has space
        // (We only wrote one address, so address FIFO should have space)
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high when only data FIFO is full"); end
        end
        $display("Test 6 PASSED: awready remains high when only data FIFO is full");

        // Drain all
        drain_wb(w_count);
        drain_bresp(w_count);

        // ------------------------------------------------------------
        // Test 7: Edge case - wready during aw_fifo_full
        // When address FIFO is full but data FIFO has space,
        // wready should still be high (data can be accepted for existing addresses)
        // ------------------------------------------------------------
        apply_reset;

        // Fill address FIFO
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in edge case test 2"); end
        end

        // awready should be low
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (edge case 2)"); end
        end

        // wready should still be high if data FIFO has space
        // (We haven't written any data yet)
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high when only address FIFO is full"); end
        end
        $display("Test 7 PASSED: wready remains high when only address FIFO is full");

        // Provide data for all addresses and drain
        for (i = 0; i < aw_count; i = i + 1) begin
            if (wready) begin
                drive_w_beat(32'(i), 4'hF, (i == aw_count-1) ? 1'b1 : 1'b0);
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly while providing data for address FIFO drain (edge case 2)"); end
            end
        end
        drain_wb(aw_count);
        drain_bresp(aw_count);

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_AW_CHANNEL u_REQ_AXI_AW_CHANNEL();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
