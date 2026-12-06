`timescale 1ns / 1ps

module tb_aximwr2wbsp;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;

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
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;
    wire                        wready;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone Interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT Instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) u_dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n   (rst_n),
        .o_axi_awready   (awready),
        .i_axi_awid      (awid),
        .i_axi_awaddr    (awaddr),
        .i_axi_awlen     (awlen),
        .i_axi_awsize    (awsize),
        .i_axi_awburst   (awburst),
        .i_axi_awlock    (awlock),
        .i_axi_awcache   (awcache),
        .i_axi_awprot    (awprot),
        .i_axi_awqos     (awqos),
        .i_axi_awvalid   (awvalid),
        .o_axi_wready    (wready),
        .i_axi_wdata     (wdata),
        .i_axi_wstrb     (wstrb),
        .i_axi_wlast     (wlast),
        .i_axi_wvalid    (wvalid),
        .o_axi_bid       (bid),
        .o_axi_bresp     (bresp),
        .o_axi_bvalid    (bvalid),
        .i_axi_bready    (bready),
        .o_wb_cyc        (wb_cyc),
        .o_wb_stb        (wb_stb),
        .o_wb_addr       (wb_addr),
        .o_wb_data       (wb_data),
        .o_wb_sel        (wb_sel),
        .i_wb_ack        (wb_ack),
        .i_wb_stall      (wb_stall),
        .i_wb_err        (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Expected state tracking using parallel arrays
    // AW expected FIFO
    reg [C_AXI_ID_WIDTH-1:0]   exp_aw_id   [0:FIFO_DEPTH-1];
    reg [C_AXI_ADDR_WIDTH-1:0] exp_aw_addr [0:FIFO_DEPTH-1];
    reg [7:0]                  exp_aw_len  [0:FIFO_DEPTH-1];
    reg                        exp_aw_incr [0:FIFO_DEPTH-1];
    integer exp_aw_wr_ptr;
    integer exp_aw_rd_ptr;
    integer exp_aw_count;

    // W expected FIFO
    reg [C_AXI_DATA_WIDTH-1:0] exp_w_data [0:FIFO_DEPTH-1];
    reg [C_AXI_DATA_WIDTH/8-1:0] exp_w_strb [0:FIFO_DEPTH-1];
    integer exp_w_wr_ptr;
    integer exp_w_rd_ptr;
    integer exp_w_count;

    // B expected FIFO
    reg [C_AXI_ID_WIDTH-1:0]   exp_b_id   [0:FIFO_DEPTH-1];
    reg [1:0]                  exp_b_resp [0:FIFO_DEPTH-1];
    integer exp_b_wr_ptr;
    integer exp_b_rd_ptr;
    integer exp_b_count;

    // Helper function
    function automatic bit incr_from_burst(input [1:0] burst);
        return (burst == 2'b01); // INCR
    endfunction

    // Task to initialize all inputs to inactive state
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

    // Task to apply reset and verify reset values
    task automatic apply_reset;
        // Deassert all valid signals before reset
        awvalid = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        wb_ack  = 1'b0;
        wb_stall = 1'b0;
        wb_err  = 1'b0;
        // Assert reset asynchronously before next clock edge
        rst_n = 1'b0;
        #1; // Allow combinational propagation
        // Wait sufficient cycles for reset to propagate through all registers
        repeat(10) @(posedge clk);
        // Check reset values while reset is still asserted (sample after delta delay)
        #1;
        check_reset_values();
        // Release reset
        rst_n = 1'b1;
        #1;
        repeat(5) @(posedge clk);
        // Re-initialize expected FIFOs after reset
        init_exp_fifos();
    endtask

    // Task to initialize expected FIFOs
    task automatic init_exp_fifos;
        integer i;
        exp_aw_wr_ptr = 0;
        exp_aw_rd_ptr = 0;
        exp_aw_count  = 0;
        exp_w_wr_ptr  = 0;
        exp_w_rd_ptr  = 0;
        exp_w_count   = 0;
        exp_b_wr_ptr  = 0;
        exp_b_rd_ptr  = 0;
        exp_b_count   = 0;
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            exp_aw_id[i]   = '0;
            exp_aw_addr[i] = '0;
            exp_aw_len[i]  = '0;
            exp_aw_incr[i] = 1'b0;
            exp_w_data[i]  = '0;
            exp_w_strb[i]  = '0;
            exp_b_id[i]    = '0;
            exp_b_resp[i]  = 2'b00;
        end
    endtask

    // Task to push to AW expected FIFO
    task automatic push_exp_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input                        incr;
        if (exp_aw_count >= FIFO_DEPTH) begin
            $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Expected AW FIFO overflow");
        end
        exp_aw_id[exp_aw_wr_ptr]   = id;
        exp_aw_addr[exp_aw_wr_ptr] = addr;
        exp_aw_len[exp_aw_wr_ptr]  = len;
        exp_aw_incr[exp_aw_wr_ptr] = incr;
        exp_aw_wr_ptr = (exp_aw_wr_ptr + 1) % FIFO_DEPTH;
        exp_aw_count  = exp_aw_count + 1;
    endtask

    // Task to pop from AW expected FIFO
    task automatic pop_exp_aw;
        output [C_AXI_ID_WIDTH-1:0]   id;
        output [C_AXI_ADDR_WIDTH-1:0] addr;
        output [7:0]                  len;
        output                        incr;
        if (exp_aw_count == 0) begin
            $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Expected AW FIFO underflow");
        end
        id   = exp_aw_id[exp_aw_rd_ptr];
        addr = exp_aw_addr[exp_aw_rd_ptr];
        len  = exp_aw_len[exp_aw_rd_ptr];
        incr = exp_aw_incr[exp_aw_rd_ptr];
        exp_aw_rd_ptr = (exp_aw_rd_ptr + 1) % FIFO_DEPTH;
        exp_aw_count  = exp_aw_count - 1;
    endtask

    // Task to push to W expected FIFO
    task automatic push_exp_w;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        if (exp_w_count >= FIFO_DEPTH) begin
            $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: Expected W FIFO overflow");
        end
        exp_w_data[exp_w_wr_ptr] = data;
        exp_w_strb[exp_w_wr_ptr] = strb;
        exp_w_wr_ptr = (exp_w_wr_ptr + 1) % FIFO_DEPTH;
        exp_w_count  = exp_w_count + 1;
    endtask

    // Task to pop from W expected FIFO
    task automatic pop_exp_w;
        output [C_AXI_DATA_WIDTH-1:0] data;
        output [C_AXI_DATA_WIDTH/8-1:0] strb;
        if (exp_w_count == 0) begin
            $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: Expected W FIFO underflow");
        end
        data = exp_w_data[exp_w_rd_ptr];
        strb = exp_w_strb[exp_w_rd_ptr];
        exp_w_rd_ptr = (exp_w_rd_ptr + 1) % FIFO_DEPTH;
        exp_w_count  = exp_w_count - 1;
    endtask

    // Task to push to B expected FIFO
    task automatic push_exp_b;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [1:0]                resp;
        if (exp_b_count >= FIFO_DEPTH) begin
            $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: Expected B FIFO overflow");
        end
        exp_b_id[exp_b_wr_ptr]   = id;
        exp_b_resp[exp_b_wr_ptr] = resp;
        exp_b_wr_ptr = (exp_b_wr_ptr + 1) % FIFO_DEPTH;
        exp_b_count  = exp_b_count + 1;
    endtask

    // Task to pop from B expected FIFO
    task automatic pop_exp_b;
        output [C_AXI_ID_WIDTH-1:0] id;
        output [1:0]                resp;
        if (exp_b_count == 0) begin
            $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: Expected B FIFO underflow");
        end
        id   = exp_b_id[exp_b_rd_ptr];
        resp = exp_b_resp[exp_b_rd_ptr];
        exp_b_rd_ptr = (exp_b_rd_ptr + 1) % FIFO_DEPTH;
        exp_b_count  = exp_b_count - 1;
    endtask

    // Task to drive AXI AW channel
    task automatic drive_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        awid    = id;
        awaddr  = addr;
        awlen   = len;
        awburst = burst;
        awvalid = 1'b1;
        @(posedge clk);
        while (!awready) @(posedge clk);
        awvalid = 1'b0;
        // Update expected state
        if (awready) begin
            push_exp_aw(id, addr, len, incr_from_burst(burst));
        end
    endtask

    // Task to drive AXI W channel
    task automatic drive_w;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input                         last;
        wdata  = data;
        wstrb  = strb;
        wlast  = last;
        wvalid = 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid = 1'b0;
        // Update expected state
        if (wready) begin
            push_exp_w(data, strb);
        end
    endtask

    // Task to handle Wishbone response
    task automatic wb_respond;
        input ack;
        input stall;
        input err;
        wb_ack  = ack;
        wb_stall = stall;
        wb_err  = err;
        @(posedge clk);
        wb_ack  = 1'b0;
        wb_stall = 1'b0;
        wb_err  = 1'b0;
    endtask

    // Task to accept B response
    task automatic accept_b;
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        bready = 1'b1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready = 1'b0;
        // Check and update expected state
        if (bvalid) begin
            if (exp_b_count == 0) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: Unexpected B response");
            end
            pop_exp_b(exp_id, exp_resp);
            if (bid !== exp_id) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: B ID mismatch. Expected %0d, got %0d", exp_id, bid);
            end
            if (bresp !== exp_resp) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: B RESP mismatch. Expected %0d, got %0d", exp_resp, bresp);
            end
        end
    endtask

    // Task to check reset values (while reset is asserted)
    task automatic check_reset_values;
        if (awready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: awready not 0 during reset");
        if (wready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wready not 0 during reset");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid not 0 during reset");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc not 0 during reset");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb not 0 during reset");
    endtask

    // Task to check post-reset ready signals (FIFOs empty, should be ready)
    task automatic check_post_reset_ready;
        #1; // Allow combinational propagation after reset release
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 1 after reset (FIFO empty)");
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 1 after reset (FIFO empty)");
    endtask

    // Task to wait for WB transaction start and check basic signals
    task automatic wait_wb_start;
        while (!wb_cyc || !wb_stb) @(posedge clk);
        #1; // Allow combinational outputs to settle
        if (wb_cyc !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc not asserted");
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_stb not asserted");
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        init_inputs();
        init_exp_fifos();

        // [REQ_RESET] Test reset values while reset is asserted
        // Start with reset to establish known state
        apply_reset();

        // After reset, FIFOs are empty, so awready and wready should be 1
        check_post_reset_ready();

        // [REQ_AXI_AW_CHANNEL] Test AW handshake with burst length zero
        $display("Test: AW handshake, burst length 0");
        drive_aw(6'h01, 28'h1000, 8'h00, 2'b01);

        // [REQ_AXI_AW_CHANNEL] Test AW handshake with non-zero burst length
        $display("Test: AW handshake, burst length non-zero");
        drive_aw(6'h02, 28'h2000, 8'h03, 2'b01); // INCR burst, len=3 (4 beats)

        // [REQ_AXI_W_CHANNEL] Test W handshake
        $display("Test: W handshake, data beats");
        begin
            integer i;
            for (i = 0; i < 4; i = i + 1) begin
                drive_w(32'hA0 + i, 4'hF, (i == 3));
            end
        end

        // [REQ_WB_TRANSACTION_START] and [REQ_WB_TRANSACTION_PROGRESS]
        // Process first transaction (len=0, single beat)
        $display("Test: WB transaction for first AW (len=0)");
        wait_wb_start();
        // Check address and data
        if (wb_addr !== 28'h1000) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch. Expected 28'h1000, got %0h", wb_addr);
        if (wb_data !== 32'hA0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch. Expected 32'hA0, got %0h", wb_data);
        if (wb_sel !== 4'hF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_sel mismatch. Expected 4'hF, got %0h", wb_sel);
        // Respond with ack
        wb_respond(1'b1, 1'b0, 1'b0);
        // Expect B response
        push_exp_b(6'h01, 2'b00);
        accept_b();

        // Process second transaction (len=3, 4 beats)
        $display("Test: WB transaction for second AW (len=3)");
        begin
            integer i;
            for (i = 0; i < 4; i = i + 1) begin
                wait_wb_start();
                // Check address increment
                if (wb_addr !== (28'h2000 + i*4)) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wb_addr increment mismatch. Expected %0h, got %0h", 28'h2000 + i*4, wb_addr);
                if (wb_data !== (32'hA0 + i)) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_data mismatch. Expected %0h, got %0h", 32'hA0 + i, wb_data);
                // Respond with ack
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        // Expect B response
        push_exp_b(6'h02, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test stall behavior
        $display("Test: WB stall");
        drive_aw(6'h03, 28'h3000, 8'h01, 2'b01); // 2 beats
        drive_w(32'hB0, 4'hF, 1'b0);
        drive_w(32'hB1, 4'hF, 1'b1);
        // First beat
        wait_wb_start();
        // Assert stall
        wb_respond(1'b0, 1'b1, 1'b0);
        // Check that stb remains asserted
        @(posedge clk);
        #1;
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb deasserted during stall");
        // Release stall with ack
        wb_respond(1'b1, 1'b0, 1'b0);
        // Second beat
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h03, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test error response
        $display("Test: WB error");
        drive_aw(6'h04, 28'h4000, 8'h00, 2'b01);
        drive_w(32'hC0, 4'hF, 1'b1);
        wait_wb_start();
        // Assert error
        wb_respond(1'b0, 1'b0, 1'b1);
        // Check that cyc and stb are deasserted
        @(posedge clk);
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        // Expect error response
        push_exp_b(6'h04, 2'b10);
        accept_b();

        // [REQ_FIFO_FULL_BACKPRESSURE] Test backpressure
        $display("Test: FIFO full backpressure");
        // Fill AW FIFO
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drive_aw(6'h10 + i[5:0], 28'h5000 + i*4, 8'h00, 2'b01);
            end
        end
        // Now AW FIFO should be full, awready should be 0
        awvalid = 1'b1;
        @(posedge clk);
        #1;
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 0 when AW FIFO full");
        awvalid = 1'b0;
        // Fill W FIFO
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drive_w(32'hD0 + i, 4'hF, 1'b1);
            end
        end
        // Now W FIFO should be full, wready should be 0
        wvalid = 1'b1;
        @(posedge clk);
        #1;
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 0 when W FIFO full");
        wvalid = 1'b0;

        // Drain FIFOs and check responses
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
                push_exp_b(6'h10 + i[5:0], 2'b00);
                accept_b();
            end
        end

        // [REQ_AXI_B_CHANNEL] Test backpressure on B channel
        $display("Test: B channel backpressure");
        drive_aw(6'h20, 28'h6000, 8'h00, 2'b01);
        drive_w(32'hE0, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        // Don't accept B immediately
        repeat(5) @(posedge clk);
        #1;
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
        // Now accept
        push_exp_b(6'h20, 2'b00);
        accept_b();

        // [REQ_RESET] Test reset during operation
        $display("Test: Reset during operation");
        drive_aw(6'h30, 28'h7000, 8'h01, 2'b01);
        drive_w(32'hF0, 4'hF, 1'b0);
        // Apply reset (this task deasserts all valid signals, asserts reset, checks values, releases reset)
        apply_reset();
        check_post_reset_ready();

        // [REQ_AXI_AW_CHANNEL] Test AW backpressure
        $display("Test: AW backpressure");
        awvalid = 1'b1;
        awid = 6'h40;
        awaddr = 28'h8000;
        awlen = 8'h00;
        awburst = 2'b01;
        @(posedge clk);
        #1;
        if (awready !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not asserted when FIFO empty");
        awvalid = 1'b0;
        // Accept the AW
        push_exp_aw(6'h40, 28'h8000, 8'h00, 1'b1);

        // [REQ_AXI_W_CHANNEL] Test W backpressure
        $display("Test: W backpressure");
        wvalid = 1'b1;
        wdata = 32'hF0;
        wstrb = 4'hF;
        wlast = 1'b1;
        @(posedge clk);
        #1;
        if (wready !== 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not asserted when FIFO empty");
        wvalid = 1'b0;
        push_exp_w(32'hF0, 4'hF);

        // Complete the transaction
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h40, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test wb_ack after strobe
        $display("Test: WB ack after strobe");
        drive_aw(6'h50, 28'h9000, 8'h00, 2'b01);
        drive_w(32'hF1, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h50, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test error during cycle
        $display("Test: WB error during cycle");
        drive_aw(6'h60, 28'hA000, 8'h00, 2'b01);
        drive_w(32'hF2, 4'hF, 1'b1);
        wait_wb_start();
        // Assert error
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        // Check that cyc and stb are deasserted
        @(posedge clk);
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        push_exp_b(6'h60, 2'b10);
        accept_b();

        // [REQ_FIFO_FILLING] Test filling with increment
        $display("Test: Filling with increment");
        drive_aw(6'h70, 28'hB000, 8'h02, 2'b01); // 3 beats, INCR
        // Drive 3 data beats
        begin
            integer i;
            for (i = 0; i < 3; i = i + 1) begin
                drive_w(32'hF3 + i, 4'hF, (i == 2));
            end
        end
        // Process WB transactions
        begin
            integer i;
            for (i = 0; i < 3; i = i + 1) begin
                wait_wb_start();
                if (wb_addr !== (28'hB000 + i*4)) $fatal(1, "[REQ_FIFO_FILLING] FAIL: Address increment mismatch. Expected %0h, got %0h", 28'hB000 + i*4, wb_addr);
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h70, 2'b00);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length zero
        $display("Test: AW burst length zero");
        drive_aw(6'h80, 28'hC000, 8'h00, 2'b01);
        drive_w(32'hF4, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h80, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B ID non-zero
        $display("Test: B ID non-zero");
        drive_aw(6'h3F, 28'hD000, 8'h00, 2'b01);
        drive_w(32'hF5, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h3F, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state clear
        $display("Test: Error state clear");
        drive_aw(6'h90, 28'hE000, 8'h00, 2'b01);
        drive_w(32'hF6, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b0, 1'b0, 1'b1);
        push_exp_b(6'h90, 2'b10);
        accept_b();
        // Next transaction should work normally
        drive_aw(6'h91, 28'hE004, 8'h00, 2'b01);
        drive_w(32'hF7, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h91, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test neck advance
        $display("Test: Neck advance");
        drive_aw(6'hA0, 28'hF000, 8'h01, 2'b01); // 2 beats
        drive_w(32'hF8, 4'hF, 1'b0);
        drive_w(32'hF9, 4'hF, 1'b1);
        // First beat
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        // Second beat
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hA0, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test cycle end
        $display("Test: Cycle end");
        drive_aw(6'hB0, 28'h10000, 8'h00, 2'b01);
        drive_w(32'hFA, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        // After ack, cycle should end
        @(posedge clk);
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted after transaction complete");
        push_exp_b(6'hB0, 2'b00);
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data zero
        $display("Test: W data zero");
        drive_aw(6'hC0, 28'h11000, 8'h00, 2'b01);
        drive_w(32'h00000000, 4'h0, 1'b1);
        wait_wb_start();
        if (wb_data !== 32'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not zero");
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hC0, 2'b00);
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data non-zero
        $display("Test: W data non-zero");
        drive_aw(6'hD0, 28'h12000, 8'h00, 2'b01);
        drive_w(32'hFFFFFFFF, 4'hF, 1'b1);
        wait_wb_start();
        if (wb_data !== 32'hFFFFFFFF) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not all ones");
        if (wb_sel !== 4'hF) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not all ones");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hD0, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test wb_addr non-zero
        $display("Test: wb_addr non-zero");
        drive_aw(6'hE0, 28'h1234567, 8'h00, 2'b01);
        drive_w(32'hFB, 4'hF, 1'b1);
        wait_wb_start();
        if (wb_addr !== 28'h1234567) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hE0, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test wb_data non-zero
        $display("Test: wb_data non-zero");
        drive_aw(6'hF0, 28'h13000, 8'h00, 2'b01);
        drive_w(32'hDEADBEEF, 4'hA, 1'b1);
        wait_wb_start();
        if (wb_data !== 32'hDEADBEEF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch");
        if (wb_sel !== 4'hA) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_sel mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hF0, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B success
        $display("Test: B success response");
        drive_aw(6'hFF, 28'h14000, 8'h00, 2'b01);
        drive_w(32'hFC, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hFF, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B error response
        $display("Test: B error response");
        drive_aw(6'hEE, 28'h15000, 8'h00, 2'b01);
        drive_w(32'hFD, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b0, 1'b0, 1'b1);
        push_exp_b(6'hEE, 2'b10);
        accept_b();

        // [REQ_FIFO_FILLING] Test filling not full
        $display("Test: Filling not full");
        drive_aw(6'hDD, 28'h16000, 8'h01, 2'b01); // 2 beats
        // Drive only one beat, FIFO should not be full
        drive_w(32'hFE, 4'hF, 1'b0);
        // Check that awready and wready are still asserted
        #1;
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: awready not asserted when FIFO not full");
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wready not asserted when FIFO not full");
        // Drive second beat
        drive_w(32'hFF, 4'hF, 1'b1);
        // Process
        begin
            integer i;
            for (i = 0; i < 2; i = i + 1) begin
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'hDD, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test no stall
        $display("Test: No stall");
        drive_aw(6'hCC, 28'h17000, 8'h00, 2'b01);
        drive_w(32'h100, 4'hF, 1'b1);
        wait_wb_start();
        // No stall, just ack
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hCC, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err during stb
        $display("Test: Error during stb");
        drive_aw(6'hBB, 28'h18000, 8'h00, 2'b01);
        drive_w(32'h101, 4'hF, 1'b1);
        wait_wb_start();
        // Assert err while stb is high
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after err during stb");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after err during stb");
        push_exp_b(6'hBB, 2'b10);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW FIFO not full
        $display("Test: AW FIFO not full");
        // FIFO should be empty now
        #1;
        if (awready !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not asserted when AW FIFO empty");
        drive_aw(6'hAA, 28'h19000, 8'h00, 2'b01);
        drive_w(32'h102, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'hAA, 2'b00);
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W FIFO not full
        $display("Test: W FIFO not full");
        #1;
        if (wready !== 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not asserted when W FIFO empty");
        drive_aw(6'h99, 28'h1A000, 8'h00, 2'b01);
        drive_w(32'h103, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h99, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B valid pending
        $display("Test: B valid pending");
        drive_aw(6'h88, 28'h1B000, 8'h00, 2'b01);
        drive_w(32'h104, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        // B valid should be asserted
        @(posedge clk);
        #1;
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted after transaction");
        push_exp_b(6'h88, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B backpressure
        $display("Test: B backpressure");
        drive_aw(6'h77, 28'h1C000, 8'h00, 2'b01);
        drive_w(32'h105, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        // Don't assert bready
        repeat(3) @(posedge clk);
        #1;
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not held during backpressure");
        push_exp_b(6'h77, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test start condition
        $display("Test: WB start condition");
        // Drive AW without W
        drive_aw(6'h66, 28'h1D000, 8'h00, 2'b01);
        // WB should not start because no data
        repeat(5) @(posedge clk);
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted without data");
        // Drive W
        drive_w(32'h106, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h66, 2'b00);
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test start condition with data first
        $display("Test: WB start condition with data first");
        drive_w(32'h107, 4'hF, 1'b1);
        // WB should not start because no address
        repeat(5) @(posedge clk);
        #1;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted without address");
        drive_aw(6'h55, 28'h1E000, 8'h00, 2'b01);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h55, 2'b00);
        accept_b();

        // [REQ_FIFO_FILLING] Test filling last beat
        $display("Test: Filling last beat");
        drive_aw(6'h44, 28'h1F000, 8'h02, 2'b01); // 3 beats
        drive_w(32'h108, 4'hF, 1'b0);
        drive_w(32'h109, 4'hF, 1'b0);
        drive_w(32'h10A, 4'hF, 1'b1); // last beat
        // Process
        begin
            integer i;
            for (i = 0; i < 3; i = i + 1) begin
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h44, 2'b00);
        accept_b();

        // [REQ_FIFO_FILLING] Test filling active
        $display("Test: Filling active");
        drive_aw(6'h33, 28'h20000, 8'h01, 2'b01); // 2 beats
        // Drive first beat
        drive_w(32'h10B, 4'hF, 1'b0);
        // Drive second beat
        drive_w(32'h10C, 4'hF, 1'b1);
        // Process
        begin
            integer i;
            for (i = 0; i < 2; i = i + 1) begin
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h33, 2'b00);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length non-zero
        $display("Test: AW burst length non-zero");
        drive_aw(6'h22, 28'h21000, 8'h03, 2'b01); // 4 beats
        begin
            integer i;
            for (i = 0; i < 4; i = i + 1) begin
                drive_w(32'h10D + i, 4'hF, (i == 3));
            end
        end
        begin
            integer i;
            for (i = 0; i < 4; i = i + 1) begin
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h22, 2'b00);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length zero again
        $display("Test: AW burst length zero again");
        drive_aw(6'h11, 28'h22000, 8'h00, 2'b01);
        drive_w(32'h111, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h11, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state active
        $display("Test: err_state active");
        drive_aw(6'h00, 28'h23000, 8'h00, 2'b01);
        drive_w(32'h112, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b0, 1'b0, 1'b1);
        // err_state should be active, no new WB transaction
        drive_aw(6'h01, 28'h23004, 8'h00, 2'b01);
        drive_w(32'h113, 4'hF, 1'b1);
        // The new transaction should not start until error is cleared
        // But error is cleared when B response is accepted
        push_exp_b(6'h00, 2'b10);
        accept_b();
        // Now new transaction should start
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h01, 2'b00);
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state clear
        $display("Test: err_state clear");
        drive_aw(6'h02, 28'h24000, 8'h00, 2'b01);
        drive_w(32'h114, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b0, 1'b0, 1'b1);
        push_exp_b(6'h02, 2'b10);
        accept_b();
        // Next transaction should work
        drive_aw(6'h03, 28'h24004, 8'h00, 2'b01);
        drive_w(32'h115, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h03, 2'b00);
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data and strb various patterns
        $display("Test: W data and strb patterns");
        drive_aw(6'h04, 28'h25000, 8'h00, 2'b01);
        drive_w(32'h12345678, 4'h3, 1'b1); // Only lower two bytes valid
        wait_wb_start();
        if (wb_data !== 32'h12345678) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data mismatch");
        if (wb_sel !== 4'h3) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h04, 2'b00);
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data with all strobes zero
        $display("Test: W data with all strobes zero");
        drive_aw(6'h05, 28'h26000, 8'h00, 2'b01);
        drive_w(32'h87654321, 4'h0, 1'b1);
        wait_wb_start();
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h05, 2'b00);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW with different burst types
        $display("Test: AW with FIXED burst");
        drive_aw(6'h06, 28'h27000, 8'h01, 2'b00); // FIXED burst
        drive_w(32'h200, 4'hF, 1'b0);
        drive_w(32'h201, 4'hF, 1'b1);
        // For FIXED, address should not increment
        begin
            integer i;
            for (i = 0; i < 2; i = i + 1) begin
                wait_wb_start();
                if (wb_addr !== 28'h27000) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Address incremented for FIXED burst");
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h06, 2'b00);
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW with INCR burst
        $display("Test: AW with INCR burst");
        drive_aw(6'h07, 28'h28000, 8'h01, 2'b01); // INCR burst
        drive_w(32'h300, 4'hF, 1'b0);
        drive_w(32'h301, 4'hF, 1'b1);
        begin
            integer i;
            for (i = 0; i < 2; i = i + 1) begin
                wait_wb_start();
                if (wb_addr !== (28'h28000 + i*4)) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Address not incremented for INCR burst");
                wb_respond(1'b1, 1'b0, 1'b0);
            end
        end
        push_exp_b(6'h07, 2'b00);
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B ID matching
        $display("Test: B ID matching");
        begin
            integer i;
            for (i = 0; i < 5; i = i + 1) begin
                drive_aw(6'h10 + i[5:0], 28'h29000 + i*4, 8'h00, 2'b01);
                drive_w(32'h400 + i, 4'hF, 1'b1);
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
                push_exp_b(6'h10 + i[5:0], 2'b00);
            end
        end
        begin
            integer i;
            for (i = 0; i < 5; i = i + 1) begin
                accept_b();
            end
        end

        // [REQ_FIFO_FULL_BACKPRESSURE] Test aw_ready when space
        $display("Test: aw_ready when space");
        // FIFO should be empty
        #1;
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 1 when FIFO empty");
        // Fill half
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH/2; i = i + 1) begin
                drive_aw(6'h20 + i[5:0], 28'h2A000 + i*4, 8'h00, 2'b01);
            end
        end
        #1;
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 1 when FIFO not full");
        // Fill remaining
        begin
            integer i;
            for (i = FIFO_DEPTH/2; i < FIFO_DEPTH; i = i + 1) begin
                drive_aw(6'h20 + i[5:0], 28'h2A000 + i*4, 8'h00, 2'b01);
            end
        end
        // Now should be full
        awvalid = 1'b1;
        @(posedge clk);
        #1;
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 0 when FIFO full");
        awvalid = 1'b0;
        // Drain
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drive_w(32'h500 + i, 4'hF, 1'b1);
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
                push_exp_b(6'h20 + i[5:0], 2'b00);
                accept_b();
            end
        end

        // [REQ_FIFO_FULL_BACKPRESSURE] Test w_ready when space
        $display("Test: w_ready when space");
        #1;
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 1 when FIFO empty");
        // Fill half
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH/2; i = i + 1) begin
                drive_w(32'h600 + i, 4'hF, 1'b1);
            end
        end
        #1;
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 1 when FIFO not full");
        // Fill remaining
        begin
            integer i;
            for (i = FIFO_DEPTH/2; i < FIFO_DEPTH; i = i + 1) begin
                drive_w(32'h600 + i, 4'hF, 1'b1);
            end
        end
        // Now should be full
        wvalid = 1'b1;
        @(posedge clk);
        #1;
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 0 when FIFO full");
        wvalid = 1'b0;
        // Drain by providing addresses and processing
        begin
            integer i;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drive_aw(6'h30 + i[5:0], 28'h2B000 + i*4, 8'h00, 2'b01);
                wait_wb_start();
                wb_respond(1'b1, 1'b0, 1'b0);
                push_exp_b(6'h30 + i[5:0], 2'b00);
                accept_b();
            end
        end

        // [REQ_RESET] Test reset release
        $display("Test: Reset release");
        apply_reset();
        check_post_reset_ready();
        // Verify operation after reset
        drive_aw(6'h40, 28'h2C000, 8'h00, 2'b01);
        drive_w(32'h700, 4'hF, 1'b1);
        wait_wb_start();
        wb_respond(1'b1, 1'b0, 1'b0);
        push_exp_b(6'h40, 2'b00);
        accept_b();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Timeout - tests did not complete");
    end

endmodule
