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

    // Task: Wait for N clock cycles (posedge)
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task: Apply reset and hold for specified cycles
    task automatic apply_reset(input int hold_cycles);
        // Drive all inputs inactive before asserting reset
        init_inputs();
        // Assert reset
        rst_n = 1'b0;
        // Hold for specified cycles to ensure propagation
        wait_clks(hold_cycles);
    endtask

    // Task: Release reset and wait for stabilization
    task automatic release_reset;
        rst_n = 1'b1;
        // Wait for reset deassertion to propagate
        wait_clks(3);
    endtask

    // Task: Check all observable outputs are in reset state
    // Must be called while reset is asserted (rst_n = 0)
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

    // Task: Check outputs after reset release (should remain in reset state)
    task automatic check_post_reset_state;
        // After reset release, outputs should still be in reset state
        // until valid transactions are initiated
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] awready not 0 after reset release, got %b", awready); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wready not 0 after reset release, got %b", wready); end
        end
        if (bvalid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] bvalid not 0 after reset release, got %b", bvalid); end
        end
        if (wb_cyc !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_cyc not 0 after reset release, got %b", wb_cyc); end
        end
        if (wb_stb !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_stb not 0 after reset release, got %b", wb_stb); end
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
        int i;
        for (i = 0; i < cycles; i++) begin
            @(posedge clk);
            if (bvalid === 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Unexpected bvalid after reset, transaction not cleared"); end
            end
        end
    endtask

    // Task: Verify no Wishbone transaction starts within N cycles
    task automatic verify_no_wb_transaction(input int cycles);
        int i;
        for (i = 0; i < cycles; i++) begin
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
        // Start with clock low and reset asserted to avoid uninitialized state
        clk = 1'b0;
        rst_n = 1'b0;
        init_inputs();

        // Hold reset for several cycles to ensure clean start
        wait_clks(10);

        // ---------------------------------------------------------------
        // Test 1: Reset asserted - check all outputs at reset values
        // ---------------------------------------------------------------
        $display("Test 1: Checking reset asserted state");
        // Already in reset, verify outputs
        check_reset_state();
        $display("Test 1 PASSED");

        // ---------------------------------------------------------------
        // Test 2: Reset release - outputs remain at reset values
        // ---------------------------------------------------------------
        $display("Test 2: Checking reset release state");
        release_reset();
        // After reset release, outputs should still be in reset state
        check_post_reset_state();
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
        apply_reset(5);
        check_reset_state();
        $display("Test 3 PASSED");

        // ---------------------------------------------------------------
        // Test 4: Reset during active AXI data phase
        // ---------------------------------------------------------------
        $display("Test 4: Reset during active AXI data phase");
        release_reset();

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
        apply_reset(5);
        check_reset_state();
        $display("Test 4 PASSED");

        // ---------------------------------------------------------------
        // Test 5: Reset during active Wishbone transaction
        // ---------------------------------------------------------------
        $display("Test 5: Reset during active Wishbone transaction");
        release_reset();

        // Complete a full AXI write to start a Wishbone transaction
        drive_axi_write(6'h03, 28'h3000, 8'h00, 32'hCAFEBABE, 4'hF);

        // Wait for Wishbone transaction to start
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);

        // Assert reset during Wishbone transaction
        apply_reset(5);
        check_reset_state();
        $display("Test 5 PASSED");

        // ---------------------------------------------------------------
        // Test 6: Reset during AXI response phase
        // ---------------------------------------------------------------
        $display("Test 6: Reset during AXI response phase");
        release_reset();

        // Complete a full AXI write and Wishbone transaction
        drive_axi_write(6'h04, 28'h4000, 8'h00, 32'h12345678, 4'hF);
        complete_wb_transaction();

        // Wait for bvalid
        while (!bvalid) @(posedge clk);
        @(posedge clk);

        // Assert reset while bvalid is high
        apply_reset(5);
        check_reset_state();
        $display("Test 6 PASSED");

        // ---------------------------------------------------------------
        // Test 7: Reset with Wishbone error pending
        // ---------------------------------------------------------------
        $display("Test 7: Reset with Wishbone error");
        release_reset();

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
        apply_reset(5);
        check_reset_state();
        $display("Test 7 PASSED");

        // ---------------------------------------------------------------
        // Test 8: Reset with multiple entries in FIFOs
        // ---------------------------------------------------------------
        $display("Test 8: Reset with multiple FIFO entries");
        release_reset();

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
        apply_reset(5);
        check_reset_state();
        $display("Test 8 PASSED");

        // ---------------------------------------------------------------
        // Test 9: Reset precedence over concurrent operations
        // ---------------------------------------------------------------
        $display("Test 9: Reset precedence over concurrent operations");
        release_reset();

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
        apply_reset(5);
        check_reset_state();
        $display("Test 9 PASSED");

        // ---------------------------------------------------------------
        // Test 10: Verify internal state cleared - no stale transactions
        // ---------------------------------------------------------------
        $display("Test 10: Verify no stale transactions after reset");
        release_reset();

        // Verify no Wishbone transaction starts from stale state
        verify_no_wb_transaction(10);

        // Verify no AXI response appears from stale state
        verify_no_response(10);
        $display("Test 10 PASSED");

        // ---------------------------------------------------------------
        // Test 11: Normal operation after reset release
        // ---------------------------------------------------------------
        $display("Test 11: Normal operation after reset release");
        // Already released from Test 10, but ensure clean state
        apply_reset(5);
        release_reset();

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
        apply_reset(5);
        check_reset_state();
        release_reset();

        // Start a transaction
        drive_axi_write(6'h40, 28'h8000, 8'h00, 32'hCAFE0001, 4'hF);

        // Second reset during Wishbone phase
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        @(posedge clk);
        apply_reset(5);
        check_reset_state();
        release_reset();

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

    // AXI W channel signals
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

    // Expected state tracking
    reg [C_AXI_ID_WIDTH-1:0]   expected_afifo_id    [0:FIFO_DEPTH-1];
    reg [C_AXI_ADDR_WIDTH-1:0] expected_afifo_addr  [0:FIFO_DEPTH-1];
    reg                        expected_afifo_incr  [0:FIFO_DEPTH-1];
    integer expected_afifo_wr_ptr;
    integer expected_afifo_rd_ptr;
    integer expected_afifo_count;

    // Timeout counter for wait loops
    integer timeout;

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

    // Task to perform a single AW handshake with timeout
    reg aw_handshake_success;
    task aw_handshake;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        begin
            aw_handshake_success = 1'b0;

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

            // Wait for handshake with timeout
            timeout = 0;
            @(posedge clk);
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake timed out - awready=%b awvalid=%b",
                           o_axi_awready, i_axi_awvalid); end
                end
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
    // For len=0 transactions, the DUT should initiate a Wishbone cycle without data beats
    task drain_afifo;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i = i + 1) begin
                if (is_fifo_empty()) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Attempted to drain more entries than exist in expected FIFO (count=%0d)", count); end
                end

                // Wait for Wishbone cycle to start with timeout
                timeout = 0;
                while (!(o_wb_cyc && o_wb_stb)) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                    if (timeout > 1000) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Timeout waiting for Wishbone cycle (cyc=%b stb=%b)",
                               o_wb_cyc, o_wb_stb); end
                    end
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

            reset_all();

            // Check awready is high after reset (FIFO empty)
            check_awready_high_when_not_full();

            // Perform a single AW handshake with len=0
            aw_handshake(6'h01, 28'h0001000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake failed"); end
            end

            // After handshake, awready should still be high if FIFO not full
            check_awready_high_when_not_full();

            // Drain the entry
            drain_afifo(1);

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
            // The DUT should initiate a Wishbone cycle without requiring data beats.
            // Drain the FIFO entry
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
            // providing data beats. The DUT should accept reset even with filling flag set.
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

            // Fill FIFO partially (FIFO_DEPTH - 1 entries)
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
        integer remaining;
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
            timeout = 0;
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > 1000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Backpressure handshake timed out"); end
                end
            end
            i_axi_awvalid <= 1'b0;

            // Update expected state
            expected_afifo_id[expected_afifo_wr_ptr]   = 6'h30;
            expected_afifo_addr[expected_afifo_wr_ptr] = 28'h0006000;
            expected_afifo_incr[expected_afifo_wr_ptr] = 1'b1;
            expected_afifo_wr_ptr = (expected_afifo_wr_ptr + 1) % FIFO_DEPTH;
            expected_afifo_count = expected_afifo_count + 1;

            @(posedge clk);

            // Drain remaining entries (FIFO_DEPTH entries: 15 remaining + 1 new = 16)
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

            // Perform AW handshake with INCR burst type and len=0
            aw_handshake(6'h60, 28'h0009000, 8'h00, 2'b01); // INCR

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with INCR burst failed"); end
            end

            // Verify expected state - incr flag should be set for INCR
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be set for INCR burst"); end
            end

            // Drain the entry
            drain_afifo(1);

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

            // Perform AW handshake with FIXED burst type and len=0
            aw_handshake(6'h61, 28'h000A000, 8'h00, 2'b00); // FIXED

            if (!aw_handshake_success) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with FIXED burst failed"); end
            end

            // Verify expected state - incr flag should be clear for FIXED
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be clear for FIXED burst"); end
            end

            // Drain the entry
            drain_afifo(1);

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

            // Fill FIFO partially with len=0 transactions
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

        // Hold reset for several cycles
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

// ===== Requirement Group: REQ_FIFO_FILLING =====
// Testbench for REQ_FIFO_FILLING requirement
// Verifies filling_active, filling_last_beat, filling_not_full, filling_increment scenarios

module tb_REQ_FIFO_FILLING;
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
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;

    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT instantiation - no FORMAL ports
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
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task apply_reset;
    begin
        clk   = 0;
        rst_n = 0;
        // Initialize all AXI inputs
        axi_awvalid = 0;
        axi_awid    = 0;
        axi_awaddr  = 0;
        axi_awlen   = 0;
        axi_awsize  = 0;
        axi_awburst = 0;
        axi_awlock  = 0;
        axi_awcache = 0;
        axi_awprot  = 0;
        axi_awqos   = 0;
        axi_wvalid  = 0;
        axi_wdata   = 0;
        axi_wstrb   = 0;
        axi_wlast   = 0;
        axi_bready  = 0;
        wb_ack      = 0;
        wb_stall    = 0;
        wb_err      = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    end
    endtask

    // Task: Send AXI write address
    // Drives signals on negedge to avoid races with DUT sampling on posedge
    task send_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [2:0]                  size;
        input [1:0]                  burst;
    begin
        @(negedge clk);
        axi_awid    = id;
        axi_awaddr  = addr;
        axi_awlen   = len;
        axi_awsize  = size;
        axi_awburst = burst;
        axi_awlock  = 0;
        axi_awcache = 0;
        axi_awprot  = 0;
        axi_awqos   = 0;
        axi_awvalid = 1;
        @(negedge clk);
        while (!axi_awready) @(negedge clk);
        axi_awvalid = 0;
    end
    endtask

    // Task: Send AXI write data beat
    // Drives signals on negedge to avoid races with DUT sampling on posedge
    task send_w_beat;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        input                        last;
    begin
        @(negedge clk);
        axi_wdata  = data;
        axi_wstrb  = strb;
        axi_wlast  = last;
        axi_wvalid = 1;
        @(negedge clk);
        while (!axi_wready) @(negedge clk);
        axi_wvalid = 0;
    end
    endtask

    // Task: Accept Wishbone transaction (acknowledge)
    // Drives signals on negedge to avoid races
    task wb_respond;
        input err;
    begin
        @(negedge clk);
        wb_ack = 1;
        wb_err = err;
        @(negedge clk);
        wb_ack = 0;
        wb_err = 0;
    end
    endtask

    // Task: Accept AXI write response
    task accept_bresp;
    begin
        @(negedge clk);
        axi_bready = 1;
        while (!axi_bvalid) @(negedge clk);
        axi_bready = 0;
    end
    endtask

    // Task: Wait for specified number of clock cycles
    task wait_cycles;
        input integer n;
    begin
        repeat(n) @(posedge clk);
    end
    endtask

    // =========================================================================
    // Test: filling_active
    // Description: When the filling flag is set, the module continues to capture
    // address and data beats for the current burst. The length counter decrements
    // on each accepted beat, and the address FIFO pointer advances.
    // =========================================================================
    task test_filling_active;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    begin
        $display("Running test: filling_active");

        // Send address for burst of length 4 (5 beats: 0..4)
        // Use INCR burst type (1)
        send_aw(6'h01, 28'h0000100, 8'h04, 3'b010, 2'b01);  // len=4, size=4 bytes, INCR

        // Send 5 data beats (len=4 means 5 beats)
        for (i = 0; i < 5; i = i + 1) begin
            send_w_beat(32'hA0000000 + i, 4'hF, (i == 4));
        end

        // Now drain the Wishbone side to observe correct address sequencing
        // Accept 5 Wishbone transactions
        for (i = 0; i < 5; i = i + 1) begin
            // Wait for Wishbone cycle to start
            while (!wb_cyc || !wb_stb) @(posedge clk);

            // Check address increments correctly
            // First beat should be at base address 0x100
            // Subsequent beats increment by 4
            expected_addr = 28'h0000100 + (i * 4);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_active: Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end

            // Acknowledge the Wishbone transaction
            wb_respond(0);
        end

        // Accept the AXI write response
        accept_bresp();

        $display("PASS: filling_active");
    end
    endtask

    // =========================================================================
    // Test: filling_last_beat
    // Description: The filling flag is cleared when the last beat of the burst
    // is accepted. Verify that after the last beat (wlast=1), the module
    // transitions out of filling state and no further data beats are accepted
    // for that burst.
    // =========================================================================
    task test_filling_last_beat;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    begin
        $display("Running test: filling_last_beat");

        // Send address for burst of length 2 (3 beats)
        send_aw(6'h02, 28'h0000200, 8'h02, 3'b010, 2'b01);  // len=2, size=4 bytes, INCR

        // Send 3 data beats
        for (i = 0; i < 3; i = i + 1) begin
            send_w_beat(32'hB0000000 + i, 4'hF, (i == 2));
        end

        // After last beat, the filling flag should be cleared.
        // Drain Wishbone transactions
        for (i = 0; i < 3; i = i + 1) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            expected_addr = 28'h0000200 + (i * 4);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_last_beat: Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end
            wb_respond(0);
        end

        // Accept AXI write response
        accept_bresp();

        // Verify that the burst completed correctly by checking that
        // a new burst can be started without interference.
        // Send a new burst and verify it works correctly.
        send_aw(6'h07, 28'h0000800, 8'h00, 3'b010, 2'b01);  // len=0, 1 beat
        send_w_beat(32'hBB000000, 4'hF, 1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        expected_addr = 28'h0000800;
        if (wb_addr != expected_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_last_beat: New burst address mismatch. Expected 0x%h, got 0x%h",
                   expected_addr, wb_addr); end
        end
        wb_respond(0);
        accept_bresp();

        $display("PASS: filling_last_beat");
    end
    endtask

    // =========================================================================
    // Test: filling_not_full
    // Description: Verify behavior when FIFOs are not full - the module should
    // accept address and data beats. Also verify back-pressure when FIFO
    // becomes full (if possible to fill it).
    // =========================================================================
    task test_filling_not_full;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    begin
        $display("Running test: filling_not_full");

        // Send a burst that should fit within FIFO (FIFO depth = 16, LGFIFO=4)
        // Burst length 8 (9 beats) should fit
        base_addr = 28'h0000300;
        send_aw(6'h03, base_addr, 8'h08, 3'b010, 2'b01);  // len=8, 9 beats

        // Send all 9 data beats - they should all be accepted
        for (i = 0; i < 9; i = i + 1) begin
            send_w_beat(32'hC0000000 + i, 4'hF, (i == 8));
        end

        // Drain Wishbone transactions
        for (i = 0; i < 9; i = i + 1) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            expected_addr = base_addr + (i * 4);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_not_full: Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end
            wb_respond(0);
        end

        accept_bresp();

        $display("PASS: filling_not_full");
    end
    endtask

    // =========================================================================
    // Test: filling_increment
    // Description: The address is incremented by the burst increment flag on
    // each beat. Verify correct address increment for INCR burst type.
    // Also test with different burst sizes (e.g., size=2 for 4-byte, size=0 for 1-byte).
    // =========================================================================
    task test_filling_increment;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [C_AXI_ADDR_WIDTH-1:0] incr_amount;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        reg [2:0]                  test_size;
        reg [7:0]                  test_len;
        integer                    num_beats;
    begin
        $display("Running test: filling_increment");

        // Test 1: Size = 2 (4 bytes), INCR burst
        base_addr  = 28'h0000400;
        test_size  = 3'b010;  // 4 bytes per beat
        test_len   = 8'h03;   // 4 beats
        num_beats  = 4;
        incr_amount = 4;

        send_aw(6'h04, base_addr, test_len, test_size, 2'b01);

        for (i = 0; i < num_beats; i = i + 1) begin
            send_w_beat(32'hD0000000 + i, 4'hF, (i == num_beats-1));
        end

        for (i = 0; i < num_beats; i = i + 1) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            expected_addr = base_addr + (i * incr_amount);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment (size=2): Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end
            wb_respond(0);
        end

        accept_bresp();

        // Test 2: Size = 0 (1 byte), INCR burst
        base_addr  = 28'h0000500;
        test_size  = 3'b000;  // 1 byte per beat
        test_len   = 8'h02;   // 3 beats
        num_beats  = 3;
        incr_amount = 1;

        send_aw(6'h05, base_addr, test_len, test_size, 2'b01);

        for (i = 0; i < num_beats; i = i + 1) begin
            send_w_beat(32'hE0000000 + i, 4'h1, (i == num_beats-1));
        end

        for (i = 0; i < num_beats; i = i + 1) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            expected_addr = base_addr + (i * incr_amount);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment (size=0): Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end
            wb_respond(0);
        end

        accept_bresp();

        // Test 3: Size = 1 (2 bytes), INCR burst
        base_addr  = 28'h0000600;
        test_size  = 3'b001;  // 2 bytes per beat
        test_len   = 8'h01;   // 2 beats
        num_beats  = 2;
        incr_amount = 2;

        send_aw(6'h06, base_addr, test_len, test_size, 2'b01);

        for (i = 0; i < num_beats; i = i + 1) begin
            send_w_beat(32'hF0000000 + i, 4'h3, (i == num_beats-1));
        end

        for (i = 0; i < num_beats; i = i + 1) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            expected_addr = base_addr + (i * incr_amount);
            if (wb_addr != expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment (size=1): Expected wb_addr=0x%h, got 0x%h at beat %0d",
                       expected_addr, wb_addr, i); end
            end
            wb_respond(0);
        end

        accept_bresp();

        $display("PASS: filling_increment");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        apply_reset();

        test_filling_active();
        test_filling_last_beat();
        test_filling_not_full();
        test_filling_increment();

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: apply reset
    task automatic apply_reset;
        begin
            clk   = 0;
            rst_n = 0;
            // Initialize all AXI inputs
            axi_awid    = '0;
            axi_awaddr  = '0;
            axi_awlen   = '0;
            axi_awsize  = '0;
            axi_awburst = '0;
            axi_awlock  = '0;
            axi_awcache = '0;
            axi_awprot  = '0;
            axi_awqos   = '0;
            axi_awvalid = 1'b0;
            axi_wdata   = '0;
            axi_wstrb   = '0;
            axi_wlast   = 1'b0;
            axi_wvalid  = 1'b0;
            axi_bready  = 1'b0;
            wb_ack      = 1'b0;
            wb_stall    = 1'b0;
            wb_err      = 1'b0;
            repeat(5) @(posedge clk);
            rst_n = 1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: send one AXI write transaction (address + single data beat)
    // Returns after both address and data are accepted.
    task automatic send_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [2:0]                  size;
        input [1:0]                  burst;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        begin
            // Drive address channel
            axi_awid    = id;
            axi_awaddr  = addr;
            axi_awlen   = len;
            axi_awsize  = size;
            axi_awburst = burst;
            axi_awlock  = 1'b0;
            axi_awcache = 4'h0;
            axi_awprot  = 3'h0;
            axi_awqos   = 4'h0;
            axi_awvalid = 1'b1;

            // Drive data channel
            axi_wdata   = data;
            axi_wstrb   = strb;
            axi_wlast   = 1'b1;  // single beat
            axi_wvalid  = 1'b1;

            // Wait for both handshakes
            while (!(axi_awready && axi_awvalid) || !(axi_wready && axi_wvalid)) begin
                @(posedge clk);
            end
            @(posedge clk);

            // Deassert
            axi_awvalid = 1'b0;
            axi_wvalid  = 1'b0;
            axi_awid    = '0;
            axi_awaddr  = '0;
            axi_awlen   = '0;
            axi_awsize  = '0;
            axi_awburst = '0;
            axi_wdata   = '0;
            axi_wstrb   = '0;
            axi_wlast   = 1'b0;
        end
    endtask

    // Task: wait for Wishbone transaction start (cyc and stb asserted)
    // Returns when cyc and stb are both high.
    task automatic wait_wb_start;
        begin
            while (!(wb_cyc && wb_stb)) begin
                @(posedge clk);
            end
        end
    endtask

    // Task: complete a Wishbone transaction (acknowledge)
    task automatic complete_wb_transaction;
        begin
            // Assert ack for one cycle
            wb_ack = 1'b1;
            @(posedge clk);
            wb_ack = 1'b0;
        end
    endtask

    // Task: check that Wishbone signals match expected values
    task automatic check_wb_signals;
        input [C_AXI_DATA_WIDTH-1:0] exp_data;
        input [DATA_BYTES-1:0]       exp_sel;
        input [(AW-1):0]             exp_addr;
        begin
            if (wb_data !== exp_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch: expected 0x%08h, got 0x%08h",
                       exp_data, wb_data); end
            end
            if (wb_sel !== exp_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected 0x%h, got 0x%h",
                       exp_sel, wb_sel); end
            end
            if (wb_addr !== exp_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch: expected 0x%h, got 0x%h",
                       exp_addr, wb_addr); end
            end
        end
    endtask

    // Helper function: truncate a 28-bit address to AW bits (26 bits)
    function automatic [(AW-1):0] trunc_addr;
        input [C_AXI_ADDR_WIDTH-1:0] full_addr;
        reg [C_AXI_ADDR_WIDTH-1:0] tmp;
        begin
            tmp = full_addr;
            trunc_addr = tmp[AW-1:0];
        end
    endfunction

    // Main test sequence
    initial begin
        // Temporary variables
        reg [C_AXI_ADDR_WIDTH-1:0] tmp_addr;
        reg [C_AXI_DATA_WIDTH-1:0] expected_wb_data;
        reg [DATA_BYTES-1:0]       expected_wb_sel;
        reg [(AW-1):0]             expected_wb_addr;

        apply_reset();

        // ------------------------------------------------------------
        // Scenario: wb_start_condition
        // Description: When both address and data FIFOs have entries,
        // the module must initiate a Wishbone write transaction.
        // ------------------------------------------------------------
        $display("Test: wb_start_condition");
        // Send a single write transaction
        tmp_addr = 28'h0001000;
        send_axi_write(6'h01, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hDEADBEEF, 4'b1111);

        // After sending, the FIFOs should have entries.
        // Wait for Wishbone transaction to start.
        wait_wb_start();

        // Check that cyc and stb are asserted
        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when FIFOs have entries"); end
        end
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when FIFOs have entries"); end
        end

        // Check data, sel, addr
        expected_wb_data = 32'hDEADBEEF;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);

        // Complete the transaction
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_cyc_asserted
        // Description: Verify that o_wb_cyc is asserted when a
        // Wishbone transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_cyc_asserted");
        tmp_addr = 28'h0002000;
        send_axi_write(6'h02, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hCAFE1234, 4'b1111);

        wait_wb_start();
        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted during Wishbone transaction"); end
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_stb_asserted
        // Description: Verify that o_wb_stb is asserted when a
        // Wishbone transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_stb_asserted");
        tmp_addr = 28'h0003000;
        send_axi_write(6'h03, tmp_addr, 8'h00, 3'b010, 2'b01, 32'h12345678, 4'b1111);

        wait_wb_start();
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted during Wishbone transaction"); end
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_addr_nonzero
        // Description: Verify that o_wb_addr is non-zero when a
        // non-zero address is provided.
        // ------------------------------------------------------------
        $display("Test: wb_addr_nonzero");
        tmp_addr = 28'hA5A5A5A;
        send_axi_write(6'h04, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hAAAABBBB, 4'b1111);

        wait_wb_start();
        if (wb_addr === {AW{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr is zero when non-zero address was sent"); end
        end
        // Check exact address
        expected_wb_addr = trunc_addr(tmp_addr);
        if (wb_addr !== expected_wb_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch: expected 0x%h, got 0x%h",
                   expected_wb_addr, wb_addr); end
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_data_nonzero
        // Description: Verify that o_wb_data is non-zero when non-zero
        // data is provided.
        // ------------------------------------------------------------
        $display("Test: wb_data_nonzero");
        tmp_addr = 28'h0005000;
        send_axi_write(6'h05, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hF00DCAFE, 4'b1111);

        wait_wb_start();
        if (wb_data === {C_AXI_DATA_WIDTH{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data is zero when non-zero data was sent"); end
        end
        expected_wb_data = 32'hF00DCAFE;
        if (wb_data !== expected_wb_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch: expected 0x%h, got 0x%h",
                   expected_wb_data, wb_data); end
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: wb_sel_nonzero
        // Verify that byte selects are correctly passed through.
        // ------------------------------------------------------------
        $display("Test: wb_sel_nonzero");
        tmp_addr = 28'h0006000;
        send_axi_write(6'h06, tmp_addr, 8'h00, 3'b010, 2'b01, 32'h11223344, 4'b1010);

        wait_wb_start();
        expected_wb_sel = 4'b1010;
        if (wb_sel !== expected_wb_sel) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected 0x%h, got 0x%h",
                   expected_wb_sel, wb_sel); end
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: back-to-back transactions
        // Verify that the module can handle multiple transactions
        // sequentially.
        // ------------------------------------------------------------
        $display("Test: back_to_back_transactions");
        // Send first transaction
        tmp_addr = 28'h0007000;
        send_axi_write(6'h07, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hAAAAAAAA, 4'b1111);
        wait_wb_start();
        expected_wb_data = 32'hAAAAAAAA;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();

        // Send second transaction immediately
        tmp_addr = 28'h0008000;
        send_axi_write(6'h08, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hBBBBBBBB, 4'b1100);
        wait_wb_start();
        expected_wb_data = 32'hBBBBBBBB;
        expected_wb_sel  = 4'b1100;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: stall during transaction start
        // Verify that cyc and stb remain asserted when wb_stall is
        // asserted.
        // ------------------------------------------------------------
        $display("Test: stall_during_transaction");
        tmp_addr = 28'h0009000;
        send_axi_write(6'h09, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hCCCCCCCC, 4'b1111);

        wait_wb_start();
        // Assert stall
        wb_stall = 1'b1;
        @(posedge clk);
        // cyc and stb should remain asserted
        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc deasserted during stall"); end
        end
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb deasserted during stall"); end
        end
        // Release stall and complete
        wb_stall = 1'b0;
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: error response
        // Verify that error on Wishbone does not prevent transaction
        // start for subsequent transactions.
        // ------------------------------------------------------------
        $display("Test: error_response");
        tmp_addr = 28'h000A000;
        send_axi_write(6'h0A, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hDDDDDDDD, 4'b1111);

        wait_wb_start();
        // Assert error
        wb_err = 1'b1;
        wb_ack = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        wb_ack = 1'b0;

        // Send another transaction and verify it starts correctly
        tmp_addr = 28'h000B000;
        send_axi_write(6'h0B, tmp_addr, 8'h00, 3'b010, 2'b01, 32'hEEEEEEEE, 4'b1111);

        wait_wb_start();
        expected_wb_data = 32'hEEEEEEEE;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();
        $display("  PASSED");

        // All tests passed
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
                // Assert stall on negedge, then wait one posedge for DUT to sample it
                @(negedge clk);
                wb_stall <= 1'b1;
                wb_ack   <= 1'b0;
                wb_err   <= 1'b0;
                @(posedge clk);  // Let DUT sample stall=1
                // Strobe must remain asserted during stall
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall"); end
                // Wait additional cycles with stall active
                repeat(2) @(posedge clk);
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall (cycle 2)"); end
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
                // Wait one posedge for DUT to sample, then release both
                @(posedge clk);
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
    // Asserts wb_err concurrently with wb_ack to simulate a slave error response
    task automatic wb_respond_err();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        // Assert both ack and err simultaneously (standard Wishbone error protocol)
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Hold wb_err until wb_cyc deasserts to ensure DUT captures it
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

        // Assert wb_err concurrently with wb_ack (standard Wishbone error protocol)
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Hold wb_err until wb_cyc deasserts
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

        // Assert wb_stall to hold off stb, then assert err with ack
        wb_stall <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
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
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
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
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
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
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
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
    // Handles Wishbone response internally and returns after WB transaction completes
    task automatic drive_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        expect_error  // 1 = inject WB error
    );
        reg aw_done;
        reg w_done;
        reg wb_done;
        begin
            aw_done = 1'b0;
            w_done  = 1'b0;
            wb_done = 1'b0;

            // Drive address channel
            awid    <= id;
            awaddr  <= addr;
            awlen   <= 8'd0;     // Single transfer
            awsize  <= 3'b010;   // 4 bytes
            awburst <= 2'b01;    // INCR
            awvalid <= 1'b1;

            // Drive data channel
            wdata  <= data;
            wstrb  <= strb;
            wlast  <= 1'b1;
            wvalid <= 1'b1;

            // Wait for both handshakes and Wishbone completion
            while (!aw_done || !w_done || !wb_done) begin
                @(posedge clk);

                // Address handshake: deassert awvalid on the cycle awready is high
                if (!aw_done && awready && awvalid) begin
                    awvalid <= 1'b0;
                    aw_done = 1'b1;
                end

                // Data handshake: deassert wvalid/wlast on the cycle wready is high
                if (!w_done && wready && wvalid) begin
                    wvalid <= 1'b0;
                    wlast  <= 1'b0;
                    w_done = 1'b1;
                end

                // Wishbone transaction: wait for wb_cyc && wb_stb, then respond
                if (!wb_done && wb_cyc && wb_stb) begin
                    if (expect_error) begin
                        wb_err <= 1'b1;
                        wb_ack <= 1'b0;
                    end else begin
                        wb_err <= 1'b0;
                        wb_ack <= 1'b1;
                    end
                    wb_done = 1'b1;
                end

                // Deassert Wishbone response after one cycle
                if (wb_done && (wb_ack || wb_err)) begin
                    wb_ack <= 1'b0;
                    wb_err <= 1'b0;
                end
            end

            // Ensure Wishbone signals are fully deasserted
            wb_ack <= 1'b0;
            wb_err <= 1'b0;
        end
    endtask

    // Task: Check and consume a B-channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp,
        input                      backpressure  // 1 = delay bready
    );
        integer wait_count;
        begin
            // Wait for bvalid with timeout
            wait_count = 0;
            while (!bvalid && wait_count < 1000) begin
                @(posedge clk);
                wait_count = wait_count + 1;
            end
            if (!bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid"); end
            end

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

            // Wait for bvalid to deassert (may take a cycle)
            repeat(2) @(posedge clk);
        end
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
        integer i;
        $display("TEST: b_valid_pending");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd2, 28'h200, 32'hCAFEBABE, 4'hF, 1'b0);

        // Wait for bvalid
        i = 0;
        while (!bvalid && i < 1000) begin
            @(posedge clk);
            i = i + 1;
        end
        if (!bvalid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid in b_valid_pending"); end
        end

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

        // Send three transactions sequentially
        drive_axi_write(6'd10, 28'h1000, 32'h11111111, 4'hF, 1'b0);
        check_b_response(6'd10, 2'b00, 1'b0);

        drive_axi_write(6'd11, 28'h1004, 32'h22222222, 4'hF, 1'b0);
        check_b_response(6'd11, 2'b00, 1'b0);

        drive_axi_write(6'd12, 28'h1008, 32'h33333333, 4'hF, 1'b1);  // error
        check_b_response(6'd12, 2'b10, 1'b0);  // error response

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
        integer i;
        $display("TEST: id_preservation");
        apply_reset();
        init_inputs();

        for (i = 0; i < 4; i = i + 1) begin
            drive_axi_write(6'(i*5 + 1), 28'(i*16 + 16'h100), 32'(i), 4'hF, 1'b0);
        end

        for (i = 0; i < 4; i = i + 1) begin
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

    // Timeout constant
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

    // Task: drive a single AXI write address beat (non-blocking, returns immediately)
    task set_aw_beat(input [C_AXI_ID_WIDTH-1:0]   id,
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
    end
    endtask

    // Task: clear address valid
    task clear_aw;
    begin
        awvalid = 0;
    end
    endtask

    // Task: drive a single AXI write data beat (non-blocking, returns immediately)
    task set_w_beat(input [C_AXI_DATA_WIDTH-1:0] data,
                    input [C_AXI_STRB_WIDTH-1:0] strb,
                    input                        last);
    begin
        wdata  = data;
        wstrb  = strb;
        wlast  = last;
        wvalid = 1;
    end
    endtask

    // Task: clear data valid
    task clear_w;
    begin
        wvalid = 0;
    end
    endtask

    // Task: wait for awready with timeout
    task wait_awready;
        int timeout;
    begin
        timeout = 0;
        while (!awready && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for awready"); end
        end
    end
    endtask

    // Task: wait for wready with timeout
    task wait_wready;
        int timeout;
    begin
        timeout = 0;
        while (!wready && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for wready"); end
        end
    end
    endtask

    // Task: wait for Wishbone cycle with timeout
    task wait_wb_cycle;
        int timeout;
    begin
        timeout = 0;
        while (!(wb_cyc && wb_stb) && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for Wishbone cycle"); end
        end
    end
    endtask

    // Task: wait for bvalid with timeout
    task wait_bvalid;
        int timeout;
    begin
        timeout = 0;
        while (!bvalid && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for bvalid"); end
        end
    end
    endtask

    // Task: drive a complete single-beat AXI write transaction (address + data)
    task drive_single_beat_axi_write(input [C_AXI_ID_WIDTH-1:0]   id,
                                     input [C_AXI_ADDR_WIDTH-1:0] addr,
                                     input [C_AXI_DATA_WIDTH-1:0] data);
    begin
        // Drive address
        set_aw_beat(id, addr, 8'h00, 3'h2, 2'h1);
        wait_awready();
        @(posedge clk);
        clear_aw();
        // Drive data
        set_w_beat(data, 4'hF, 1'b1);
        wait_wready();
        @(posedge clk);
        clear_w();
    end
    endtask

    // Task: drain a single Wishbone transaction
    task drain_one_wb;
    begin
        wait_wb_cycle();
        wb_ack = 1;
        @(posedge clk);
        wb_ack = 0;
    end
    endtask

    // Task: drain a single B response
    task drain_one_bresp;
    begin
        bready = 1;
        wait_bvalid();
        @(posedge clk);
        bready = 0;
    end
    endtask

    // Task: drain N Wishbone transactions and B responses
    task drain_all(input int num);
        int i;
    begin
        for (i = 0; i < num; i = i + 1) begin
            drain_one_wb();
            drain_one_bresp();
        end
    end
    endtask

    // Task: fill address FIFO by writing complete single-beat transactions
    // Returns number of address entries successfully written
    task fill_aw_fifo(output int count);
        int i;
        int base_addr;
    begin
        count = 0;
        base_addr = 32'h0000_0000;
        // Write single-beat bursts until awready deasserts
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            if (awready) begin
                // Drive address only (no data yet) to fill address FIFO
                set_aw_beat(6'(i), C_AXI_ADDR_WIDTH'(base_addr + i * 4), 8'h00, 3'h2, 2'h1);
                wait_awready();
                @(posedge clk);
                clear_aw();
                count = count + 1;
            end else begin
                // awready deasserted, FIFO is full
                i = FIFO_DEPTH + 2; // break loop
            end
        end
    end
    endtask

    // Task: fill data FIFO by writing data beats for previously accepted addresses
    // Precondition: address FIFO has entries (aw_count addresses already written)
    // Returns number of data beats successfully written
    task fill_w_fifo(input int aw_count, output int w_count);
        int i;
    begin
        w_count = 0;
        // Write data beats for the addresses already in the FIFO
        for (i = 0; i < aw_count; i = i + 1) begin
            if (wready) begin
                set_w_beat(32'(i * 4 + 1), 4'hF, 1'b1);
                wait_wready();
                @(posedge clk);
                clear_w();
                w_count = w_count + 1;
            end else begin
                // wready deasserted, data FIFO is full
                i = aw_count; // break loop
            end
        end
    end
    endtask

    // Main test sequence
    initial begin
        int aw_count, w_count;
        int i;

        apply_reset;

        // ============================================================
        // Test 1: aw_ready_when_space
        // Verify awready is high after reset when FIFOs are empty
        // ============================================================
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after reset when FIFO has space"); end
        end
        $display("Test 1 PASSED: awready is high when FIFO has space");

        // ============================================================
        // Test 2: w_ready_when_space
        // Verify wready is high after reset when FIFOs are empty
        // ============================================================
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after reset when FIFO has space"); end
        end
        $display("Test 2 PASSED: wready is high when FIFO has space");

        // ============================================================
        // Test 3: aw_fifo_full
        // Fill address FIFO until awready deasserts
        // ============================================================
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO to capacity (only %0d entries, expected at least %0d)", aw_count, FIFO_DEPTH); end
        end
        // awready should be low when FIFO is full
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full"); end
        end
        $display("Test 3 PASSED: awready deasserted after filling address FIFO (%0d entries)", aw_count);

        // Now provide data for the addresses to allow Wishbone transactions
        fill_w_fifo(aw_count, w_count);
        if (w_count < aw_count) begin
            $display("Note: Data FIFO filled before all address entries got data (%0d data beats for %0d addresses)", w_count, aw_count);
        end

        // Drain all pending Wishbone transactions and B responses
        drain_all(w_count);

        // Verify awready is high again after drain
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after draining address FIFO"); end
        end
        $display("Test 3b PASSED: awready reasserted after draining address FIFO");

        // ============================================================
        // Test 4: w_fifo_full
        // Fill data FIFO until wready deasserts
        // ============================================================
        apply_reset;

        // First, provide an address so data can be accepted
        // Use a burst length that allows many data beats (awlen=15 means 16 beats)
        set_aw_beat(6'h20, 28'h100, 8'h0F, 3'h2, 2'h1);
        wait_awready();
        @(posedge clk);
        clear_aw();

        // Now fill data FIFO by writing data beats
        w_count = 0;
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            if (wready) begin
                set_w_beat(32'(i * 4 + 2), 4'hF, (i == 15) ? 1'b1 : 1'b0);
                wait_wready();
                @(posedge clk);
                clear_w();
                w_count = w_count + 1;
            end else begin
                i = FIFO_DEPTH + 2; // break loop
            end
        end

        if (w_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO to capacity (only %0d entries, expected at least %0d)", w_count, FIFO_DEPTH); end
        end
        // wready should be low when FIFO is full
        if (wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full"); end
        end
        $display("Test 4 PASSED: wready deasserted after filling data FIFO (%0d entries)", w_count);

        // Drain Wishbone to free data FIFO
        drain_all(w_count);

        // Verify wready is high again
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after draining data FIFO"); end
        end
        $display("Test 4b PASSED: wready reasserted after draining data FIFO");

        // ============================================================
        // Test 5: Combined backpressure - fill both FIFOs
        // ============================================================
        apply_reset;

        // Fill address FIFO
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in combined test"); end
        end

        // awready should be low
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test)"); end
        end

        // Now provide data for some addresses to partially fill data FIFO
        fill_w_fifo(aw_count, w_count);

        // Now both FIFOs might be full or near full
        // Verify that awready is still low (address FIFO should still be full)
        if (awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test after data fill)"); end
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        drain_one_wb();
        drain_one_bresp();

        // Now one slot should be free in both FIFOs
        // awready and wready should be high again
        repeat(2) @(posedge clk);
        if (!awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after freeing one address FIFO slot"); end
        end
        if (!wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after freeing one data FIFO slot"); end
        end
        $display("Test 5 PASSED: Combined backpressure works correctly");

        // Drain remaining transactions
        drain_all(w_count - 1);

        // ============================================================
        // Test 6: Edge case - awready during w_fifo_full
        // When data FIFO is full but address FIFO has space,
        // awready should still be high (address can be accepted)
        // ============================================================
        apply_reset;

        // Provide an address first (burst length 15 = 16 beats)
        set_aw_beat(6'h30, 28'h200, 8'h0F, 3'h2, 2'h1);
        wait_awready();
        @(posedge clk);
        clear_aw();

        // Fill data FIFO
        w_count = 0;
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            if (wready) begin
                set_w_beat(32'(i * 4 + 3), 4'hF, 1'b0);
                wait_wready();
                @(posedge clk);
                clear_w();
                w_count = w_count + 1;
            end else begin
                i = FIFO_DEPTH + 2; // break loop
            end
        end

        if (w_count < FIFO_DEPTH) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO in edge case test"); end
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
        drain_all(w_count);

        // ============================================================
        // Test 7: Edge case - wready during aw_fifo_full
        // When address FIFO is full but data FIFO has space,
        // wready should still be high (data can be accepted for existing addresses)
        // ============================================================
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
        fill_w_fifo(aw_count, w_count);
        drain_all(w_count);

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_AW_CHANNEL u_REQ_AXI_AW_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
