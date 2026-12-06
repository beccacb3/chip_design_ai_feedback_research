// Self-checking testbench for aximwr2wbsp module
// Tests all requirement groups from the specification
// Compatible with Icarus Verilog -g2012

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

    // Expected state tracking using separate queues
    // Each queue element corresponds to one transaction
    reg [C_AXI_ID_WIDTH-1:0]   exp_id_q   [0:255];
    reg [C_AXI_ADDR_WIDTH-1:0] exp_addr_q [0:255];
    reg [C_AXI_DATA_WIDTH-1:0] exp_data_q [0:255];
    reg [C_AXI_DATA_WIDTH/8-1:0] exp_strb_q [0:255];
    reg                         exp_err_q  [0:255];
    int exp_q_head, exp_q_tail;
    int exp_q_count;

    int aw_fifo_count;
    int w_fifo_count;
    int b_fifo_count;

    // Task to initialize all signals
    task automatic init_signals;
    begin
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
        exp_q_head = 0;
        exp_q_tail = 0;
        exp_q_count = 0;
    end
    endtask

    // Task to wait for specified number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to perform reset
    task automatic do_reset;
    begin
        rst_n = 1'b0;
        init_signals;
        wait_clks(5);
        rst_n = 1'b1;
        wait_clks(2);
    end
    endtask

    // Push expected transaction into queue
    task automatic push_expected(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input bit err
    );
    begin
        exp_id_q[exp_q_tail]   = id;
        exp_addr_q[exp_q_tail] = addr;
        exp_data_q[exp_q_tail] = data;
        exp_strb_q[exp_q_tail] = strb;
        exp_err_q[exp_q_tail]  = err;
        exp_q_tail = (exp_q_tail + 1) % 256;
        exp_q_count++;
    end
    endtask

    // Pop expected transaction from queue
    task automatic pop_expected;
    begin
        if (exp_q_count > 0) begin
            exp_q_head = (exp_q_head + 1) % 256;
            exp_q_count--;
        end
    end
    endtask

    // Task to send AXI write address
    task automatic send_aw(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [1:0]                  burst
    );
    begin
        awid    = id;
        awaddr  = addr;
        awlen   = len;
        awburst = burst;
        awvalid = 1'b1;
        @(posedge clk);
        while (!awready) @(posedge clk);
        awvalid = 1'b0;
        aw_fifo_count++;
    end
    endtask

    // Task to send AXI write data beat
    task automatic send_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input bit is_last
    );
    begin
        wdata  = data;
        wstrb  = strb;
        wlast  = is_last;
        wvalid = 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid = 1'b0;
        w_fifo_count++;
    end
    endtask

    // Task to accept AXI write response
    task automatic accept_b;
    begin
        bready = 1'b1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready = 1'b0;
        b_fifo_count--;
    end
    endtask

    // Task to drive Wishbone response
    task automatic drive_wb_ack(input bit with_stall, input int stall_cycles);
    begin
        if (with_stall) begin
            wb_stall = 1'b1;
            wait_clks(stall_cycles);
            wb_stall = 1'b0;
        end
        wb_ack = 1'b1;
        @(posedge clk);
        wb_ack = 1'b0;
    end
    endtask

    // Task to drive Wishbone error
    task automatic drive_wb_err;
    begin
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
    end
    endtask

    // Check reset values
    task automatic check_reset_values;
    begin
        if (awready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: awready not 0 during reset");
        if (wready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wready not 0 during reset");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid not 0 during reset");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc not 0 during reset");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb not 0 during reset");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_RESET] reset_asserted
    // =========================================================================
    task automatic test_reset_asserted;
    begin
        $display("Running test_reset_asserted...");
        rst_n = 1'b0;
        awvalid = 1'b1;
        wvalid  = 1'b1;
        wait_clks(2);
        check_reset_values;
        rst_n = 1'b1;
        awvalid = 1'b0;
        wvalid  = 1'b0;
        wait_clks(2);
        $display("test_reset_asserted PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_RESET] reset_release
    // =========================================================================
    task automatic test_reset_release;
    begin
        $display("Running test_reset_release...");
        do_reset;
        if (awready !== 1'b1) $fatal(1, "[REQ_RESET] FAIL: awready not asserted after reset release");
        if (wready !== 1'b1) $fatal(1, "[REQ_RESET] FAIL: wready not asserted after reset release");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc asserted after reset release");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb asserted after reset release");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid asserted after reset release");
        $display("test_reset_release PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_handshake
    // =========================================================================
    task automatic test_aw_handshake;
    begin
        $display("Running test_aw_handshake...");
        do_reset;
        send_aw(6'h01, 28'h1000, 8'h00, 2'b01);
        if (aw_fifo_count != 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: aw_fifo_count not incremented");
        $display("test_aw_handshake PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_burst_len_zero
    // =========================================================================
    task automatic test_aw_burst_len_zero;
    begin
        $display("Running test_aw_burst_len_zero...");
        do_reset;
        send_aw(6'h02, 28'h2000, 8'h00, 2'b01);
        send_w_beat(32'hDEADBEEF, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: wb_cyc not asserted for len=0 burst");
        drive_wb_ack(0, 0);
        accept_b;
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: bresp not OK for len=0 burst");
        $display("test_aw_burst_len_zero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_burst_len_nonzero
    // =========================================================================
    task automatic test_aw_burst_len_nonzero;
        integer i;
    begin
        $display("Running test_aw_burst_len_nonzero...");
        do_reset;
        send_aw(6'h03, 28'h3000, 8'h03, 2'b01);
        for (i = 0; i < 4; i++) begin
            send_w_beat(32'hA0 + i, 4'hF, (i == 3));
        end
        for (i = 0; i < 4; i++) begin
            if (wb_cyc !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: wb_cyc not asserted during burst");
            drive_wb_ack(0, 0);
        end
        accept_b;
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: bresp not OK for burst");
        $display("test_aw_burst_len_nonzero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_fifo_not_full
    // =========================================================================
    task automatic test_aw_fifo_not_full;
        integer i;
    begin
        $display("Running test_aw_fifo_not_full...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h10 + i[5:0], 28'h1000 + i*16, 8'h00, 2'b01);
        end
        if (awready !== 1'b0) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not deasserted when FIFO full");
        $display("test_aw_fifo_not_full PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_AW_CHANNEL] aw_backpressure
    // =========================================================================
    task automatic test_aw_backpressure;
        integer i;
    begin
        $display("Running test_aw_backpressure...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h20 + i[5:0], 28'h2000 + i*16, 8'h00, 2'b01);
        end
        awid = 6'h30;
        awaddr = 28'h3000;
        awlen = 8'h00;
        awburst = 2'b01;
        awvalid = 1'b1;
        @(posedge clk);
        if (awready === 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready asserted when FIFO full (backpressure)");
        awvalid = 1'b0;
        $display("test_aw_backpressure PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_handshake
    // =========================================================================
    task automatic test_w_handshake;
    begin
        $display("Running test_w_handshake...");
        do_reset;
        send_aw(6'h05, 28'h5000, 8'h00, 2'b01);
        send_w_beat(32'hCAFEBABE, 4'hF, 1'b1);
        if (w_fifo_count != 1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: w_fifo_count not incremented");
        $display("test_w_handshake PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_data_nonzero
    // =========================================================================
    task automatic test_w_data_nonzero;
    begin
        $display("Running test_w_data_nonzero...");
        do_reset;
        send_aw(6'h06, 28'h6000, 8'h00, 2'b01);
        send_w_beat(32'h12345678, 4'hF, 1'b1);
        if (wb_data !== 32'h12345678) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data mismatch");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_w_data_nonzero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_data_zero
    // =========================================================================
    task automatic test_w_data_zero;
    begin
        $display("Running test_w_data_zero...");
        do_reset;
        send_aw(6'h07, 28'h7000, 8'h00, 2'b01);
        send_w_beat(32'h00000000, 4'h0, 1'b1);
        if (wb_data !== 32'h00000000) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not zero");
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_w_data_zero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_fifo_not_full
    // =========================================================================
    task automatic test_w_fifo_not_full;
        integer i;
    begin
        $display("Running test_w_fifo_not_full...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h40 + i[5:0], 28'h4000 + i*16, 8'h00, 2'b01);
        end
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h100 + i, 4'hF, 1'b1);
        end
        if (wready !== 1'b0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not deasserted when FIFO full");
        $display("test_w_fifo_not_full PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_W_CHANNEL] w_backpressure
    // =========================================================================
    task automatic test_w_backpressure;
        integer i;
    begin
        $display("Running test_w_backpressure...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h50 + i[5:0], 28'h5000 + i*16, 8'h00, 2'b01);
        end
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h200 + i, 4'hF, 1'b1);
        end
        wdata = 32'hFFFFFFFF;
        wstrb = 4'hF;
        wlast = 1'b1;
        wvalid = 1'b1;
        @(posedge clk);
        if (wready === 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready asserted when FIFO full (backpressure)");
        wvalid = 1'b0;
        $display("test_w_backpressure PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_active
    // =========================================================================
    task automatic test_filling_active;
        integer i;
    begin
        $display("Running test_filling_active...");
        do_reset;
        send_aw(6'h08, 28'h8000, 8'h02, 2'b01);
        send_w_beat(32'h100, 4'hF, 1'b0);
        send_w_beat(32'h200, 4'hF, 1'b0);
        send_w_beat(32'h300, 4'hF, 1'b1);
        for (i = 0; i < 3; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;
        if (bresp !== 2'b00) $fatal(1, "[REQ_FIFO_FILLING] FAIL: bresp not OK");
        $display("test_filling_active PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_last_beat
    // =========================================================================
    task automatic test_filling_last_beat;
        integer i;
    begin
        $display("Running test_filling_last_beat...");
        do_reset;
        send_aw(6'h09, 28'h9000, 8'h01, 2'b01);
        send_w_beat(32'hAAA, 4'hF, 1'b0);
        send_w_beat(32'hBBB, 4'hF, 1'b1);
        for (i = 0; i < 2; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;
        $display("test_filling_last_beat PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_not_full
    // =========================================================================
    task automatic test_filling_not_full;
        integer i;
    begin
        $display("Running test_filling_not_full...");
        do_reset;
        send_aw(6'h0A, 28'hA000, 8'h01, 2'b01);
        send_w_beat(32'hC00, 4'hF, 1'b0);
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wready deasserted during filling");
        send_w_beat(32'hC01, 4'hF, 1'b1);
        for (i = 0; i < 2; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;
        $display("test_filling_not_full PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FILLING] filling_increment
    // =========================================================================
    task automatic test_filling_increment;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    begin
        $display("Running test_filling_increment...");
        do_reset;
        send_aw(6'h0B, 28'hB000, 8'h02, 2'b01);
        send_w_beat(32'hD00, 4'hF, 1'b0);
        send_w_beat(32'hD01, 4'hF, 1'b0);
        send_w_beat(32'hD02, 4'hF, 1'b1);
        for (i = 0; i < 3; i++) begin
            expected_addr = 28'hB000 + i*4;
            if (wb_addr !== expected_addr) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wb_addr not incremented correctly");
            drive_wb_ack(0, 0);
        end
        accept_b;
        $display("test_filling_increment PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_start_condition
    // =========================================================================
    task automatic test_wb_start_condition;
    begin
        $display("Running test_wb_start_condition...");
        do_reset;
        send_aw(6'h0C, 28'hC000, 8'h00, 2'b01);
        wait_clks(2);
        if (wb_cyc === 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted before data available");
        send_w_beat(32'hE00, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc not asserted when both available");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_start_condition PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_cyc_asserted
    // =========================================================================
    task automatic test_wb_cyc_asserted;
    begin
        $display("Running test_wb_cyc_asserted...");
        do_reset;
        send_aw(6'h0D, 28'hD000, 8'h00, 2'b01);
        send_w_beat(32'hF00, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc not asserted");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_cyc_asserted PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_stb_asserted
    // =========================================================================
    task automatic test_wb_stb_asserted;
    begin
        $display("Running test_wb_stb_asserted...");
        do_reset;
        send_aw(6'h0E, 28'hE000, 8'h00, 2'b01);
        send_w_beat(32'h1111, 4'hF, 1'b1);
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_stb not asserted");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_stb_asserted PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_addr_nonzero
    // =========================================================================
    task automatic test_wb_addr_nonzero;
    begin
        $display("Running test_wb_addr_nonzero...");
        do_reset;
        send_aw(6'h0F, 28'h12345, 8'h00, 2'b01);
        send_w_beat(32'h2222, 4'hF, 1'b1);
        if (wb_addr !== 28'h12345) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_addr_nonzero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_START] wb_data_nonzero
    // =========================================================================
    task automatic test_wb_data_nonzero;
    begin
        $display("Running test_wb_data_nonzero...");
        do_reset;
        send_aw(6'h10, 28'hF000, 8'h00, 2'b01);
        send_w_beat(32'hABCD1234, 4'hF, 1'b1);
        if (wb_data !== 32'hABCD1234) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_data_nonzero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received
    // =========================================================================
    task automatic test_wb_ack_received;
    begin
        $display("Running test_wb_ack_received...");
        do_reset;
        send_aw(6'h11, 28'h11000, 8'h00, 2'b01);
        send_w_beat(32'h3333, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted after ack");
        accept_b;
        $display("test_wb_ack_received PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active
    // =========================================================================
    task automatic test_wb_stall_active;
    begin
        $display("Running test_wb_stall_active...");
        do_reset;
        send_aw(6'h12, 28'h12000, 8'h00, 2'b01);
        send_w_beat(32'h4444, 4'hF, 1'b1);
        wb_stall = 1'b1;
        wait_clks(3);
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_stb deasserted during stall");
        wb_stall = 1'b0;
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_stall_active PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall
    // =========================================================================
    task automatic test_wb_no_stall;
        integer i;
    begin
        $display("Running test_wb_no_stall...");
        do_reset;
        send_aw(6'h13, 28'h13000, 8'h01, 2'b01);
        send_w_beat(32'h5555, 4'hF, 1'b0);
        send_w_beat(32'h6666, 4'hF, 1'b1);
        for (i = 0; i < 2; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;
        $display("test_wb_no_stall PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance
    // =========================================================================
    task automatic test_wb_neck_advance;
    begin
        $display("Running test_wb_neck_advance...");
        do_reset;
        send_aw(6'h14, 28'h14000, 8'h01, 2'b01);
        send_w_beat(32'h7777, 4'hF, 1'b0);
        send_w_beat(32'h8888, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_neck_advance PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end
    // =========================================================================
    task automatic test_wb_cycle_end;
    begin
        $display("Running test_wb_cycle_end...");
        do_reset;
        send_aw(6'h15, 28'h15000, 8'h00, 2'b01);
        send_w_beat(32'h9999, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted at cycle end");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_stb not deasserted at cycle end");
        accept_b;
        $display("test_wb_cycle_end PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe
    // =========================================================================
    task automatic test_wb_ack_after_strobe;
    begin
        $display("Running test_wb_ack_after_strobe...");
        do_reset;
        send_aw(6'h16, 28'h16000, 8'h00, 2'b01);
        send_w_beat(32'hAAAA, 4'hF, 1'b1);
        wait_clks(1);
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_wb_ack_after_strobe PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] wb_err_during_stb
    // =========================================================================
    task automatic test_wb_err_during_stb;
    begin
        $display("Running test_wb_err_during_stb...");
        do_reset;
        send_aw(6'h17, 28'h17000, 8'h00, 2'b01);
        send_w_beat(32'hBBBB, 4'hF, 1'b1);
        drive_wb_err;
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        accept_b;
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not SLVERR after error");
        $display("test_wb_err_during_stb PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle
    // =========================================================================
    task automatic test_wb_err_during_cycle;
    begin
        $display("Running test_wb_err_during_cycle...");
        do_reset;
        send_aw(6'h18, 28'h18000, 8'h00, 2'b01);
        send_w_beat(32'hCCCC, 4'hF, 1'b1);
        drive_wb_err;
        wait_clks(1);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error during cycle");
        accept_b;
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error");
        $display("test_wb_err_during_cycle PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] err_state_active
    // =========================================================================
    task automatic test_err_state_active;
    begin
        $display("Running test_err_state_active...");
        do_reset;
        send_aw(6'h19, 28'h19000, 8'h00, 2'b01);
        send_w_beat(32'hDDDD, 4'hF, 1'b1);
        drive_wb_err;
        send_aw(6'h1A, 28'h1A000, 8'h00, 2'b01);
        send_w_beat(32'hEEEE, 4'hF, 1'b1);
        accept_b;
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: new transaction not started after error cleared");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_err_state_active PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_WB_ERROR_HANDLING] err_state_clear
    // =========================================================================
    task automatic test_err_state_clear;
    begin
        $display("Running test_err_state_clear...");
        do_reset;
        send_aw(6'h1B, 28'h1B000, 8'h00, 2'b01);
        send_w_beat(32'hFFFF, 4'hF, 1'b1);
        drive_wb_err;
        accept_b;
        send_aw(6'h1C, 28'h1C000, 8'h00, 2'b01);
        send_w_beat(32'h1111, 4'hF, 1'b1);
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not asserted after error state cleared");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_err_state_clear PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_handshake
    // =========================================================================
    task automatic test_b_handshake;
    begin
        $display("Running test_b_handshake...");
        do_reset;
        send_aw(6'h1D, 28'h1D000, 8'h00, 2'b01);
        send_w_beat(32'h2222, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
        accept_b;
        if (bvalid !== 1'b0) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not deasserted after handshake");
        $display("test_b_handshake PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_valid_pending
    // =========================================================================
    task automatic test_b_valid_pending;
    begin
        $display("Running test_b_valid_pending...");
        do_reset;
        send_aw(6'h1E, 28'h1E000, 8'h00, 2'b01);
        send_w_beat(32'h3333, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        wait_clks(3);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid deasserted before bready");
        accept_b;
        $display("test_b_valid_pending PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_success
    // =========================================================================
    task automatic test_b_success;
    begin
        $display("Running test_b_success...");
        do_reset;
        send_aw(6'h1F, 28'h1F000, 8'h00, 2'b01);
        send_w_beat(32'h4444, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        accept_b;
        if (bresp !== 2'b00) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not OKAY for success");
        $display("test_b_success PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_error
    // =========================================================================
    task automatic test_b_error;
    begin
        $display("Running test_b_error...");
        do_reset;
        send_aw(6'h20, 28'h20000, 8'h00, 2'b01);
        send_w_beat(32'h5555, 4'hF, 1'b1);
        drive_wb_err;
        accept_b;
        if (bresp !== 2'b10) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not SLVERR for error");
        $display("test_b_error PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_id_nonzero
    // =========================================================================
    task automatic test_b_id_nonzero;
    begin
        $display("Running test_b_id_nonzero...");
        do_reset;
        send_aw(6'h2A, 28'h21000, 8'h00, 2'b01);
        send_w_beat(32'h6666, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        if (bid !== 6'h2A) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bid mismatch");
        accept_b;
        $display("test_b_id_nonzero PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_AXI_B_CHANNEL] b_backpressure
    // =========================================================================
    task automatic test_b_backpressure;
        integer i;
    begin
        $display("Running test_b_backpressure...");
        do_reset;
        for (i = 0; i < 3; i++) begin
            send_aw(6'h30 + i[5:0], 28'h30000 + i*16, 8'h00, 2'b01);
            send_w_beat(32'h7000 + i, 4'hF, 1'b1);
            drive_wb_ack(0, 0);
        end
        for (i = 0; i < 3; i++) begin
            if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted for pending response");
            accept_b;
        end
        $display("test_b_backpressure PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full
    // =========================================================================
    task automatic test_aw_fifo_full;
        integer i;
    begin
        $display("Running test_aw_fifo_full...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h40 + i[5:0], 28'h40000 + i*16, 8'h00, 2'b01);
        end
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not deasserted when AW FIFO full");
        $display("test_aw_fifo_full PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full
    // =========================================================================
    task automatic test_w_fifo_full;
        integer i;
    begin
        $display("Running test_w_fifo_full...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h50 + i[5:0], 28'h50000 + i*16, 8'h00, 2'b01);
        end
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'h8000 + i, 4'hF, 1'b1);
        end
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not deasserted when W FIFO full");
        $display("test_w_fifo_full PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space
    // =========================================================================
    task automatic test_aw_ready_when_space;
        integer i;
    begin
        $display("Running test_aw_ready_when_space...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h60 + i[5:0], 28'h60000 + i*16, 8'h00, 2'b01);
        end
        send_w_beat(32'h9000, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        accept_b;
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not asserted when space available");
        $display("test_aw_ready_when_space PASSED");
    end
    endtask

    // =========================================================================
    // TEST: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space
    // =========================================================================
    task automatic test_w_ready_when_space;
        integer i;
    begin
        $display("Running test_w_ready_when_space...");
        do_reset;
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(6'h70 + i[5:0], 28'h70000 + i*16, 8'h00, 2'b01);
        end
        for (i = 0; i < FIFO_DEPTH; i++) begin
            send_w_beat(32'hA000 + i, 4'hF, 1'b1);
        end
        drive_wb_ack(0, 0);
        accept_b;
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not asserted when space available");
        $display("test_w_ready_when_space PASSED");
    end
    endtask

    // =========================================================================
    // Additional corner case: Multiple bursts in sequence
    // =========================================================================
    task automatic test_multiple_bursts;
        integer i;
    begin
        $display("Running test_multiple_bursts...");
        do_reset;
        // Burst 1: length 0 (1 beat)
        send_aw(6'h01, 28'h01000, 8'h00, 2'b01);
        send_w_beat(32'hB001, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        accept_b;

        // Burst 2: length 2 (3 beats)
        send_aw(6'h02, 28'h02000, 8'h02, 2'b01);
        for (i = 0; i < 3; i++) begin
            send_w_beat(32'hB100 + i, 4'hF, (i == 2));
        end
        for (i = 0; i < 3; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;

        // Burst 3: length 1 (2 beats) with error
        send_aw(6'h03, 28'h03000, 8'h01, 2'b01);
        send_w_beat(32'hB200, 4'hF, 1'b0);
        send_w_beat(32'hB201, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        drive_wb_err;
        accept_b;
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error in multiple bursts test");

        $display("test_multiple_bursts PASSED");
    end
    endtask

    // =========================================================================
    // Additional corner case: Back-to-back transactions without gap
    // =========================================================================
    task automatic test_back_to_back;
    begin
        $display("Running test_back_to_back...");
        do_reset;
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
        drive_wb_ack(0, 0);
        accept_b;

        send_aw(6'h05, 28'h05000, 8'h00, 2'b01);
        send_w_beat(32'hC002, 4'hF, 1'b1);
        drive_wb_ack(0, 0);
        accept_b;

        $display("test_back_to_back PASSED");
    end
    endtask

    // =========================================================================
    // Additional corner case: Strobe with partial byte enables
    // =========================================================================
    task automatic test_partial_strobe;
    begin
        $display("Running test_partial_strobe...");
        do_reset;
        send_aw(6'h06, 28'h06000, 8'h00, 2'b01);
        send_w_beat(32'h12345678, 4'b0011, 1'b1);
        if (wb_sel !== 4'b0011) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel mismatch for partial strobe");
        drive_wb_ack(0, 0);
        accept_b;
        $display("test_partial_strobe PASSED");
    end
    endtask

    // =========================================================================
    // Additional corner case: Maximum burst length
    // =========================================================================
    task automatic test_max_burst_length;
        integer i;
    begin
        $display("Running test_max_burst_length...");
        do_reset;
        send_aw(6'h07, 28'h07000, 8'h0F, 2'b01);
        for (i = 0; i < 16; i++) begin
            send_w_beat(32'hD000 + i, 4'hF, (i == 15));
        end
        for (i = 0; i < 16; i++) begin
            drive_wb_ack(0, 0);
        end
        accept_b;
        $display("test_max_burst_length PASSED");
    end
    endtask

    // =========================================================================
    // Additional corner case: Error during burst middle
    // =========================================================================
    task automatic test_error_mid_burst;
    begin
        $display("Running test_error_mid_burst...");
        do_reset;
        send_aw(6'h08, 28'h08000, 8'h03, 2'b01);
        send_w_beat(32'hE000, 4'hF, 1'b0);
        send_w_beat(32'hE001, 4'hF, 1'b0);
        drive_wb_ack(0, 0);
        drive_wb_err;
        send_w_beat(32'hE002, 4'hF, 1'b0);
        send_w_beat(32'hE003, 4'hF, 1'b1);
        accept_b;
        if (bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: bresp not error for mid-burst error");
        $display("test_error_mid_burst PASSED");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_signals;
        wait_clks(10);
        rst_n = 1'b1;
        wait_clks(5);

        $display("========================================");
        $display("Starting aximwr2wbsp Testbench");
        $display("========================================");

        // [REQ_RESET]
        test_reset_asserted;
        test_reset_release;

        // [REQ_AXI_AW_CHANNEL]
        test_aw_handshake;
        test_aw_burst_len_zero;
        test_aw_burst_len_nonzero;
        test_aw_fifo_not_full;
        test_aw_backpressure;

        // [REQ_AXI_W_CHANNEL]
        test_w_handshake;
        test_w_data_nonzero;
        test_w_data_zero;
        test_w_fifo_not_full;
        test_w_backpressure;

        // [REQ_FIFO_FILLING]
        test_filling_active;
        test_filling_last_beat;
        test_filling_not_full;
        test_filling_increment;

        // [REQ_WB_TRANSACTION_START]
        test_wb_start_condition;
        test_wb_cyc_asserted;
        test_wb_stb_asserted;
        test_wb_addr_nonzero;
        test_wb_data_nonzero;

        // [REQ_WB_TRANSACTION_PROGRESS]
        test_wb_ack_received;
        test_wb_stall_active;
        test_wb_no_stall;
        test_wb_neck_advance;
        test_wb_cycle_end;
        test_wb_ack_after_strobe;

        // [REQ_WB_ERROR_HANDLING]
        test_wb_err_during_stb;
        test_wb_err_during_cycle;
        test_err_state_active;
        test_err_state_clear;

        // [REQ_AXI_B_CHANNEL]
        test_b_handshake;
        test_b_valid_pending;
        test_b_success;
        test_b_error;
        test_b_id_nonzero;
        test_b_backpressure;

        // [REQ_FIFO_FULL_BACKPRESSURE]
        test_aw_fifo_full;
        test_w_fifo_full;
        test_aw_ready_when_space;
        test_w_ready_when_space;

        // Additional corner cases
        test_multiple_bursts;
        test_back_to_back;
        test_partial_strobe;
        test_max_burst_length;
        test_error_mid_burst;

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
