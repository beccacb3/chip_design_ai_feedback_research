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

    // Derived constants
    localparam STRB_WIDTH = C_AXI_DATA_WIDTH / 8;

    // Clock and reset
    reg i_axi_clk;
    reg i_axi_reset_n;

    // AXI write address channel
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
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [STRB_WIDTH-1:0]       i_axi_wstrb;
    reg                         i_axi_wlast;
    reg                         i_axi_wvalid;

    // AXI write response channel
    reg                         i_axi_bready;

    // Wishbone inputs
    reg                         i_wb_ack;
    reg                         i_wb_stall;
    reg                         i_wb_err;

    // DUT outputs
    wire                        o_axi_awready;
    wire                        o_axi_wready;
    wire [C_AXI_ID_WIDTH-1:0]   o_axi_bid;
    wire [1:0]                  o_axi_bresp;
    wire                        o_axi_bvalid;
    wire                        o_wb_cyc;
    wire                        o_wb_stb;
    wire [(AW-1):0]             o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [STRB_WIDTH-1:0]       o_wb_sel;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk     (i_axi_clk),
        .i_axi_reset_n (i_axi_reset_n),
        .o_axi_awready (o_axi_awready),
        .i_axi_awid    (i_axi_awid),
        .i_axi_awaddr  (i_axi_awaddr),
        .i_axi_awlen   (i_axi_awlen),
        .i_axi_awsize  (i_axi_awsize),
        .i_axi_awburst (i_axi_awburst),
        .i_axi_awlock  (i_axi_awlock),
        .i_axi_awcache (i_axi_awcache),
        .i_axi_awprot  (i_axi_awprot),
        .i_axi_awqos   (i_axi_awqos),
        .i_axi_awvalid (i_axi_awvalid),
        .o_axi_wready  (o_axi_wready),
        .i_axi_wdata   (i_axi_wdata),
        .i_axi_wstrb   (i_axi_wstrb),
        .i_axi_wlast   (i_axi_wlast),
        .i_axi_wvalid  (i_axi_wvalid),
        .o_axi_bid     (o_axi_bid),
        .o_axi_bresp   (o_axi_bresp),
        .o_axi_bvalid  (o_axi_bvalid),
        .i_axi_bready  (i_axi_bready),
        .o_wb_cyc      (o_wb_cyc),
        .o_wb_stb      (o_wb_stb),
        .o_wb_addr     (o_wb_addr),
        .o_wb_data     (o_wb_data),
        .o_wb_sel      (o_wb_sel),
        .i_wb_ack      (i_wb_ack),
        .i_wb_stall    (i_wb_stall),
        .i_wb_err      (i_wb_err)
    );

    // Clock generation
    always #5 i_axi_clk = ~i_axi_clk;

    // Task to apply reset and wait for DUT to settle
    task apply_reset;
        begin
            i_axi_reset_n = 1'b0;
            // Wait multiple clock edges to ensure DUT samples reset and updates outputs
            repeat(5) @(posedge i_axi_clk);
        end
    endtask

    // Task to release reset and wait for DUT to settle
    task release_reset;
        begin
            i_axi_reset_n = 1'b1;
            // Wait multiple clock edges for DUT to exit reset cleanly
            repeat(5) @(posedge i_axi_clk);
        end
    endtask

    // Task to initialize all inputs to inactive/default values
    task init_inputs;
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

    // Task to check all outputs are at reset values
    task check_reset_values;
        begin
            // AXI ready signals: during reset they should be low (inactive)
            if (o_axi_awready !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not 0 during reset, got %b", o_axi_awready); end
            if (o_axi_wready !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not 0 during reset, got %b", o_axi_wready); end

            // AXI response channel
            if (o_axi_bvalid !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 during reset, got %b", o_axi_bvalid); end
            if (o_axi_bid !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bid not 0 during reset, got %h", o_axi_bid); end
            if (o_axi_bresp !== 2'b00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not 0 during reset, got %b", o_axi_bresp); end

            // Wishbone control signals
            if (o_wb_cyc !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 during reset, got %b", o_wb_cyc); end
            if (o_wb_stb !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 during reset, got %b", o_wb_stb); end

            // Wishbone data/address/sel: spec says "cleared to reset values"
            if (o_wb_addr !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_addr not 0 during reset, got %h", o_wb_addr); end
            if (o_wb_data !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_data not 0 during reset, got %h", o_wb_data); end
            if (o_wb_sel !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_sel not 0 during reset, got %b", o_wb_sel); end
        end
    endtask

    // Task to drive a complete AXI write transaction (address + data) to fill internal state
    task drive_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0]                  awlen;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [STRB_WIDTH-1:0]       wstrb;
        begin
            // Drive address
            i_axi_awid    = awid;
            i_axi_awaddr  = awaddr;
            i_axi_awlen   = awlen;
            i_axi_awsize  = 3'b010;  // 4 bytes
            i_axi_awburst = 2'b01;   // INCR
            i_axi_awlock  = 1'b0;
            i_axi_awcache = 4'b0;
            i_axi_awprot  = 3'b0;
            i_axi_awqos   = 4'b0;
            i_axi_awvalid = 1'b1;

            // Wait for awready
            while (!o_axi_awready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_awvalid = 1'b0;

            // Drive data
            i_axi_wdata  = wdata;
            i_axi_wstrb  = wstrb;
            i_axi_wlast  = 1'b1;
            i_axi_wvalid = 1'b1;

            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 1'b0;
            i_axi_wlast  = 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        i_axi_clk = 1'b0;
        init_inputs();

        // ============================================
        // SCENARIO 1: reset_asserted
        // ============================================
        $display("Starting RESET ASSERTED scenario");

        // Apply reset and wait for DUT to settle
        apply_reset();

        // Check all outputs during reset (after DUT has had time to update)
        check_reset_values();

        // While reset is still asserted, try to drive some AXI activity
        // to verify reset takes precedence over concurrent operations.
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wlast   = 1'b1;
        i_axi_bready  = 1'b1;
        i_wb_ack      = 1'b1;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;

        // Wait multiple clock edges with reset still asserted and inputs active
        repeat(5) @(posedge i_axi_clk);

        // Outputs must still be at reset values despite input activity
        check_reset_values();

        // Clear inputs
        init_inputs();

        $display("RESET ASSERTED scenario passed");

        // ============================================
        // SCENARIO 2: reset_release
        // ============================================
        $display("Starting RESET RELEASE scenario");

        // First, release reset to start from a clean state
        release_reset();

        // Drive a write transaction to populate internal FIFOs
        drive_axi_write(6'h01, 28'h000_1000, 8'h00, 32'hDEAD_BEEF, 4'b1111);

        // Let some cycles pass to allow internal state to develop
        repeat(5) @(posedge i_axi_clk);

        // Now assert reset while internal state is non-zero
        apply_reset();

        // Check reset values again (reset must clear all internal state)
        check_reset_values();

        // Release reset and verify module can operate normally afterwards
        release_reset();

        // After reset release, outputs should be in a clean state.
        // Verify that o_wb_cyc and o_wb_stb are low (no lingering transaction).
        if (o_wb_cyc !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 after reset release, got %b", o_wb_cyc); end
        if (o_wb_stb !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 after reset release, got %b", o_wb_stb); end
        if (o_axi_bvalid !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 after reset release, got %b", o_axi_bvalid); end

        // Drive a new transaction to confirm module is functional after reset
        drive_axi_write(6'h02, 28'h000_2000, 8'h00, 32'hCAFE_BABE, 4'b1111);

        // Check that Wishbone transaction starts (o_wb_cyc asserted)
        // Give some time for the module to process
        repeat(5) @(posedge i_axi_clk);
        if (o_wb_cyc !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not asserted after post-reset transaction"); end

        // Complete the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge i_axi_clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        repeat(5) @(posedge i_axi_clk);
        if (o_axi_bvalid !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not asserted after post-reset transaction completion"); end
        if (o_axi_bresp !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not OK after post-reset transaction, got %b", o_axi_bresp); end

        $display("RESET RELEASE scenario passed");

        // ============================================
        // ALL TESTS PASSED
        // ============================================
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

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

    // AXI Write Data Channel
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_STRB_WIDTH-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone Interface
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
    task automatic apply_reset;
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

    // Task: Drive write data for a single-beat transaction
    task automatic drive_single_write_data(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb
    );
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;

        // Wait for handshake
        @(posedge clk);
        while (!(wvalid && wready)) begin
            @(posedge clk);
        end

        wvalid <= 1'b0;
        wlast  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Drain one Wishbone transaction
    task automatic drain_one_wb_transaction;
        // Wait for wb_cyc and wb_stb to be asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
        end
        // Assert ack for one cycle
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Wait for transaction to complete
        @(posedge clk);
    endtask

    // Task: Drain all pending Wishbone transactions
    task automatic drain_all_wb_transactions;
        integer count;
        count = 0;
        // Drain up to FIFO_DEPTH transactions
        while (count < FIFO_DEPTH) begin
            // Check if there is an active Wishbone transaction
            if (wb_cyc && wb_stb) begin
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
                count = count + 1;
            end else begin
                // No active transaction, check if we should exit
                @(posedge clk);
                if (!wb_cyc) begin
                    // No more transactions pending, exit loop
                    count = FIFO_DEPTH;
                end
            end
            @(posedge clk);
        end
    endtask

    // Task: Check that awready is low (backpressure)
    task automatic check_awready_low;
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low, got %b", awready); end
        end
    endtask

    // Task: Check that awready is high (ready to accept)
    task automatic check_awready_high;
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high, got %b", awready); end
        end
    endtask

    // Task: Send a complete single-beat AXI write transaction (AW + W)
    task automatic send_single_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data
    );
        // Fork to handle AW and W in parallel (they can happen in any order)
        fork
            begin
                drive_aw_handshake(id, addr, 8'h00, 2'b01, 1'b1);
            end
            begin
                drive_single_write_data(data, {C_AXI_STRB_WIDTH{1'b1}});
            end
        join
    endtask

    // Task: Drive a burst of write data beats
    task automatic drive_write_burst(
        input [7:0] num_beats,
        input [C_AXI_DATA_WIDTH-1:0] base_data
    );
        integer i;
        for (i = 0; i < num_beats; i++) begin
            wdata  <= base_data + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            if (i == (num_beats - 1))
                wlast <= 1'b1;
            else
                wlast <= 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
    endtask

    // Task: Drain multiple Wishbone transactions
    task automatic drain_wb_transactions(
        input [7:0] num_beats
    );
        integer i;
        for (i = 0; i < num_beats; i++) begin
            drain_one_wb_transaction();
        end
    endtask

    // Main test sequence
    initial begin
        // Local variables
        integer i;
        reg [C_AXI_ID_WIDTH-1:0] id_val;

        clk = 1'b0;
        apply_reset();

        // Enable Wishbone acknowledgment and AXI response ready
        bready <= 1'b1;

        // ------------------------------------------------------------
        // Test 1: aw_handshake - Basic handshake with awvalid/awready
        // ------------------------------------------------------------
        $display("Test 1: aw_handshake");
        // After reset, FIFO should be empty, awready should be high
        check_awready_high();

        // Send a complete single-beat write transaction
        send_single_write(6'h01, 28'h0001000, 32'hDEADBEEF);
        // Drain the Wishbone transaction
        drain_one_wb_transaction();
        // After transaction completes, awready should still be high
        check_awready_high();

        // ------------------------------------------------------------
        // Test 2: aw_burst_len_zero - Burst length zero
        // ------------------------------------------------------------
        $display("Test 2: aw_burst_len_zero");
        // Specification: burst length zero means single transfer, filling flag not set
        // Send a transaction with burst length zero
        drive_aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01, 1'b1);
        // Provide the single write data beat
        drive_single_write_data(32'hCAFEBABE, {C_AXI_STRB_WIDTH{1'b1}});
        // Drain Wishbone
        drain_one_wb_transaction();
        check_awready_high();

        // ------------------------------------------------------------
        // Test 3: aw_burst_len_nonzero - Burst length non-zero
        // ------------------------------------------------------------
        $display("Test 3: aw_burst_len_nonzero");
        // Specification: filling flag set if burst length non-zero
        // Send address with burst length 3 (4 beats total)
        drive_aw_handshake(6'h03, 28'h0003000, 8'h03, 2'b01, 1'b1);
        // Provide 4 write data beats
        drive_write_burst(8'd4, 32'hA0000000);
        // Drain all Wishbone transactions (4 beats)
        drain_wb_transactions(8'd4);
        check_awready_high();

        // Send another non-zero burst
        drive_aw_handshake(6'h04, 28'h0004000, 8'h07, 2'b01, 1'b1);
        // Provide 8 write data beats
        drive_write_burst(8'd8, 32'hB0000000);
        // Drain all Wishbone transactions (8 beats)
        drain_wb_transactions(8'd8);
        check_awready_high();

        // ------------------------------------------------------------
        // Test 4: aw_fifo_not_full - FIFO accepts multiple addresses
        // ------------------------------------------------------------
        $display("Test 4: aw_fifo_not_full");
        // Send multiple single-beat transactions to fill the FIFO partially
        // and verify it doesn't overflow. We'll send 12 transactions,
        // draining them as we go to keep the FIFO from filling completely.
        for (i = 0; i < 12; i++) begin
            id_val = 6'h10 + i[5:0];
            send_single_write(id_val, 28'h10000 + (i * 28'h100), 32'hC0000000 + i);
            // Drain after each to keep FIFO from filling
            drain_one_wb_transaction();
        end
        check_awready_high();
        $display("Successfully processed %0d single-beat writes through FIFO", 12);

        // ------------------------------------------------------------
        // Test 5: aw_backpressure - FIFO full causes backpressure
        // ------------------------------------------------------------
        $display("Test 5: aw_backpressure");
        // Strategy: Fill the FIFO by sending addresses without providing
        // write data, so the entries remain in the FIFO.
        // The FIFO depth is 16. We'll send 16 addresses to fill it.
        for (i = 0; i < FIFO_DEPTH; i++) begin
            id_val = 6'h20 + i[5:0];
            drive_aw_handshake(id_val, 28'h20000 + (i * 28'h100), 8'h00, 2'b01, 1'b1);
        end

        // Now FIFO should be full, awready should be low
        // Assert awvalid and check awready is low
        awid    <= 6'h30;
        awaddr  <= 28'h30000;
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
        // Provide write data for all 16 pending transactions and drain Wishbone
        for (i = 0; i < FIFO_DEPTH; i++) begin
            drive_single_write_data(32'hD0000000 + i, {C_AXI_STRB_WIDTH{1'b1}});
            drain_one_wb_transaction();
        end

        // Now awready should be high again
        repeat(5) @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high after FIFO drain, got %b", awready); end
        end

        // Verify we can do another handshake
        send_single_write(6'h40, 28'h40000, 32'hEEEEEEEE);
        drain_one_wb_transaction();
        check_awready_high();

        // ------------------------------------------------------------
        // Test 7: Multiple back-to-back handshakes with different burst types
        // ------------------------------------------------------------
        $display("Test 7: Back-to-back handshakes with different burst types");
        // INCR burst (2'b01)
        drive_aw_handshake(6'h50, 28'h50000, 8'h04, 2'b01, 1'b1);
        drive_write_burst(8'd5, 32'hF0000000);
        drain_wb_transactions(8'd5);

        // WRAP burst (2'b10)
        drive_aw_handshake(6'h51, 28'h51000, 8'h03, 2'b10, 1'b1);
        drive_write_burst(8'd4, 32'hF1000000);
        drain_wb_transactions(8'd4);

        // FIXED burst (2'b00)
        drive_aw_handshake(6'h52, 28'h52000, 8'h02, 2'b00, 1'b1);
        drive_write_burst(8'd3, 32'hF2000000);
        drain_wb_transactions(8'd3);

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
        #100000000;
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

    // Initialize all DUT inputs at time zero to avoid X propagation
    initial begin
        clk     = 1'b0;
        rst_n   = 1'b0;
        awvalid = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        wb_ack  = 1'b0;
        wb_stall = 1'b0;
        wb_err  = 1'b0;
        awid    = '0;
        awaddr  = '0;
        awlen   = '0;
        awsize  = '0;
        awburst = '0;
        awlock  = '0;
        awcache = '0;
        awprot  = '0;
        awqos   = '0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 1'b0;
    end

    // Task: apply reset
    task automatic apply_reset;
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
    task automatic complete_wb_transaction;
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
        reg [(AW-1):0] expected_wb_addr;
        expected_wb_addr = check_addr[AW-1:0];

        if (wb_addr !== expected_wb_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected 0x%0h, got 0x%0h",
                   expected_wb_addr, wb_addr); end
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

    // Task: wait for Wishbone transaction to start and check cyc/stb
    task automatic wait_wb_start_and_check;
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when FIFOs have entries"); end
        end
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when FIFOs have entries"); end
        end
    endtask

    // Task: consume AXI write response
    task automatic consume_axi_response;
        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Local variables for expected values
        reg [C_AXI_ADDR_WIDTH-1:0] exp_addr;
        reg [C_AXI_DATA_WIDTH-1:0] exp_data;
        reg [DATA_BYTES-1:0]       exp_sel;

        // Wait for initial clock edges and apply reset
        repeat(2) @(posedge clk);
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: wb_start_condition
        // Description: When both address and data FIFOs have entries,
        // the module must initiate a Wishbone write transaction.
        // Use an address with non-zero lower AW bits to verify
        // correct address propagation.
        // ------------------------------------------------------------
        $display("Test: wb_start_condition");
        exp_addr = 28'h0A00004;
        exp_data = 32'hDEADBEEF;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        check_wb_signals(exp_addr, exp_data, exp_sel);

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_cyc_asserted
        // Description: Verify that wb_cyc is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_cyc_asserted");
        exp_addr = 28'h0100008;
        exp_data = 32'hCAFEBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (!wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted"); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_stb_asserted
        // Description: Verify that wb_stb is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_stb_asserted");
        exp_addr = 28'h020000C;
        exp_data = 32'h12345678;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (!wb_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted"); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_addr_nonzero
        // Description: Verify that wb_addr reflects the non-zero
        // address provided in the AXI transaction. The DUT outputs
        // only AW=26 bits, so we use an address with non-zero lower
        // 26 bits.
        // ------------------------------------------------------------
        $display("Test: wb_addr_nonzero");
        exp_addr = 28'h0ABCDEF;
        exp_data = 32'h5555AAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (wb_addr === {AW{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr is zero when non-zero address was sent"); end
        end
        check_wb_signals(exp_addr, exp_data, exp_sel);

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_data_nonzero
        // Description: Verify that wb_data reflects the non-zero
        // data provided in the AXI transaction.
        // ------------------------------------------------------------
        $display("Test: wb_data_nonzero");
        exp_addr = 28'h0300010;
        exp_data = 32'hF00DBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (wb_data === {C_AXI_DATA_WIDTH{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data is zero when non-zero data was sent"); end
        end
        if (wb_data !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero mismatch. Expected 0x%0h, got 0x%0h",
                   exp_data, wb_data); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: wb_sel with partial strobes
        // ------------------------------------------------------------
        $display("Test: wb_sel_partial");
        exp_addr = 28'h0400014;
        exp_data = 32'h11223344;
        exp_sel  = 4'b0011;  // only lower two bytes valid
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (wb_sel !== exp_sel) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel partial mismatch. Expected 0x%0h, got 0x%0h",
                   exp_sel, wb_sel); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: wb_sel with non-contiguous strobes
        // ------------------------------------------------------------
        $display("Test: wb_sel_noncontiguous");
        exp_addr = 28'h0500018;
        exp_data = 32'hAABBCCDD;
        exp_sel  = 4'b1010;  // bytes 1 and 3 valid
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (wb_sel !== exp_sel) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel noncontiguous mismatch. Expected 0x%0h, got 0x%0h",
                   exp_sel, wb_sel); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: back-to-back transactions
        // ------------------------------------------------------------
        $display("Test: back_to_back_transactions");
        // First transaction
        exp_addr = 28'h050001C;
        exp_data = 32'hAAAAAAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();

        // Second transaction
        exp_addr = 28'h0600020;
        exp_data = 32'hBBBBBBBB;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: Wishbone stall during transaction start
        // ------------------------------------------------------------
        $display("Test: wb_stall_during_start");
        exp_addr = 28'h0700024;
        exp_data = 32'hCCCCCCCC;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for cyc and stb
        wait_wb_start_and_check();

        // Assert stall for a few cycles
        wb_stall <= 1'b1;
        repeat(3) @(posedge clk);
        wb_stall <= 1'b0;

        // Now acknowledge
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: Wishbone error during transaction
        // ------------------------------------------------------------
        $display("Test: wb_error_during_transaction");
        exp_addr = 28'h0800028;
        exp_data = 32'hDDDDDDDD;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();

        // Assert error
        wb_err <= 1'b1;
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: Maximum address within AW bits
        // ------------------------------------------------------------
        $display("Test: max_aw_address");
        exp_addr = 28'h3FFFFFF;  // All ones in lower 26 bits
        exp_data = 32'hFFFFFFFF;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        check_wb_signals(exp_addr, exp_data, exp_sel);

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: All byte strobes zero (should still start WB transaction)
        // ------------------------------------------------------------
        $display("Test: zero_strobes");
        exp_addr = 28'h090002C;
        exp_data = 32'hEEEEEEEE;
        exp_sel  = 4'h0;  // No bytes valid
        send_axi_write(exp_addr, exp_data, exp_sel);

        wait_wb_start_and_check();
        if (wb_sel !== 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel should be 0 for zero strobes. Got 0x%0h",
                   wb_sel); end
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        consume_axi_response();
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

    // Timeout constant
    localparam TIMEOUT_CYCLES = 1000;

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

    // -----------------------------------------------------------------------
    // Helper: wait with timeout
    // -----------------------------------------------------------------------
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge clk);
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Apply reset
    // -----------------------------------------------------------------------
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        wait_cycles(4);
        rst_n <= 1'b1;
        wait_cycles(2);
    endtask

    // -----------------------------------------------------------------------
    // Task: Send a single AXI write transaction (burst length = 0)
    //       Fixed race condition: drive signals, then wait one cycle before
    //       polling ready to avoid missing combinational assertions.
    // -----------------------------------------------------------------------
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        integer timeout;
        // Drive address channel
        axi_awvalid <= 1'b1;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;
        axi_awsize  <= 3'd2; // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awid    <= 6'h01;
        @(posedge clk);
        timeout = 0;
        while (!axi_awready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_awready"); end
            end
        end
        axi_awvalid <= 1'b0;

        // Drive data channel
        axi_wvalid <= 1'b1;
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        @(posedge clk);
        timeout = 0;
        while (!axi_wready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_wready"); end
            end
        end
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // -----------------------------------------------------------------------
    // Task: Wait for Wishbone cycle to start (wb_cyc and wb_stb asserted)
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task wait_wb_cycle_start();
        integer timeout;
        timeout = 0;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc && wb_stb"); end
            end
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Wait for Wishbone cycle to end (wb_cyc deasserted)
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task wait_wb_cycle_end();
        integer timeout;
        timeout = 0;
        while (wb_cyc) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc deassertion"); end
            end
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Consume AXI response
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task consume_axi_response();
        integer timeout;
        axi_bready <= 1'b1;
        timeout = 0;
        while (!axi_bvalid) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_bvalid"); end
            end
        end
        @(posedge clk);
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
    // Description: Assert wb_stall BEFORE the Wishbone transaction starts,
    //              then verify that stb remains asserted while stalled.
    //              Fixed: stall is applied before AXI write, but we must
    //              ensure the DUT can still accept the AXI write (stall
    //              only affects Wishbone side). Release stall after
    //              verifying stb holds, then complete transaction.
    // -----------------------------------------------------------------------
    task test_wb_stall_active();
        integer stall_cycles;
        $display("Running test_wb_stall_active...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF);

        // Wait for Wishbone cycle to start (wb_cyc && wb_stb)
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for several cycles
        for (stall_cycles = 0; stall_cycles < 3; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall"); end
            end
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
        integer stall_cycles;
        $display("Running test_wb_ack_after_strobe...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0600, 32'hDDDD_DDDD, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for a few cycles
        for (stall_cycles = 0; stall_cycles < 2; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall in ack_after_strobe test"); end
            end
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
    localparam TIMEOUT_CYCLES = 2000;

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

    // Task: Send a single AXI write transaction (address + data simultaneously)
    // Presents both address and data in the same cycle and holds until accepted.
    task send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        integer timeout;
        reg aw_done;
        reg w_done;
        aw_done = 1'b0;
        w_done  = 1'b0;

        // Drive address and data simultaneously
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

        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;

        timeout = 0;
        while (!aw_done || !w_done) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_awready or axi_wready"); end
            end
            if (axi_awready && axi_awvalid) begin
                axi_awvalid <= 1'b0;
                aw_done = 1'b1;
            end
            if (axi_wready && axi_wvalid) begin
                axi_wvalid <= 1'b0;
                w_done = 1'b1;
            end
        end
    endtask

    // Task: Wait for wb_stb to be asserted, with timeout
    task wait_wb_stb();
        integer timeout;
        timeout = 0;
        while (!wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_stb assertion"); end
            end
        end
    endtask

    // Task: Wait for wb_cyc and wb_stb to both deassert, with timeout
    task wait_wb_idle();
        integer timeout;
        timeout = 0;
        while (wb_cyc || wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_cyc/wb_stb deassertion"); end
            end
        end
    endtask

    // Task: Complete a Wishbone transaction with error
    // Waits for wb_stb, then asserts wb_err on the next posedge
    // (sampled by DUT), then waits for cycle termination.
    task wb_respond_with_error();
        wait_wb_stb();
        // Assert error at next posedge so DUT samples it with stb active
        @(posedge clk);
        wb_err <= 1'b1;
        @(posedge clk);
        // Wait for DUT to terminate the cycle
        wait_wb_idle();
        // Deassert error after cycle ends
        @(posedge clk);
        wb_err <= 1'b0;
    endtask

    // Task: Complete a Wishbone transaction normally (ack)
    // Waits for wb_stb, then asserts wb_ack on the next posedge,
    // then waits for cycle termination.
    task wb_respond_with_ack();
        wait_wb_stb();
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wait_wb_idle();
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for and check AXI response
    task check_axi_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        integer timeout;
        // Wait for bvalid with timeout
        timeout = 0;
        while (!axi_bvalid) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_bvalid"); end
            end
        end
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

    // Task: Wait for a specified number of cycles and check wb_cyc is NOT asserted
    task check_no_wb_cyc_for_cycles(input integer num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc asserted when it should be inactive (error state)"); end
            end
        end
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
        // Description: Assert wb_err while wb_cyc is active but during
        //              a stall condition (wb_stb may remain asserted).
        //              We create a stall, then assert error.
        // Expectation: DUT terminates cycle, records error, returns SLVERR.
        // ------------------------------------------------------------
        $display("Test: wb_err_during_cycle");
        fork
            begin
                send_axi_write(6'd2, 28'h2000, 32'hCAFEBABE, 4'hF);
            end
            begin
                // Wait for stb
                wait_wb_stb();
                // Assert stall to hold the transaction
                @(posedge clk);
                wb_stall <= 1'b1;
                @(posedge clk); // one full cycle with stall
                // Now assert error while stalled (cyc=1, stb=1, stall=1)
                wb_err <= 1'b1;
                @(posedge clk); // hold error for one full cycle
                // Wait for DUT to terminate
                wait_wb_idle();
                @(posedge clk);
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
                check_no_wb_cyc_for_cycles(20);
            end
        join
        // Now consume the first error response
        check_axi_response(6'd3, 2'b10);
        // After clearing error state, the second transaction should proceed
        // Complete it with ack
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

    // Timeout counter for wait loops
    integer timeout_cnt;

    // Task: apply reset and initialize all signals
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

    // Task: wait for Wishbone cycle to start and complete the handshake
    task automatic complete_wb_transaction(input inject_err);
        timeout_cnt = 0;
        // Wait for wb_cyc and wb_stb to be asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_cyc && wb_stb"); end
            end
        end

        // Wait one cycle after wb_cyc && wb_stb before asserting ack
        // to avoid race conditions with DUT sampling
        @(posedge clk);

        // Drive acknowledgment and error
        wb_ack   = 1'b1;
        wb_err   = inject_err;
        wb_stall = 1'b0;

        // Wait for wb_stb to deassert (end of cycle) or timeout
        timeout_cnt = 0;
        while (wb_stb) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_stb deassertion"); end
            end
        end

        // Deassert ack and err after wb_stb goes low
        wb_ack = 1'b0;
        wb_err = 1'b0;
    endtask

    // Task: drive a single AXI write transaction (address + data) and complete it on Wishbone side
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

        // Wait for awready with timeout
        timeout_cnt = 0;
        while (!awready) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for awready"); end
            end
        end
        awvalid = 1'b0;

        // Drive data
        wdata  = data;
        wstrb  = strb;
        wlast  = 1'b1;
        wvalid = 1'b1;

        // Wait for wready with timeout
        timeout_cnt = 0;
        while (!wready) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wready"); end
            end
        end
        wvalid = 1'b0;
        wlast  = 1'b0;

        // Complete the Wishbone transaction
        complete_wb_transaction(inject_wb_err);

        exp_id   = id;
        exp_resp = inject_wb_err ? 2'b10 : 2'b00; // SLVERR or OKAY
    endtask

    // Task: check B channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid"); end
            end
        end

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
    endtask

    // Test: b_handshake - basic handshake, bvalid asserted, bready completes it
    task automatic test_b_handshake();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_handshake");
        apply_reset();
        drive_single_write(6'h01, 28'h000_0000, 32'hDEAD_BEEF, 4'hF, 1'b0, exp_id, exp_resp);

        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: Timeout waiting for bvalid"); end
            end
        end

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

        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: Timeout waiting for bvalid"); end
            end
        end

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

        // bvalid should deassert after handshake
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

    // Timeout counter to prevent infinite hangs
    integer timeout_counter;
    localparam TIMEOUT_LIMIT = 10000;

    // Task: apply reset
    task automatic apply_reset();
        clk     = 0;
        rst_n   = 0;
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
        timeout_counter = 0;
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

    // Task: wait for aw handshake with timeout
    task automatic wait_aw_handshake();
        timeout_counter = 0;
        while (!(awvalid && awready)) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for aw handshake"); end
            end
        end
        deassert_aw();
    endtask

    // Task: wait for w handshake with timeout
    task automatic wait_w_handshake();
        timeout_counter = 0;
        while (!(wvalid && wready)) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for w handshake"); end
            end
        end
        deassert_w();
    endtask

    // Task: send a complete AXI write transaction (address + data with wlast)
    // Returns when both address and data are accepted (handshakes complete)
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb
    );
        // Drive address and data simultaneously
        drive_aw_beat(id, addr, len, size, burst);
        drive_w_beat(data, strb, 1'b1);

        // Wait for both handshakes
        wait_aw_handshake();
        wait_w_handshake();
    endtask

    // Task: send only an address beat and wait for handshake
    task automatic send_aw_only(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst
    );
        drive_aw_beat(id, addr, len, size, burst);
        wait_aw_handshake();
    endtask

    // Task: send only a data beat and wait for handshake
    task automatic send_w_only(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb,
        input                        last
    );
        drive_w_beat(data, strb, last);
        wait_w_handshake();
    endtask

    // Task: wait for a Wishbone transaction to appear and complete it
    task automatic complete_wb_transaction(
        input bit expect_err = 1'b0
    );
        timeout_counter = 0;
        // Wait until wb_cyc and wb_stb are asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for wb_cyc and wb_stb"); end
            end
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
        timeout_counter = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for bvalid"); end
            end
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
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after reset when FIFO empty"); end
        end
        // Drive one address beat and verify handshake
        drive_aw_beat(6'h01, 28'h000_0000, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted with space available"); end
        end
        wait_aw_handshake();
        @(posedge clk);
        $display("Test 1 PASSED");

        // ============================================================
        // Test 2: w_ready_when_space
        // Verify that wready is asserted when data FIFO has space
        // ============================================================
        $display("Test 2: w_ready_when_space");
        // Drive one data beat
        drive_w_beat(32'hA5A5A5A5, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted with data FIFO space available"); end
        end
        wait_w_handshake();
        @(posedge clk);
        $display("Test 2 PASSED");

        // Drain the pending transaction to empty FIFOs
        drain_wb_transactions(1);
        accept_b_response();

        // ============================================================
        // Test 3: aw_fifo_full
        // Fill the address FIFO until full, verify awready deasserts
        // Strategy: Send address beats without draining Wishbone.
        // We also need to send corresponding data beats to prevent
        // the data FIFO from blocking address acceptance.
        // ============================================================
        $display("Test 3: aw_fifo_full");

        // Send FIFO_DEPTH address beats, each with a corresponding data beat
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            @(posedge clk);
            drive_aw_beat(6'(i), 28'(i * 4), 8'h00, 3'b010, 2'b01);
            drive_w_beat(32'(i), 4'hF, 1'b1);
            // Wait for both handshakes
            wait_aw_handshake();
            wait_w_handshake();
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
        // FIFOs are already full from Test 3, so wready should be deasserted
        // ============================================================
        $display("Test 4: w_fifo_full");
        // Try one more data beat; wready should be deasserted
        @(posedge clk);
        drive_w_beat(32'hDEAD_BEEF, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full"); end
        end
        deassert_w();
        @(posedge clk);
        $display("Test 4 PASSED");

        // Drain all transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 5: Backpressure interaction - awready and wready
        // Verify that when one FIFO is full, the corresponding ready
        // is deasserted, but the other may still accept if space exists.
        // Strategy: Fill address FIFO partially by sending transactions
        // without draining, then check wready still works.
        // Then drain some address entries (via Wishbone) to create
        // space in address FIFO while data FIFO remains full.
        // ============================================================
        $display("Test 5: Backpressure interaction");

        // Fill half the FIFOs with complete transactions
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            send_axi_write(
                6'(i),
                28'(i * 4),
                8'h00,
                3'b010,
                2'b01,
                32'(i),
                4'hF
            );
        end

        // wready should still be asserted (data FIFO has space for more)
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space"); end
        end

        // Now fill the remaining half to make both FIFOs full
        for (int i = FIFO_DEPTH/2; i < FIFO_DEPTH; i++) begin
            send_axi_write(
                6'(i),
                28'(i * 4),
                8'h00,
                3'b010,
                2'b01,
                32'(i),
                4'hF
            );
        end

        // Both should be deasserted
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full"); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full"); end
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        complete_wb_transaction(1'b0);
        accept_b_response();

        // Now both awready and wready should be asserted (one slot free)
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after drain when space available"); end
        end
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after drain when space available"); end
        end

        $display("Test 5 PASSED");

        // Drain remaining transactions
        drain_wb_transactions(FIFO_DEPTH-1);
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 6: Verify awready/wready re-assert after complete drain
        // ============================================================
        $display("Test 6: Ready re-assert after complete drain");

        // Fill both FIFOs completely
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_axi_write(
                6'(i),
                28'(i * 4),
                8'h00,
                3'b010,
                2'b01,
                32'(i),
                4'hF
            );
        end

        // Verify both are deasserted
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when full"); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when full"); end
        end

        // Drain all transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // After complete drain, both should be asserted
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after complete drain"); end
        end
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after complete drain"); end
        end

        $display("Test 6 PASSED");

        // ============================================================
        // Test 7: Burst transaction - multiple data beats per address
        // Verify wready backpressure during burst when data FIFO fills
        // ============================================================
        $display("Test 7: Burst data FIFO backpressure");

        // Send a burst transaction with FIFO_DEPTH+2 data beats
        // Address FIFO has one entry, data FIFO will fill
        @(posedge clk);
        drive_aw_beat(6'h10, 28'h1000_0000, 8'(FIFO_DEPTH+1), 3'b010, 2'b01);
        @(posedge clk);
        wait_aw_handshake();

        // Send data beats until wready deasserts
        for (int i = 0; i < FIFO_DEPTH+2; i++) begin
            bit last_flag;
            last_flag = (i == FIFO_DEPTH+1) ? 1'b1 : 1'b0;
            @(posedge clk);
            drive_w_beat(32'(i * 4), 4'hF, last_flag);
            @(posedge clk);
            // After filling data FIFO, wready should be deasserted
            if (i >= FIFO_DEPTH) begin
                if (wready !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted during burst when data FIFO full"); end
                end
                // Deassert wvalid since it won't be accepted
                deassert_w();
                // Drain one Wishbone transaction to free space
                complete_wb_transaction(1'b0);
                accept_b_response();
                // Retry the data beat
                @(posedge clk);
                drive_w_beat(32'(i * 4), 4'hF, last_flag);
                @(posedge clk);
            end
            wait_w_handshake();
        end

        // Drain remaining Wishbone transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        $display("Test 7 PASSED");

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
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
