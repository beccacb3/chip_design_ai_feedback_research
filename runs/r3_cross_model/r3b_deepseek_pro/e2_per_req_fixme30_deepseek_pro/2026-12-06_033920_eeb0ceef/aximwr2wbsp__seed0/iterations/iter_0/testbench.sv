`timescale 1ns/1ps

// ===== Requirement Group: REQ_AXI_AW_CHANNEL =====
// Testbench for REQ_AXI_AW_CHANNEL
// Verifies AXI write address channel handshake, burst length handling,
// FIFO management, and backpressure behavior.

module tb_REQ_AXI_AW_CHANNEL;
    reg __req_done = 1'b0;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Derived constants
    localparam C_AXI_STRB_WIDTH = C_AXI_DATA_WIDTH / 8;

    // Clock and Reset
    reg clk;
    reg rst_n;

    // AXI Write Address Channel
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

    // AXI Write Data Channel (tied off for this test)
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_STRB_WIDTH-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI Write Response Channel (tied off for this test)
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone Interface (tied off for this test)
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [C_AXI_STRB_WIDTH-1:0] wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Formal debug signals (unused in simulation)
    wire [LGFIFO-1:0] f_fifo_ahead;
    wire [LGFIFO-1:0] f_fifo_dhead;
    wire [LGFIFO-1:0] f_fifo_neck;
    wire [LGFIFO-1:0] f_fifo_torso;
    wire [LGFIFO-1:0] f_fifo_tail;

    // DUT Instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) u_dut (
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
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Drive a single AW transaction and wait for handshake
    task automatic drive_aw_handshake(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [1:0]                  burst,
        input                        expect_ready
    );
        awid    <= id;
        awaddr  <= addr;
        awlen   <= len;
        awsize  <= 3'b010; // 4 bytes
        awburst <= burst;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;

        // Wait for handshake
        @(posedge clk);
        while (!(awvalid && awready)) begin
            @(posedge clk);
        end

        // Check that awready was asserted during handshake
        if (expect_ready && !awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected awready high during handshake"); end
        end

        // Deassert awvalid after handshake
        awvalid <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Check that awready is low (backpressure)
    task automatic check_awready_low();
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low, got %b", awready); end
        end
    endtask

    // Task: Check that awready is high (ready to accept)
    task automatic check_awready_high();
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high, got %b", awready); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: aw_handshake - Basic handshake with awvalid/awready
        // ------------------------------------------------------------
        $display("Test 1: aw_handshake");
        // After reset, FIFO should be empty, awready should be high
        check_awready_high();

        // Drive a single AW transaction
        drive_aw_handshake(6'h01, 28'h0001000, 8'h00, 2'b01, 1'b1);
        // After handshake, awready should still be high (FIFO not full)
        check_awready_high();

        // ------------------------------------------------------------
        // Test 2: aw_burst_len_zero - Burst length zero
        // ------------------------------------------------------------
        $display("Test 2: aw_burst_len_zero");
        // Specification: burst length zero means single transfer, filling flag not set
        // We just verify the handshake completes successfully
        drive_aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01, 1'b1);
        check_awready_high();

        // ------------------------------------------------------------
        // Test 3: aw_burst_len_nonzero - Burst length non-zero
        // ------------------------------------------------------------
        $display("Test 3: aw_burst_len_nonzero");
        // Specification: filling flag set if burst length non-zero
        // We verify handshake completes and awready remains functional
        drive_aw_handshake(6'h03, 28'h0003000, 8'h03, 2'b01, 1'b1);
        check_awready_high();

        // Drive another non-zero burst
        drive_aw_handshake(6'h04, 28'h0004000, 8'h07, 2'b01, 1'b1);
        check_awready_high();

        // ------------------------------------------------------------
        // Test 4: aw_fifo_not_full - FIFO accepts multiple addresses
        // ------------------------------------------------------------
        $display("Test 4: aw_fifo_not_full");
        // Fill FIFO with multiple transactions to verify it doesn't overflow
        // FIFO depth is 16, so we can send up to 16 addresses
        for (int i = 0; i < FIFO_DEPTH - 4; i++) begin
            drive_aw_handshake(6'h10 + i[5:0], 28'h10000 + (i * 28'h100), 8'h00, 2'b01, 1'b1);
        end
        check_awready_high();
        $display("Successfully filled FIFO with %0d addresses", FIFO_DEPTH - 4);

        // ------------------------------------------------------------
        // Test 5: aw_backpressure - FIFO full causes backpressure
        // ------------------------------------------------------------
        $display("Test 5: aw_backpressure");
        // Fill remaining FIFO slots until full
        // We already sent (FIFO_DEPTH - 4) transactions, send 3 more to almost fill
        for (int i = 0; i < 3; i++) begin
            drive_aw_handshake(6'h20 + i[5:0], 28'h20000 + (i * 28'h100), 8'h00, 2'b01, 1'b1);
        end
        // Now FIFO should have 1 slot left (FIFO_DEPTH - 1 entries)
        // Send one more to fill it completely
        drive_aw_handshake(6'h30, 28'h30000, 8'h00, 2'b01, 1'b1);

        // Now FIFO should be full, awready should be low
        // But we need to check without a handshake - just assert awvalid and see awready
        awid    <= 6'h31;
        awaddr  <= 28'h31000;
        awlen   <= 8'h00;
        awsize  <= 3'b010;
        awburst <= 2'b01;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        // awready should be low because FIFO is full
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low when FIFO full, got %b", awready); end
        end
        // Deassert awvalid
        awvalid <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Test 6: Verify awready goes high again after FIFO drains
        // ------------------------------------------------------------
        $display("Test 6: awready recovery after FIFO drain");
        // We need to drain the FIFO by completing Wishbone transactions
        // The DUT will process entries from the FIFO when Wishbone is ready
        // We'll simulate Wishbone accepting transactions
        wb_ack  <= 1'b1;
        wb_stall <= 1'b0;
        wb_err  <= 1'b0;
        bready  <= 1'b1;

        // Wait for FIFO to drain (need enough cycles for all entries to be processed)
        repeat(50) @(posedge clk);

        // Now awready should be high again
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high after FIFO drain, got %b", awready); end
        end

        // Verify we can do another handshake
        drive_aw_handshake(6'h40, 28'h40000, 8'h00, 2'b01, 1'b1);
        check_awready_high();

        // ------------------------------------------------------------
        // Test 7: Multiple back-to-back handshakes with different burst types
        // ------------------------------------------------------------
        $display("Test 7: Back-to-back handshakes with different burst types");
        // INCR burst
        drive_aw_handshake(6'h50, 28'h50000, 8'h04, 2'b01, 1'b1);
        // WRAP burst
        drive_aw_handshake(6'h51, 28'h51000, 8'h03, 2'b10, 1'b1);
        // FIXED burst
        drive_aw_handshake(6'h52, 28'h52000, 8'h02, 2'b00, 1'b1);
        check_awready_high();

        // ------------------------------------------------------------
        // Test 8: Verify awready behavior during reset
        // ------------------------------------------------------------
        $display("Test 8: awready during reset");
        rst_n <= 1'b0;
        @(posedge clk);
        // During reset, awready should be low
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low during reset, got %b", awready); end
        end
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
        // After reset, awready should be high
        check_awready_high();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Simulation timeout"); end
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

    // Expected values for checking
    reg [C_AXI_ADDR_WIDTH-1:0] exp_addr;
    reg [C_AXI_DATA_WIDTH-1:0] exp_data;
    reg [DATA_BYTES-1:0]       exp_sel;

    // Task: apply reset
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
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send one AXI write transaction (single beat, no burst)
    task automatic send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address
        awid    <= '0;
        awaddr  <= addr;
        awlen   <= 8'd0;     // single beat
        awsize  <= 3'b010;   // 4 bytes
        awburst <= 2'b01;    // INCR
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        // Wait for awready
        do @(posedge clk); while (!awready);
        awvalid <= 1'b0;

        // Drive data
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;
        // Wait for wready
        do @(posedge clk); while (!wready);
        wvalid <= 1'b0;
    endtask

    // Task: complete a Wishbone transaction (acknowledge)
    task automatic complete_wb_transaction();
        // Wait for cyc and stb to be asserted
        do @(posedge clk); while (!(wb_cyc && wb_stb));
        // Assert ack for one cycle
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: check Wishbone signals against expected values
    task automatic check_wb_signals(
        input [C_AXI_ADDR_WIDTH-1:0] check_addr,
        input [C_AXI_DATA_WIDTH-1:0] check_data,
        input [DATA_BYTES-1:0]       check_sel
    );
        if (wb_addr !== check_addr[AW-1:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected 0x%0h, got 0x%0h",
                   check_addr[AW-1:0], wb_addr); end
        end
        if (wb_data !== check_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch. Expected 0x%0h, got 0x%0h",
                   check_data, wb_data); end
        end
        if (wb_sel !== check_sel) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch. Expected 0x%0h, got 0x%0h",
                   check_sel, wb_sel); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: wb_start_condition
        // Description: When both address and data FIFOs have entries,
        // the module must initiate a Wishbone write transaction.
        // ------------------------------------------------------------
        $display("Test: wb_start_condition");
        // Send a single AXI write transaction
        exp_addr = 28'hA000000;
        exp_data = 32'hDEADBEEF;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for Wishbone transaction to start
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        // Check that cyc and stb are asserted
        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when FIFOs have entries"); end
        end
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when FIFOs have entries"); end
        end

        // Check address, data, and byte selects
        check_wb_signals(exp_addr, exp_data, exp_sel);

        // Complete the Wishbone transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Consume the AXI response
        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_cyc_asserted
        // Description: Verify that wb_cyc is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_cyc_asserted");
        exp_addr = 28'h1000000;
        exp_data = 32'hCAFEBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for cyc and stb
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted"); end
        end

        // Complete transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_stb_asserted
        // Description: Verify that wb_stb is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_stb_asserted");
        exp_addr = 28'h2000000;
        exp_data = 32'h12345678;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted"); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_addr_nonzero
        // Description: Verify that wb_addr reflects the non-zero
        // address provided in the AXI transaction.
        // ------------------------------------------------------------
        $display("Test: wb_addr_nonzero");
        exp_addr = 28'hABCDEF0;
        exp_data = 32'h5555AAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_addr !== exp_addr[AW-1:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero mismatch. Expected 0x%0h, got 0x%0h",
                   exp_addr[AW-1:0], wb_addr); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_data_nonzero
        // Description: Verify that wb_data reflects the non-zero
        // data provided in the AXI transaction.
        // ------------------------------------------------------------
        $display("Test: wb_data_nonzero");
        exp_addr = 28'h3000000;
        exp_data = 32'hF00DBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_data !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero mismatch. Expected 0x%0h, got 0x%0h",
                   exp_data, wb_data); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: wb_sel with partial strobes
        // ------------------------------------------------------------
        $display("Test: wb_sel_partial");
        exp_addr = 28'h4000000;
        exp_data = 32'h11223344;
        exp_sel  = 4'b0011;  // only lower two bytes valid
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_sel !== exp_sel) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel partial mismatch. Expected 0x%0h, got 0x%0h",
                   exp_sel, wb_sel); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: back-to-back transactions
        // ------------------------------------------------------------
        $display("Test: back_to_back_transactions");
        // First transaction
        exp_addr = 28'h5000000;
        exp_data = 32'hAAAAAAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        // Second transaction
        exp_addr = 28'h6000000;
        exp_data = 32'hBBBBBBBB;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: Wishbone stall during transaction start
        // ------------------------------------------------------------
        $display("Test: wb_stall_during_start");
        exp_addr = 28'h7000000;
        exp_data = 32'hCCCCCCCC;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for cyc and stb
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        // Assert stall for a few cycles
        wb_stall <= 1'b1;
        repeat(3) @(posedge clk);
        wb_stall <= 1'b0;

        // Now acknowledge
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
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

    // Task: Send a single AXI write transaction (burst length = 0)
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Wait for AW ready
        axi_awvalid <= 1'b1;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;
        axi_awsize  <= 3'd2; // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awid    <= 6'h01;
        do begin
            @(posedge clk);
        end while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Wait for W ready
        axi_wvalid <= 1'b1;
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        do begin
            @(posedge clk);
        end while (!axi_wready);
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // Task: Wait for Wishbone cycle to start (wb_cyc and wb_stb asserted)
    task wait_wb_cycle_start();
        do begin
            @(posedge clk);
        end while (!(wb_cyc && wb_stb));
    endtask

    // Task: Wait for Wishbone cycle to end (wb_cyc deasserted)
    task wait_wb_cycle_end();
        do begin
            @(posedge clk);
        end while (wb_cyc);
    endtask

    // Task: Consume AXI response
    task consume_axi_response();
        axi_bready <= 1'b1;
        do begin
            @(posedge clk);
        end while (!axi_bvalid);
        axi_bready <= 1'b0;
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_received
    // Description: Assert wb_ack during a Wishbone transaction and verify
    //              that the cycle ends properly.
    // -----------------------------------------------------------------------
    task test_wb_ack_received();
        $display("Running test_wb_ack_received...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0100, 32'hDEAD_BEEF, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Assert ack (no stall)
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end after ack
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_received");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_stall_active
    // Description: Assert wb_stall during a Wishbone transaction and verify
    //              that stb remains asserted while stalled.
    // -----------------------------------------------------------------------
    task test_wb_stall_active();
        $display("Running test_wb_stall_active...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Assert stall for a few cycles
        wb_stall <= 1'b1;
        repeat(3) @(posedge clk);

        // Verify stb is still asserted during stall
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall"); end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_stall_active");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_no_stall
    // Description: Verify that when no stall is asserted, the transaction
    //              completes normally with ack.
    // -----------------------------------------------------------------------
    task test_wb_no_stall();
        $display("Running test_wb_no_stall...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0300, 32'h1234_5678, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // No stall, assert ack immediately
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_no_stall");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_neck_advance
    // Description: Verify that the neck pointer advances when the slave
    //              accepts the transfer (no stall) and data is available.
    //              This is tested by sending multiple AXI writes and observing
    //              that each Wishbone transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_neck_advance();
        $display("Running test_wb_neck_advance...");
        apply_reset();

        // Send first AXI write
        send_axi_write(28'h0000_0400, 32'hAAAA_AAAA, 4'hF);

        // Wait for first Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete first transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        // Send second AXI write
        send_axi_write(28'h0000_0404, 32'hBBBB_BBBB, 4'hF);

        // Wait for second Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete second transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        $display("PASS: wb_neck_advance");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_cycle_end
    // Description: Verify that wb_cyc is deasserted after the last transfer
    //              in a transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_cycle_end();
        $display("Running test_wb_cycle_end...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0500, 32'hCCCC_CCCC, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for cycle to end
        wait_wb_cycle_end();

        // Verify cyc is deasserted
        if (wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not deasserted after transaction completion"); end
        end

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_cycle_end");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_after_strobe
    // Description: Verify that ack is recognized after stb has been asserted
    //              for some cycles (e.g., after a stall period).
    // -----------------------------------------------------------------------
    task test_wb_ack_after_strobe();
        $display("Running test_wb_ack_after_strobe...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0600, 32'hDDDD_DDDD, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Stall for a few cycles
        wb_stall <= 1'b1;
        repeat(2) @(posedge clk);

        // Verify stb is still asserted
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall in ack_after_strobe test"); end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_after_strobe");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        axi_awid    = 6'h00;
        axi_awaddr  = 28'h0000000;
        axi_awlen   = 8'd0;
        axi_awsize  = 3'd0;
        axi_awburst = 2'b00;
        axi_awlock  = 1'b0;
        axi_awcache = 4'h0;
        axi_awprot  = 3'h0;
        axi_awqos   = 4'h0;
        axi_wdata   = 32'h00000000;
        axi_wstrb   = 4'h0;
        axi_wlast   = 1'b0;

        // Run all tests
        test_wb_ack_received();
        test_wb_stall_active();
        test_wb_no_stall();
        test_wb_neck_advance();
        test_wb_cycle_end();
        test_wb_ack_after_strobe();

        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;

    // DUT Parameters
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

    // AXI Write Address Channel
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

    // AXI Write Data Channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone Interface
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
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Wait for AW ready
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;     // Single beat
        axi_awsize  <= 3'd2;     // 4 bytes
        axi_awburst <= 2'd1;     // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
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

    // Task: Complete a Wishbone transaction with error
    // Asserts wb_err while stb is active, then deasserts after cycle ends
    task wb_respond_with_error();
        // Wait for wb_stb to be asserted
        while (!wb_stb) @(posedge clk);
        // Assert error on the next cycle (or same cycle if already asserted)
        @(posedge clk);
        wb_err <= 1'b1;
        // Wait for wb_cyc and wb_stb to deassert (DUT should terminate)
        do @(posedge clk); while (wb_cyc || wb_stb);
        // Deassert error
        wb_err <= 1'b0;
    endtask

    // Task: Complete a Wishbone transaction normally (ack)
    task wb_respond_with_ack();
        while (!wb_stb) @(posedge clk);
        @(posedge clk);
        wb_ack <= 1'b1;
        do @(posedge clk); while (wb_cyc || wb_stb);
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for and check AXI response
    task check_axi_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        // Wait for bvalid
        while (!axi_bvalid) @(posedge clk);
        // Check ID and response
        if (axi_bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch. Expected %0d, got %0d", exp_id, axi_bid); end
        end
        if (axi_bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response BRESP mismatch. Expected %0d, got %0d", exp_resp, axi_bresp); end
        end
        // Accept response
        axi_bready <= 1'b1;
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: wb_err_during_stb
        // Description: Assert wb_err while wb_stb is active.
        // Expectation: DUT terminates wb_cyc and wb_stb, records error,
        //              and returns error response (SLVERR = 2'b10).
        // ------------------------------------------------------------
        $display("Test: wb_err_during_stb");
        fork
            begin
                send_axi_write(6'd1, 28'h1000, 32'hDEADBEEF, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Check that error response is returned
        check_axi_response(6'd1, 2'b10);
        $display("PASS: wb_err_during_stb");

        // ------------------------------------------------------------
        // Scenario 2: wb_err_during_cycle
        // Description: Assert wb_err while wb_cyc is active but wb_stb
        //              might be deasserted (e.g., during a stall).
        //              We create a stall condition, then assert error.
        // Expectation: DUT terminates cycle, records error, returns SLVERR.
        // ------------------------------------------------------------
        $display("Test: wb_err_during_cycle");
        // Start a transaction
        fork
            begin
                send_axi_write(6'd2, 28'h2000, 32'hCAFEBABE, 4'hF);
            end
            begin
                // Wait for stb
                while (!wb_stb) @(posedge clk);
                // Assert stall to hold the transaction
                wb_stall <= 1'b1;
                @(posedge clk);
                // Now assert error while stalled (cyc=1, stb=1, stall=1)
                wb_err <= 1'b1;
                // Wait for DUT to terminate
                do @(posedge clk); while (wb_cyc || wb_stb);
                wb_err   <= 1'b0;
                wb_stall <= 1'b0;
            end
        join
        check_axi_response(6'd2, 2'b10);
        $display("PASS: wb_err_during_cycle");

        // ------------------------------------------------------------
        // Scenario 3: err_state_active
        // Description: After an error, the DUT enters error state.
        //              While in error state, it must not start a new
        //              Wishbone transaction. We send a new AXI write
        //              and verify that wb_cyc is not asserted until
        //              the error state is cleared (by draining the
        //              error response).
        // ------------------------------------------------------------
        $display("Test: err_state_active");
        // First, cause an error
        fork
            begin
                send_axi_write(6'd3, 28'h3000, 32'h11111111, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Do NOT consume the response yet. Send another write.
        // The DUT should accept the AXI address/data (if FIFO not full)
        // but must NOT assert wb_cyc because error state is active.
        fork
            begin
                // Send second write while error response is pending
                send_axi_write(6'd4, 28'h4000, 32'h22222222, 4'hF);
            end
            begin
                // Monitor wb_cyc: it should NOT assert until error is cleared
                // Wait a few cycles to ensure no wb_cyc
                repeat(10) @(posedge clk);
                if (wb_cyc) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc asserted while error state should be active"); end
                end
            end
        join
        // Now consume the first error response
        check_axi_response(6'd3, 2'b10);
        // After clearing error state, the second transaction should proceed
        // We need to complete it (with ack or error). Let's use ack.
        fork
            begin
                wb_respond_with_ack();
            end
            begin
                check_axi_response(6'd4, 2'b00); // OKAY
            end
        join
        $display("PASS: err_state_active");

        // ------------------------------------------------------------
        // Scenario 4: err_state_clear
        // Description: Verify that after the error response is consumed
        //              (bready), the error state is cleared and new
        //              Wishbone transactions can proceed normally.
        //              This is partially covered above, but we do a
        //              dedicated test: cause error, consume response,
        //              then send a new write and verify it completes OK.
        // ------------------------------------------------------------
        $display("Test: err_state_clear");
        // Cause error
        fork
            begin
                send_axi_write(6'd5, 28'h5000, 32'h33333333, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Consume error response
        check_axi_response(6'd5, 2'b10);
        // Now send a new write and verify it completes normally
        fork
            begin
                send_axi_write(6'd6, 28'h6000, 32'h44444444, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd6, 2'b00);
        $display("PASS: err_state_clear");

        // ------------------------------------------------------------
        // Additional corner: Multiple errors in succession
        // ------------------------------------------------------------
        $display("Test: multiple_errors");
        // Error 1
        fork
            begin
                send_axi_write(6'd7, 28'h7000, 32'h55555555, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd7, 2'b10);
        // Error 2 immediately after
        fork
            begin
                send_axi_write(6'd8, 28'h8000, 32'h66666666, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd8, 2'b10);
        // Normal after errors
        fork
            begin
                send_axi_write(6'd9, 28'h9000, 32'h77777777, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd9, 2'b00);
        $display("PASS: multiple_errors");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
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

    // Task: apply reset
    task automatic apply_reset();
        clk   = 0;
        rst_n = 0;
        // Initialize all driving signals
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
        wb_stall= 1'b0;
        wb_err  = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: drive a single AXI write transaction (address + data) and complete it on Wishbone side
    // Returns the expected bid and bresp for checking
    task automatic drive_single_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        inject_wb_err,
        output [C_AXI_ID_WIDTH-1:0]  exp_id,
        output [1:0]                 exp_resp
    );
        // Drive address
        awid    = id;
        awaddr  = addr;
        awlen   = 8'h00;  // single beat
        awsize  = 3'b010; // 4 bytes
        awburst = 2'b01;  // INCR
        awlock  = 1'b0;
        awcache = 4'h0;
        awprot  = 3'h0;
        awqos   = 4'h0;
        awvalid = 1'b1;
        // Wait for awready
        do @(posedge clk); while (!awready);
        awvalid = 1'b0;

        // Drive data
        wdata  = data;
        wstrb  = strb;
        wlast  = 1'b1;
        wvalid = 1'b1;
        do @(posedge clk); while (!wready);
        wvalid = 1'b0;
        wlast  = 1'b0;

        // Now the transaction is in the FIFO. Drive Wishbone handshake.
        // Wait for wb_cyc and wb_stb
        while (!(wb_cyc && wb_stb)) @(posedge clk);

        // Apply stall if desired (not used in basic tests, but we can)
        wb_stall = 1'b0;
        wb_ack   = 1'b1;
        wb_err   = inject_wb_err;
        @(posedge clk);
        wb_ack   = 1'b0;
        wb_err   = 1'b0;

        exp_id   = id;
        exp_resp = inject_wb_err ? 2'b10 : 2'b00; // SLVERR or OKAY
    endtask

    // Task: check B channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        // Wait for bvalid
        while (!bvalid) @(posedge clk);
        // Check ID and RESP
        if (bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid); end
        end
        if (bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0b, got %0b", exp_resp, bresp); end
        end
        // Complete handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;
        // After handshake, bvalid should deassert (or may remain if another response pending)
        // We'll check deassertion in specific tests
    endtask

    // Test: b_handshake - basic handshake, bvalid asserted, bready completes it
    task automatic test_b_handshake();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_handshake");
        apply_reset();
        drive_single_write(6'h01, 28'h000_0000, 32'hDEAD_BEEF, 4'hF, 1'b0, exp_id, exp_resp);
        // Wait for bvalid
        while (!bvalid) @(posedge clk);
        // Check values
        if (bid !== exp_id)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BID mismatch"); end
        if (bresp !== exp_resp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BRESP mismatch"); end
        // Handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;
        // bvalid should deassert after handshake (if no other pending)
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: bvalid did not deassert after handshake"); end
        $display("PASS: b_handshake");
    endtask

    // Test: b_valid_pending - bvalid remains high until bready is asserted
    task automatic test_b_valid_pending();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_valid_pending");
        apply_reset();
        drive_single_write(6'h02, 28'h000_0004, 32'hCAFE_F00D, 4'hF, 1'b0, exp_id, exp_resp);
        // Wait for bvalid
        while (!bvalid) @(posedge clk);
        // Keep bready low for several cycles
        repeat(5) begin
            @(posedge clk);
            if (bvalid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid dropped before bready"); end
            if (bid !== exp_id)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BID changed while pending"); end
            if (bresp !== exp_resp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BRESP changed while pending"); end
        end
        // Now complete handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid did not deassert after handshake"); end
        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - response code OKAY (00) on successful Wishbone transaction
    task automatic test_b_success();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_success");
        apply_reset();
        drive_single_write(6'h03, 28'h000_0008, 32'h1234_5678, 4'hF, 1'b0, exp_id, exp_resp);
        if (exp_resp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_success: Expected OKAY response"); end
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_success");
    endtask

    // Test: b_error - response code SLVERR (10) when Wishbone returns error
    task automatic test_b_error();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_error");
        apply_reset();
        drive_single_write(6'h04, 28'h000_000C, 32'hDEAD_0001, 4'hF, 1'b1, exp_id, exp_resp);
        if (exp_resp !== 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_error: Expected SLVERR response"); end
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_error");
    endtask

    // Test: b_id_nonzero - verify that non-zero IDs are correctly returned
    task automatic test_b_id_nonzero();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_id_nonzero");
        apply_reset();
        // Use max ID value
        drive_single_write({C_AXI_ID_WIDTH{1'b1}}, 28'h000_0010, 32'hAAAA_BBBB, 4'hF, 1'b0, exp_id, exp_resp);
        check_b_response(exp_id, exp_resp);
        // Use another non-zero ID
        drive_single_write(6'h2A, 28'h000_0014, 32'hCCCC_DDDD, 4'hF, 1'b0, exp_id, exp_resp);
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_id_nonzero");
    endtask

    // Test: b_backpressure - multiple transactions, check FIFO behavior and backpressure
    task automatic test_b_backpressure();
        reg [C_AXI_ID_WIDTH-1:0] exp_id1, exp_id2, exp_id3;
        reg [1:0]                exp_resp1, exp_resp2, exp_resp3;
        $display("TEST: b_backpressure");
        apply_reset();

        // Send three transactions without consuming B responses
        drive_single_write(6'h10, 28'h000_0100, 32'h1111_1111, 4'hF, 1'b0, exp_id1, exp_resp1);
        drive_single_write(6'h11, 28'h000_0104, 32'h2222_2222, 4'hF, 1'b0, exp_id2, exp_resp2);
        drive_single_write(6'h12, 28'h000_0108, 32'h3333_3333, 4'hF, 1'b0, exp_id3, exp_resp3);

        // Now consume responses in order
        check_b_response(exp_id1, exp_resp1);
        check_b_response(exp_id2, exp_resp2);
        check_b_response(exp_id3, exp_resp3);

        // Verify bvalid is low after all consumed
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_backpressure: bvalid not low after consuming all responses"); end

        // Now test interleaved: send one, consume, send another, consume
        drive_single_write(6'h20, 28'h000_0200, 32'h4444_4444, 4'hF, 1'b0, exp_id1, exp_resp1);
        check_b_response(exp_id1, exp_resp1);
        drive_single_write(6'h21, 28'h000_0204, 32'h5555_5555, 4'hF, 1'b0, exp_id2, exp_resp2);
        check_b_response(exp_id2, exp_resp2);

        // Test with error mixed
        drive_single_write(6'h30, 28'h000_0300, 32'h6666_6666, 4'hF, 1'b0, exp_id1, exp_resp1);
        drive_single_write(6'h31, 28'h000_0304, 32'h7777_7777, 4'hF, 1'b1, exp_id2, exp_resp2); // error
        drive_single_write(6'h32, 28'h000_0308, 32'h8888_8888, 4'hF, 1'b0, exp_id3, exp_resp3);
        check_b_response(exp_id1, exp_resp1);
        check_b_response(exp_id2, exp_resp2);
        check_b_response(exp_id3, exp_resp3);

        $display("PASS: b_backpressure");
    endtask

    // Main test sequence
    initial begin
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();

        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
    task automatic apply_reset();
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
        wb_ack  = 1'b0;
        wb_stall= 1'b0;
        wb_err  = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: drive a single AXI write address beat
    task automatic drive_aw_beat(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst
    );
        awid    <= id;
        awaddr  <= addr;
        awlen   <= len;
        awsize  <= size;
        awburst <= burst;
        awlock  <= '0;
        awcache <= '0;
        awprot  <= '0;
        awqos   <= '0;
        awvalid <= 1'b1;
    endtask

    // Task: deassert address channel
    task automatic deassert_aw();
        awvalid <= 1'b0;
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= '0;
        awburst <= '0;
    endtask

    // Task: drive a single AXI write data beat
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb,
        input                        last
    );
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= last;
        wvalid <= 1'b1;
    endtask

    // Task: deassert data channel
    task automatic deassert_w();
        wvalid <= 1'b0;
        wdata  <= '0;
        wstrb  <= '0;
        wlast  <= 1'b0;
    endtask

    // Task: wait for a Wishbone transaction to appear and complete it
    task automatic complete_wb_transaction(
        input bit expect_err = 1'b0
    );
        // Wait until wb_cyc and wb_stb are asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
        end
        // Provide ack (and optionally err) after one cycle
        @(posedge clk);
        wb_ack  <= 1'b1;
        wb_err  <= expect_err;
        wb_stall<= 1'b0;
        @(posedge clk);
        wb_ack  <= 1'b0;
        wb_err  <= 1'b0;
    endtask

    // Task: drain all pending Wishbone transactions
    task automatic drain_wb_transactions(int count);
        for (int i = 0; i < count; i++) begin
            complete_wb_transaction(1'b0);
        end
    endtask

    // Task: accept a B response
    task automatic accept_b_response();
        bready <= 1'b1;
        while (!bvalid) begin
            @(posedge clk);
        end
        @(posedge clk);
        bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        apply_reset();

        // ============================================================
        // Test 1: aw_ready_when_space
        // Verify that awready is asserted when FIFO is empty (has space)
        // ============================================================
        $display("Test 1: aw_ready_when_space");
        // After reset, FIFOs should be empty, awready should be high
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after reset when FIFO empty"); end
        end
        // Drive one address beat
        @(posedge clk);
        drive_aw_beat(6'h01, 28'h000_0000, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        // awready should be asserted and transaction accepted
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted with space available"); end
        end
        deassert_aw();
        @(posedge clk);
        $display("Test 1 PASSED");

        // ============================================================
        // Test 2: w_ready_when_space
        // Verify that wready is asserted when data FIFO has space
        // ============================================================
        $display("Test 2: w_ready_when_space");
        // Drive one data beat (corresponding to the address beat above)
        @(posedge clk);
        drive_w_beat(32'hA5A5A5A5, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted with data FIFO space available"); end
        end
        deassert_w();
        @(posedge clk);
        $display("Test 2 PASSED");

        // Drain the pending transaction to empty FIFOs
        drain_wb_transactions(1);
        accept_b_response();

        // ============================================================
        // Test 3: aw_fifo_full
        // Fill the address FIFO until full, verify awready deasserts
        // ============================================================
        $display("Test 3: aw_fifo_full");
        // Fill address FIFO with FIFO_DEPTH transactions
        // We need to send address beats without corresponding data beats
        // to fill the address FIFO independently.
        // Note: The DUT may have coupled FIFOs; we need to observe behavior.
        // Strategy: Send address beats, keep data valid low.
        // The address FIFO depth is FIFO_DEPTH.
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            @(posedge clk);
            drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'b010, 2'b01);
            @(posedge clk);
            if (awready !== 1'b1) begin
                $display("awready deasserted at address beat %0d (FIFO may be full)", i);
                // If it deasserts earlier, that's acceptable if FIFO is full
                // We'll check that it stays deasserted
            end
            deassert_aw();
        end
        // Now try one more address beat; awready should be deasserted
        @(posedge clk);
        drive_aw_beat(6'hFF, 28'hFFFF_FFF, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full"); end
        end
        deassert_aw();
        @(posedge clk);
        $display("Test 3 PASSED");

        // ============================================================
        // Test 4: w_fifo_full
        // Fill the data FIFO until full, verify wready deasserts
        // ============================================================
        $display("Test 4: w_fifo_full");
        // First, drain all pending Wishbone transactions to empty FIFOs
        // We have FIFO_DEPTH address beats pending, need to provide data and drain
        // Provide data beats for the pending address beats
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            @(posedge clk);
            drive_w_beat(32'(i), 4'hF, (i == FIFO_DEPTH-1) ? 1'b1 : 1'b0);
            @(posedge clk);
            deassert_w();
        end
        // Drain all Wishbone transactions
        drain_wb_transactions(FIFO_DEPTH);
        // Accept B responses
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // Now fill data FIFO by sending data beats without address beats
        // But the DUT may require address before data. Let's send address+data pairs
        // but not drain Wishbone, so data FIFO fills up.
        // Send FIFO_DEPTH transactions (address + data) without draining Wishbone
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            @(posedge clk);
            drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'b010, 2'b01);
            @(posedge clk);
            deassert_aw();
            @(posedge clk);
            drive_w_beat(32'(i), 4'hF, 1'b1);
            @(posedge clk);
            deassert_w();
        end
        // Now try one more data beat; wready should be deasserted
        @(posedge clk);
        drive_w_beat(32'hDEAD_BEEF, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full"); end
        end
        deassert_w();
        @(posedge clk);
        $display("Test 4 PASSED");

        // Drain remaining transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 5: Backpressure interaction - awready and wready
        // Verify that when one FIFO is full, the corresponding ready
        // is deasserted, but the other may still accept if space exists.
        // ============================================================
        $display("Test 5: Backpressure interaction");
        // Fill address FIFO partially, then check wready still works
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            @(posedge clk);
            drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'b010, 2'b01);
            @(posedge clk);
            deassert_aw();
        end
        // wready should still be asserted (data FIFO empty)
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space"); end
        end
        // Now fill data FIFO partially
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            @(posedge clk);
            drive_w_beat(32'(i), 4'hF, 1'b1);
            @(posedge clk);
            deassert_w();
        end
        // awready should still be asserted (address FIFO not full yet)
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when address FIFO has space"); end
        end
        $display("Test 5 PASSED");

        // Drain all
        drain_wb_transactions(FIFO_DEPTH/2);
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 6: Verify awready/wready re-assert after drain
        // ============================================================
        $display("Test 6: Ready re-assert after drain");
        // Fill both FIFOs completely
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            @(posedge clk);
            drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'b010, 2'b01);
            @(posedge clk);
            deassert_aw();
            @(posedge clk);
            drive_w_beat(32'(i), 4'hF, 1'b1);
            @(posedge clk);
            deassert_w();
        end
        // Verify both are deasserted
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when full"); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when full"); end
        end
        // Drain one transaction
        complete_wb_transaction(1'b0);
        accept_b_response();
        // Now at least one of awready/wready should be asserted
        @(posedge clk);
        if (awready !== 1'b1 && wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Neither awready nor wready asserted after drain"); end
        end
        // Drain all remaining
        drain_wb_transactions(FIFO_DEPTH-1);
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            accept_b_response();
        end
        $display("Test 6 PASSED");

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_AXI_AW_CHANNEL u_REQ_AXI_AW_CHANNEL();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
