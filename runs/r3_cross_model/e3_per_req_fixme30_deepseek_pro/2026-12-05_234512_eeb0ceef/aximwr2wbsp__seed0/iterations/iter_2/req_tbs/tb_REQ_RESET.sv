// Testbench for REQ_RESET requirement
// Verifies reset behavior of aximwr2wbsp module
module tb_REQ_RESET;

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
            $fatal(1, "FAIL: [REQ_RESET] awready not 0 during reset, got %b", awready);
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wready not 0 during reset, got %b", wready);
        end

        // Check AXI response channel
        if (bvalid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] bvalid not 0 during reset, got %b", bvalid);
        end
        if (bid !== '0) begin
            $fatal(1, "FAIL: [REQ_RESET] bid not 0 during reset, got %h", bid);
        end
        if (bresp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_RESET] bresp not 0 during reset, got %b", bresp);
        end

        // Check Wishbone outputs
        if (wb_cyc !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_cyc not 0 during reset, got %b", wb_cyc);
        end
        if (wb_stb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_stb not 0 during reset, got %b", wb_stb);
        end
    endtask

    // Task: Check outputs after reset release (should remain in reset state)
    task automatic check_post_reset_state;
        // After reset release, outputs should still be in reset state
        // until valid transactions are initiated
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] awready not 0 after reset release, got %b", awready);
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wready not 0 after reset release, got %b", wready);
        end
        if (bvalid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] bvalid not 0 after reset release, got %b", bvalid);
        end
        if (wb_cyc !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_cyc not 0 after reset release, got %b", wb_cyc);
        end
        if (wb_stb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_stb not 0 after reset release, got %b", wb_stb);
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
            $fatal(1, "FAIL: [REQ_RESET] bid mismatch, expected %h, got %h", expected_id, bid);
        end
        if (bresp !== expected_resp) begin
            $fatal(1, "FAIL: [REQ_RESET] bresp mismatch, expected %b, got %b", expected_resp, bresp);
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
                $fatal(1, "FAIL: [REQ_RESET] Unexpected bvalid after reset, transaction not cleared");
            end
        end
    endtask

    // Task: Verify no Wishbone transaction starts within N cycles
    task automatic verify_no_wb_transaction(input int cycles);
        int i;
        for (i = 0; i < cycles; i++) begin
            @(posedge clk);
            if (wb_cyc === 1'b1 || wb_stb === 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] Unexpected Wishbone transaction after reset, internal state not cleared");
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
        $finish;
    end

endmodule
