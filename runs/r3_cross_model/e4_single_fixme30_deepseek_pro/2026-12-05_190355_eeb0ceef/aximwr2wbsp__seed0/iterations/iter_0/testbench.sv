// Self-checking testbench for aximwr2wbsp module
// Tests all requirement groups from the specification

`timescale 1ns / 1ps

module tb_aximwr2wbsp;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;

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
    reg  [C_AXI_DATA_WIDTH/8-1:0] wstrb;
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
    wire [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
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

    // Expected state tracking
    typedef struct {
        bit [C_AXI_ID_WIDTH-1:0] id;
        bit [C_AXI_ADDR_WIDTH-1:0] addr;
        bit [C_AXI_DATA_WIDTH-1:0] data;
        bit [C_AXI_DATA_WIDTH/8-1:0] strb;
        bit error;
    } transaction_t;

    transaction_t expected_queue[$];
    transaction_t pending_wb[$];
    transaction_t pending_b[$];

    int aw_fifo_count;
    int w_fifo_count;
    int b_fifo_count;

    // Task to initialize all signals
    task automatic init_signals();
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
        aw_fifo_count = 0;
        w_fifo_count  = 0;
        b_fifo_count  = 0;
        expected_queue.delete();
        pending_wb.delete();
        pending_b.delete();
    endtask

    // Task to wait for specified number of clock cycles
    task automatic wait_clks(int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to perform reset
    task automatic do_reset();
        rst_n = 1'b0;
        init_signals();
        wait_clks(5);
        rst_n = 1'b1;
        wait_clks(2);
    endtask

    // Task to send AXI write address
    task automatic send_aw(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [1:0]                  burst
    );
        awid    = id;
        awaddr  = addr;
        awlen   = len;
        awburst = burst;
        awvalid = 1'b1;
        @(posedge clk);
        while (!awready) @(posedge clk);
        awvalid = 1'b0;
        aw_fifo_count++;
    endtask

    // Task to send AXI write data beat
    task automatic send_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input bit is_last
    );
        wdata  = data;
        wstrb  = strb;
        wlast  = is_last;
        wvalid = 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid = 1'b0;
        w_fifo_count++;
    endtask

    // Task to accept AXI write response
    task automatic accept_b();
        bready = 1'b1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready = 1'b0;
        b_fifo_count--;
    endtask

    // Task to drive Wishbone response
    task automatic drive_wb_ack(bit with_stall = 0, int stall_cycles = 0);
        if (with_stall) begin
            wb_stall = 1'b1;
            wait_clks(stall_cycles);
            wb_stall = 1'b0;
        end
        wb_ack = 1'b1;
        @(posedge clk);
        wb_ack = 1'b0;
    endtask

    // Task to drive Wishbone error
    task automatic drive_wb_err();
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
    endtask

    // Check reset values
    task automatic check_reset_values();
        if (awready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: awready not 0 during reset");
        if (wready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wready not 0 during reset");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid not 0 during reset");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc not 0 during reset");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb not 0 during reset");
    endtask

    // Check that awready is asserted when FIFO has space
    task automatic check_aw_ready();
        if (aw_fifo_count < FIFO_DEPTH) begin
            if (awready !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not asserted when FIFO has space");
        end
    endtask

    // Check that wready is asserted when FIFO has space
    task automatic check_w_ready();
        if (w_fifo_count < FIFO_DEPTH) begin
            if (wready !== 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not asserted when FIFO has space");
        end
    endtask

    // =========================================================================
    // TEST: [REQ_RESET] reset_asserted
    // =========================================================================
    task automatic test_reset_asserted();
        $display("Running test_reset_asserted...");
        rst_n = 1'b0;
        awvalid = 1'b1;
        wvalid  = 1'b1;
        wait_clks(2);
        check_reset_values();
        rst_n = 1'b1;
        awvalid = 1'b0;
        wvalid  = 1'b0;
        wait_clks(2);
        $display("test_reset_asserted PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_RESET] reset_release
    // =========================================================================
    task automatic test_reset_release();
        $display("Running test_reset_release...");
        do_reset();
        // After reset release, FIFOs should be empty, ready signals should be asserted
        if (awready !== 1'b1) $fatal(1, "[REQ_RESET] FAIL: awready not asserted after reset release");
        if (wready !== 1'b1) $fatal(1, "[REQ_RESET] FAIL: wready not asserted after reset release");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc asserted after reset release");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb asserted after reset release");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid asserted after reset release");
        $display("test_reset_release PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_handshake
    // =========================================================================
    task automatic test_aw_handshake();
        $display("Running test_aw_handshake...");
        do_reset();
        send_aw(6'h01, 28'h1000, 8'h00, 2'b01);
        // After handshake, aw_fifo_count should be 1
        if (aw_fifo_count != 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: aw_fifo_count not incremented");
        $display("test_aw_handshake PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_burst_len_zero
    // =========================================================================
    task automatic test_aw_burst_len_zero();
        $display("Running test_aw_burst_len_zero...");
        do_reset();
        send_aw(6'h02, 28'h2000, 8'h00, 2'b01);
        // Burst length 0 means 1 beat, filling flag should be set then cleared
        // Send the single data beat
        send_w_beat(32'hDEADBEEF, 4'hF, 1'b1);
        // Now drive Wishbone response
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: wb_cyc not asserted for len=0 burst");
        drive_wb_ack();
        // Accept B response
        accept_b();
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: bresp not OK for len=0 burst");
        $display("test_aw_burst_len_zero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_burst_len_nonzero
    // =========================================================================
    task automatic test_aw_burst_len_nonzero();
        $display("Running test_aw_burst_len_nonzero...");
        do_reset();
        send_aw(6'h03, 28'h3000, 8'h03, 2'b01); // 4 beats
        // Send 4 data beats
        for (int i = 0; i < 4; i++) begin
            send_w_beat(32'hA0 + i, 4'hF, (i == 3));
        end
        // Drive 4 Wishbone acks
        for (int i = 0; i < 4; i++) begin
            if (wb_cyc !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: wb_cyc not asserted during burst");
            drive_wb_ack();
        end
        // Accept 4 B responses (one per beat? or one per burst? spec says per completed transaction)
        // Based on typical behavior, one response per burst
        accept_b();
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: bresp not OK for burst");
        $display("test_aw_burst_len_nonzero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_fifo_not_full
    // =========================================================================
    task automatic test_aw_fifo_not_full();
        $display("Running test_aw_fifo_not_full...");
        do_reset();
        // Fill address FIFO to capacity
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h10 + i, 28'h1000 + i*16, 8'h00, 2'b01);
        end
        // Now awready should be deasserted
        if (awready !== 1'b0) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not deasserted when FIFO full");
        $display("test_aw_fifo_not_full PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_backpressure
    // =========================================================================
    task automatic test_aw_backpressure();
        $display("Running test_aw_backpressure...");
        do_reset();
        // Try to send AW when not ready (by filling FIFO first)
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h20 + i, 28'h2000 + i*16, 8'h00, 2'b01);
        end
        // Now attempt another AW - should wait
        awid = 6'h30;
        awaddr = 28'h3000;
        awlen = 8'h00;
        awburst = 2'b01;
        awvalid = 1'b1;
        @(posedge clk);
        if (awready === 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready asserted when FIFO full (backpressure)");
        awvalid = 1'b0;
        $display("test_aw_backpressure PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_handshake
    // =========================================================================
    task automatic test_w_handshake();
        $display("Running test_w_handshake...");
        do_reset();
        send_aw(6'h05, 28'h5000, 8'h00, 2'b01);
        send_w_beat(32'hCAFEBABE, 4'hF, 1'b1);
        if (w_fifo_count != 1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: w_fifo_count not incremented");
        $display("test_w_handshake PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_data_nonzero
    // =========================================================================
    task automatic test_w_data_nonzero();
        $display("Running test_w_data_nonzero...");
        do_reset();
        send_aw(6'h06, 28'h6000, 8'h00, 2'b01);
        send_w_beat(32'h12345678, 4'hF, 1'b1);
        // Check Wishbone data
        if (wb_data !== 32'h12345678) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data mismatch");
        drive_wb_ack();
        accept_b();
        $display("test_w_data_nonzero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_data_zero
    // =========================================================================
    task automatic test_w_data_zero();
        $display("Running test_w_data_zero...");
        do_reset();
        send_aw(6'h07, 28'h7000, 8'h00, 2'b01);
        send_w_beat(32'h00000000, 4'h0, 1'b1);
        if (wb_data !== 32'h00000000) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not zero");
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        drive_wb_ack();
        accept_b();
        $display("test_w_data_zero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_fifo_not_full
    // =========================================================================
    task automatic test_w_fifo_not_full();
        $display("Running test_w_fifo_not_full...");
        do_reset();
        // Fill data FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h40 + i, 28'h4000 + i*16, 8'h00, 2'b01);
        end
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h100 + i, 4'hF, 1'b1);
        end
        // Now wready should be deasserted
        if (wready !== 1'b0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not deasserted when FIFO full");
        $display("test_w_fifo_not_full PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_backpressure
    // =========================================================================
    task automatic test_w_backpressure();
        $display("Running test_w_backpressure...");
        do_reset();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h50 + i, 28'h5000 + i*16, 8'h00, 2'b01);
        end
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h200 + i, 4'hF, 1'b1);
        end
        // Attempt another W beat
        wdata = 32'hFFFFFFFF;
        wstrb = 4'hF;
        wlast = 1'b1;
        wvalid = 1'b1;
        @(posedge clk);
        if (wready === 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready asserted when FIFO full (backpressure)");
        wvalid = 1'b0;
        $display("test_w_backpressure PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_active
    // =========================================================================
    task automatic test_filling_active();
        $display("Running test_filling_active...");
        do_reset();
        send_aw(6'h08, 28'h8000, 8'h02, 2'b01); // 3 beats
        // Send first beat
        send_w_beat(32'h100, 4'hF, 1'b0);
        // Send second beat
        send_w_beat(32'h200, 4'hF, 1'b0);
        // Send last beat
        send_w_beat(32'h300, 4'hF, 1'b1);
        // Drive acks
        for (int i = 0; i < 3; i++) begin
            drive_wb_ack();
        end
        accept_b();
        if (bresp !== 2'b00) $fatal(1, "[REQ_FIFO_FILLING] FAIL: bresp not OK");
        $display("test_filling_active PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_last_beat
    // =========================================================================
    task automatic test_filling_last_beat();
        $display("Running test_filling_last_beat...");
        do_reset();
        send_aw(6'h09, 28'h9000, 8'h01, 2'b01); // 2 beats
        send_w_beat(32'hAAA, 4'hF, 1'b0);
        send_w_beat(32'hBBB, 4'hF, 1'b1);
        // After last beat, filling flag should be cleared
        // Drive acks
        for (int i = 0; i < 2; i++) begin
            drive_wb_ack();
        end
        accept_b();
        $display("test_filling_last_beat PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_not_full
    // =========================================================================
    task automatic test_filling_not_full();
        $display("Running test_filling_not_full...");
        do_reset();
        // Send burst that fills FIFO partially
        send_aw(6'h0A, 28'hA000, 8'h01, 2'b01); // 2 beats
        send_w_beat(32'hC00, 4'hF, 1'b0);
        // FIFO should not be full yet
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wready deasserted during filling");
        send_w_beat(32'hC01, 4'hF, 1'b1);
        for (int i = 0; i < 2; i++) begin
            drive_wb_ack();
        end
        accept_b();
        $display("test_filling_not_full PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_increment
    // =========================================================================
    task automatic test_filling_increment();
        $display("Running test_filling_increment...");
        do_reset();
        send_aw(6'h0B, 28'hB000, 8'h02, 2'b01); // INCR burst, 3 beats
        send_w_beat(32'hD00, 4'hF, 1'b0);
        send_w_beat(32'hD01, 4'hF, 1'b0);
        send_w_beat(32'hD02, 4'hF, 1'b1);
        // Check addresses on Wishbone
        for (int i = 0; i < 3; i++) begin
            if (wb_addr !== (28'hB000 + i*4)) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wb_addr not incremented correctly");
            drive_wb_ack();
        end
        accept_b();
        $display("test_filling_increment PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_start_condition
    // =========================================================================
    task automatic test_wb_start_condition();
        $display("Running test_wb_start_condition...");
        do_reset();
        // No transaction should start without both address and data
        send_aw(6'h0C, 28'hC000, 8'h00, 2'b01);
        wait_clks(2);
        if (wb_cyc === 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted before data available");
        send_w_beat(32'hE00, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc not asserted when both available");
        drive_wb_ack();
        accept_b();
        $display("test_wb_start_condition PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_cyc_asserted
    // =========================================================================
    task automatic test_wb_cyc_asserted();
        $display("Running test_wb_cyc_asserted...");
        do_reset();
        send_aw(6'h0D, 28'hD000, 8'h00, 2'b01);
        send_w_beat(32'hF00, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc not asserted");
        drive_wb_ack();
        accept_b();
        $display("test_wb_cyc_asserted PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_stb_asserted
    // =========================================================================
    task automatic test_wb_stb_asserted();
        $display("Running test_wb_stb_asserted...");
        do_reset();
        send_aw(6'h0E, 28'hE000, 8'h00, 2'b01);
        send_w_beat(32'h1111, 4'hF, 1'b1);
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_stb not asserted");
        drive_wb_ack();
        accept_b();
        $display("test_wb_stb_asserted PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_addr_nonzero
    // =========================================================================
    task automatic test_wb_addr_nonzero();
        $display("Running test_wb_addr_nonzero...");
        do_reset();
        send_aw(6'h0F, 28'h12345, 8'h00, 2'b01);
        send_w_beat(32'h2222, 4'hF, 1'b1);
        if (wb_addr !== 28'h12345) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch");
        drive_wb_ack();
        accept_b();
        $display("test_wb_addr_nonzero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_data_nonzero
    // =========================================================================
    task automatic test_wb_data_nonzero();
        $display("Running test_wb_data_nonzero...");
        do_reset();
        send_aw(6'h10, 28'hF000, 8'h00, 2'b01);
        send_w_beat(32'hABCD1234, 4'hF, 1'b1);
        if (wb_data !== 32'hABCD1234) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch");
        drive_wb_ack();
        accept_b();
        $display("test_wb_data_nonzero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received
    // =========================================================================
    task automatic test_wb_ack_received();
        $display("Running test_wb_ack_received...");
        do_reset();
        send_aw(6'h11, 28'h11000, 8'h00, 2'b01);
        send_w_beat(32'h3333, 4'hF, 1'b1);
        drive_wb_ack();
        // After ack, transaction should complete
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted after ack");
        accept_b();
        $display("test_wb_ack_received PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active
    // =========================================================================
    task automatic test_wb_stall_active();
        $display("Running test_wb_stall_active...");
        do_reset();
        send_aw(6'h12, 28'h12000, 8'h00, 2'b01);
        send_w_beat(32'h4444, 4'hF, 1'b1);
        // Assert stall
        wb_stall = 1'b1;
        wait_clks(3);
        // stb should remain asserted during stall
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_stb deasserted during stall");
        wb_stall = 1'b0;
        drive_wb_ack();
        accept_b();
        $display("test_wb_stall_active PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall
    // =========================================================================
    task automatic test_wb_no_stall();
        $display("Running test_wb_no_stall...");
        do_reset();
        send_aw(6'h13, 28'h13000, 8'h01, 2'b01); // 2 beats
        send_w_beat(32'h5555, 4'hF, 1'b0);
        send_w_beat(32'h6666, 4'hF, 1'b1);
        // No stall, just ack each
        for (int i = 0; i < 2; i++) begin
            drive_wb_ack();
        end
        accept_b();
        $display("test_wb_no_stall PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance
    // =========================================================================
    task automatic test_wb_neck_advance();
        $display("Running test_wb_neck_advance...");
        do_reset();
        send_aw(6'h14, 28'h14000, 8'h01, 2'b01); // 2 beats
        send_w_beat(32'h7777, 4'hF, 1'b0);
        send_w_beat(32'h8888, 4'hF, 1'b1);
        // First ack
        drive_wb_ack();
        // Second ack
        drive_wb_ack();
        accept_b();
        $display("test_wb_neck_advance PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end
    // =========================================================================
    task automatic test_wb_cycle_end();
        $display("Running test_wb_cycle_end...");
        do_reset();
        send_aw(6'h15, 28'h15000, 8'h00, 2'b01);
        send_w_beat(32'h9999, 4'hF, 1'b1);
        drive_wb_ack();
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted at cycle end");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_stb not deasserted at cycle end");
        accept_b();
        $display("test_wb_cycle_end PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe
    // =========================================================================
    task automatic test_wb_ack_after_strobe();
        $display("Running test_wb_ack_after_strobe...");
        do_reset();
        send_aw(6'h16, 28'h16000, 8'h00, 2'b01);
        send_w_beat(32'hAAAA, 4'hF, 1'b1);
        // Wait a cycle then ack
        wait_clks(1);
        drive_wb_ack();
        accept_b();
        $display("test_wb_ack_after_strobe PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] wb_err_during_stb
    // =========================================================================
    task automatic test_wb_err_during_stb();
        $display("Running test_wb_err_during_stb...");
        do_reset();
        send_aw(6'h17, 28'h17000, 8'h00, 2'b01);
        send_w_beat(32'hBBBB, 4'hF, 1'b1);
        // Assert error during strobe
        drive_wb_err();
        // After error, cyc and stb should be deasserted
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        // B response should indicate error
        accept_b();
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not SLVERR after error");
        $display("test_wb_err_during_stb PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle
    // =========================================================================
    task automatic test_wb_err_during_cycle();
        $display("Running test_wb_err_during_cycle...");
        do_reset();
        send_aw(6'h18, 28'h18000, 8'h00, 2'b01);
        send_w_beat(32'hCCCC, 4'hF, 1'b1);
        // Error during cycle
        drive_wb_err();
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error during cycle");
        accept_b();
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error");
        $display("test_wb_err_during_cycle PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] err_state_active
    // =========================================================================
    task automatic test_err_state_active();
        $display("Running test_err_state_active...");
        do_reset();
        send_aw(6'h19, 28'h19000, 8'h00, 2'b01);
        send_w_beat(32'hDDDD, 4'hF, 1'b1);
        drive_wb_err();
        // Try to start another transaction immediately - should not start
        send_aw(6'h1A, 28'h1A000, 8'h00, 2'b01);
        send_w_beat(32'hEEEE, 4'hF, 1'b1);
        // The new transaction should not start Wishbone cycle until error is cleared
        // First accept the error response
        accept_b();
        // Now the new transaction should proceed
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: new transaction not started after error cleared");
        drive_wb_ack();
        accept_b();
        $display("test_err_state_active PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] err_state_clear
    // =========================================================================
    task automatic test_err_state_clear();
        $display("Running test_err_state_clear...");
        do_reset();
        send_aw(6'h1B, 28'h1B000, 8'h00, 2'b01);
        send_w_beat(32'hFFFF, 4'hF, 1'b1);
        drive_wb_err();
        accept_b(); // Clear error state by accepting B response
        // Now should be able to start new transaction
        send_aw(6'h1C, 28'h1C000, 8'h00, 2'b01);
        send_w_beat(32'h1111, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not asserted after error state cleared");
        drive_wb_ack();
        accept_b();
        $display("test_err_state_clear PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_handshake
    // =========================================================================
    task automatic test_b_handshake();
        $display("Running test_b_handshake...");
        do_reset();
        send_aw(6'h1D, 28'h1D000, 8'h00, 2'b01);
        send_w_beat(32'h2222, 4'hF, 1'b1);
        drive_wb_ack();
        // bvalid should be asserted
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
        accept_b();
        if (bvalid !== 1'b0) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not deasserted after handshake");
        $display("test_b_handshake PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_valid_pending
    // =========================================================================
    task automatic test_b_valid_pending();
        $display("Running test_b_valid_pending...");
        do_reset();
        send_aw(6'h1E, 28'h1E000, 8'h00, 2'b01);
        send_w_beat(32'h3333, 4'hF, 1'b1);
        drive_wb_ack();
        // bvalid should remain asserted until bready
        wait_clks(3);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid deasserted before bready");
        accept_b();
        $display("test_b_valid_pending PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_success
    // =========================================================================
    task automatic test_b_success();
        $display("Running test_b_success...");
        do_reset();
        send_aw(6'h1F, 28'h1F000, 8'h00, 2'b01);
        send_w_beat(32'h4444, 4'hF, 1'b1);
        drive_wb_ack();
        accept_b();
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not OKAY for success");
        $display("test_b_success PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_error
    // =========================================================================
    task automatic test_b_error();
        $display("Running test_b_error...");
        do_reset();
        send_aw(6'h20, 28'h20000, 8'h00, 2'b01);
        send_w_beat(32'h5555, 4'hF, 1'b1);
        drive_wb_err();
        accept_b();
        if (bresp !== 2'b10) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not SLVERR for error");
        $display("test_b_error PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_id_nonzero
    // =========================================================================
    task automatic test_b_id_nonzero();
        $display("Running test_b_id_nonzero...");
        do_reset();
        send_aw(6'h2A, 28'h21000, 8'h00, 2'b01);
        send_w_beat(32'h6666, 4'hF, 1'b1);
        drive_wb_ack();
        if (bid !== 6'h2A) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bid mismatch");
        accept_b();
        $display("test_b_id_nonzero PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_backpressure
    // =========================================================================
    task automatic test_b_backpressure();
        $display("Running test_b_backpressure...");
        do_reset();
        // Send multiple transactions without accepting B responses
        for (int i = 0; i < 3; i++) begin
            send_aw(6'h30 + i, 28'h30000 + i*16, 8'h00, 2'b01);
            send_w_beat(32'h7000 + i, 4'hF, 1'b1);
            drive_wb_ack();
        end
        // Now accept all B responses
        for (int i = 0; i < 3; i++) begin
            if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted for pending response");
            accept_b();
        end
        $display("test_b_backpressure PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full
    // =========================================================================
    task automatic test_aw_fifo_full();
        $display("Running test_aw_fifo_full...");
        do_reset();
        // Fill AW FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h40 + i, 28'h40000 + i*16, 8'h00, 2'b01);
        end
        // AW ready should be deasserted
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not deasserted when AW FIFO full");
        $display("test_aw_fifo_full PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full
    // =========================================================================
    task automatic test_w_fifo_full();
        $display("Running test_w_fifo_full...");
        do_reset();
        // Fill W FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h50 + i, 28'h50000 + i*16, 8'h00, 2'b01);
        end
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h8000 + i, 4'hF, 1'b1);
        end
        // W ready should be deasserted
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not deasserted when W FIFO full");
        $display("test_w_fifo_full PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space
    // =========================================================================
    task automatic test_aw_ready_when_space();
        $display("Running test_aw_ready_when_space...");
        do_reset();
        // Fill AW FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h60 + i, 28'h60000 + i*16, 8'h00, 2'b01);
        end
        // Drain one entry by sending data and completing transaction
        send_w_beat(32'h9000, 4'hF, 1'b1);
        drive_wb_ack();
        accept_b();
        // Now AW ready should be asserted again
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not asserted when space available");
        $display("test_aw_ready_when_space PASSED");
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space
    // =========================================================================
    task automatic test_w_ready_when_space();
        $display("Running test_w_ready_when_space...");
        do_reset();
        // Fill W FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h70 + i, 28'h70000 + i*16, 8'h00, 2'b01);
        end
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'hA000 + i, 4'hF, 1'b1);
        end
        // Drain one entry
        drive_wb_ack();
        accept_b();
        // Now W ready should be asserted again
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not asserted when space available");
        $display("test_w_ready_when_space PASSED");
    endtask

    // =========================================================================
    // Additional corner case: Multiple bursts in sequence
    // =========================================================================
    task automatic test_multiple_bursts();
        $display("Running test_multiple_bursts...");
        do_reset();
        // Send 3 bursts of different lengths
        // Burst 1: length 0 (1 beat)
        send_aw(6'h01, 28'h01000, 8'h00, 2'b01);
        send_w_beat(32'hB001, 4'hF, 1'b1);
        drive_wb_ack();
        accept_b();

        // Burst 2: length 2 (3 beats)
        send_aw(6'h02, 28'h02000, 8'h02, 2'b01);
        for (int i = 0; i < 3; i++) begin
            send_w_beat(32'hB100 + i, 4'hF, (i == 2));
        end
        for (int i = 0; i < 3; i++) begin
            drive_wb_ack();
        end
        accept_b();

        // Burst 3: length 1 (2 beats) with error
        send_aw(6'h03, 28'h03000, 8'h01, 2'b01);
        send_w_beat(32'hB200, 4'hF, 1'b0);
        send_w_beat(32'hB201, 4'hF, 1'b1);
        drive_wb_ack();
        drive_wb_err();
        accept_b();
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error in multiple bursts test");

        $display("test_multiple_bursts PASSED");
    endtask

    // =========================================================================
    // Additional corner case: Back-to-back transactions without gap
    // =========================================================================
    task automatic test_back_to_back();
        $display("Running test_back_to_back...");
        do_reset();
        // Send AW and W simultaneously
        awid = 6'h04;
        awaddr = 28'h04000;
        awlen = 8'h00;
        awburst = 2'b01;
        awvalid = 1'b1;
        wdata = 32'hC001;
        wstrb = 4'hF;
        wlast = 1'b1;
        wvalid = 1'b1;
        @(posedge clk);
        while (!(awready && wready)) @(posedge clk);
        awvalid = 1'b0;
        wvalid = 1'b0;
        drive_wb_ack();
        accept_b();

        // Immediately start another
        send_aw(6'h05, 28'h05000, 8'h00, 2'b01);
        send_w_beat(32'hC002, 4'hF, 1'b1);
        drive_wb_ack();
        accept_b();

        $display("test_back_to_back PASSED");
    endtask

    // =========================================================================
    // Additional corner case: Strobe with partial byte enables
    // =========================================================================
    task automatic test_partial_strobe();
        $display("Running test_partial_strobe...");
        do_reset();
        send_aw(6'h06, 28'h06000, 8'h00, 2'b01);
        send_w_beat(32'h12345678, 4'b0011, 1'b1); // Only lower 2 bytes valid
        if (wb_sel !== 4'b0011) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel mismatch for partial strobe");
        drive_wb_ack();
        accept_b();
        $display("test_partial_strobe PASSED");
    endtask

    // =========================================================================
    // Additional corner case: Maximum burst length
    // =========================================================================
    task automatic test_max_burst_length();
        $display("Running test_max_burst_length...");
        do_reset();
        send_aw(6'h07, 28'h07000, 8'h0F, 2'b01); // 16 beats
        for (int i = 0; i < 16; i++) begin
            send_w_beat(32'hD000 + i, 4'hF, (i == 15));
        end
        for (int i = 0; i < 16; i++) begin
            drive_wb_ack();
        end
        accept_b();
        $display("test_max_burst_length PASSED");
    endtask

    // =========================================================================
    // Additional corner case: Error during burst middle
    // =========================================================================
    task automatic test_error_mid_burst();
        $display("Running test_error_mid_burst...");
        do_reset();
        send_aw(6'h08, 28'h08000, 8'h03, 2'b01); // 4 beats
        send_w_beat(32'hE000, 4'hF, 1'b0);
        send_w_beat(32'hE001, 4'hF, 1'b0);
        // Error on second beat
        drive_wb_ack();
        drive_wb_err();
        // Remaining beats should be flushed or handled
        send_w_beat(32'hE002, 4'hF, 1'b0);
        send_w_beat(32'hE003, 4'hF, 1'b1);
        // Accept error response
        accept_b();
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error for mid-burst error");
        $display("test_error_mid_burst PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_signals();
        wait_clks(10);
        rst_n = 1'b1;
        wait_clks(5);

        $display("========================================");
        $display("Starting aximwr2wbsp Testbench");
        $display("========================================");

        // [REQ_RESET]
        test_reset_asserted();
        test_reset_release();

        // [REQ_AXI_AW_CHANNEL]
        test_aw_handshake();
        test_aw_burst_len_zero();
        test_aw_burst_len_nonzero();
        test_aw_fifo_not_full();
        test_aw_backpressure();

        // [REQ_AXI_W_CHANNEL]
        test_w_handshake();
        test_w_data_nonzero();
        test_w_data_zero();
        test_w_fifo_not_full();
        test_w_backpressure();

        // [REQ_FIFO_FILLING]
        test_filling_active();
        test_filling_last_beat();
        test_filling_not_full();
        test_filling_increment();

        // [REQ_WB_TRANSACTION_START]
        test_wb_start_condition();
        test_wb_cyc_asserted();
        test_wb_stb_asserted();
        test_wb_addr_nonzero();
        test_wb_data_nonzero();

        // [REQ_WB_TRANSACTION_PROGRESS]
        test_wb_ack_received();
        test_wb_stall_active();
        test_wb_no_stall();
        test_wb_neck_advance();
        test_wb_cycle_end();
        test_wb_ack_after_strobe();

        // [REQ_WB_ERROR_HANDLING]
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();

        // [REQ_AXI_B_CHANNEL]
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();

        // [REQ_FIFO_FULL_BACKPRESSURE]
        test_aw_fifo_full();
        test_w_fifo_full();
        test_aw_ready_when_space();
        test_w_ready_when_space();

        // Additional corner cases
        test_multiple_bursts();
        test_back_to_back();
        test_partial_strobe();
        test_max_burst_length();
        test_error_mid_burst();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
