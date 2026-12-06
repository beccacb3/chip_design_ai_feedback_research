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

    // Expected state tracking
    typedef struct {
        bit [C_AXI_ID_WIDTH-1:0] id;
        bit [C_AXI_ADDR_WIDTH-1:0] addr;
        bit [7:0] len;
        bit incr;
    } aw_entry_t;

    typedef struct {
        bit [C_AXI_DATA_WIDTH-1:0] data;
        bit [C_AXI_DATA_WIDTH/8-1:0] strb;
    } w_entry_t;

    typedef struct {
        bit [C_AXI_ID_WIDTH-1:0] id;
        bit [1:0] resp;
    } b_entry_t;

    // Expected FIFOs
    aw_entry_t exp_aw_fifo [$];
    w_entry_t  exp_w_fifo  [$];
    b_entry_t  exp_b_fifo  [$];

    // Wishbone expected state
    bit wb_transaction_active;
    aw_entry_t current_aw;
    w_entry_t  current_w;

    // Helper functions
    function automatic bit incr_from_burst(input [1:0] burst);
        return (burst == 2'b01); // INCR
    endfunction

    // Task to initialize all inputs
    task automatic init_inputs();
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

    // Task to apply reset
    task automatic apply_reset();
        rst_n = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task to drive AXI AW channel
    task automatic drive_aw(
        input [C_AXI_ID_WIDTH-1:0] id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0] len,
        input [1:0] burst
    );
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
            aw_entry_t entry;
            entry.id   = id;
            entry.addr = addr;
            entry.len  = len;
            entry.incr = incr_from_burst(burst);
            exp_aw_fifo.push_back(entry);
        end
    endtask

    // Task to drive AXI W channel
    task automatic drive_w(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input last
    );
        wdata  = data;
        wstrb  = strb;
        wlast  = last;
        wvalid = 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid = 1'b0;
        // Update expected state
        if (wready) begin
            w_entry_t entry;
            entry.data = data;
            entry.strb = strb;
            exp_w_fifo.push_back(entry);
        end
    endtask

    // Task to handle Wishbone response
    task automatic wb_respond(
        input ack,
        input stall,
        input err
    );
        wb_ack  = ack;
        wb_stall = stall;
        wb_err  = err;
        @(posedge clk);
        wb_ack  = 1'b0;
        wb_stall = 1'b0;
        wb_err  = 1'b0;
    endtask

    // Task to accept B response
    task automatic accept_b();
        bready = 1'b1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready = 1'b0;
        // Check and update expected state
        if (bvalid) begin
            if (exp_b_fifo.size() == 0) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: Unexpected B response");
            end
            b_entry_t exp = exp_b_fifo.pop_front();
            if (bid !== exp.id) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: B ID mismatch. Expected %0d, got %0d", exp.id, bid);
            end
            if (bresp !== exp.resp) begin
                $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: B RESP mismatch. Expected %0d, got %0d", exp.resp, bresp);
            end
        end
    endtask

    // Task to check reset values
    task automatic check_reset_values();
        if (awready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: awready not 0 after reset");
        if (wready !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wready not 0 after reset");
        if (bvalid !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: bvalid not 0 after reset");
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_cyc not 0 after reset");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: wb_stb not 0 after reset");
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        init_inputs();
        apply_reset();

        // [REQ_RESET] Test reset values
        check_reset_values();

        // [REQ_AXI_AW_CHANNEL] Test AW handshake with burst length zero
        $display("Test: AW handshake, burst length 0");
        drive_aw(6'h01, 28'h1000, 8'h00, 2'b01);
        // Check that filling flag is not set (no data expected)
        // AW FIFO should have one entry

        // [REQ_AXI_AW_CHANNEL] Test AW handshake with non-zero burst length
        $display("Test: AW handshake, burst length non-zero");
        drive_aw(6'h02, 28'h2000, 8'h03, 2'b01); // INCR burst, len=3 (4 beats)

        // [REQ_AXI_W_CHANNEL] Test W handshake
        $display("Test: W handshake, data beats");
        for (int i = 0; i < 4; i++) begin
            drive_w(32'hA0 + i, 4'hF, (i == 3));
        end

        // [REQ_FIFO_FILLING] Check that filling completed
        // Now we should have 1 AW entry (len=0) and 1 AW entry (len=3) and 4 W entries
        // Total: 2 AW, 4 W

        // [REQ_WB_TRANSACTION_START] and [REQ_WB_TRANSACTION_PROGRESS]
        // Process first transaction (len=0, single beat)
        $display("Test: WB transaction for first AW (len=0)");
        // Wait for WB cycle to start
        while (!wb_cyc) @(posedge clk);
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: stb not asserted with cyc");
        // Check address and data
        if (wb_addr !== 28'h1000) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch. Expected 28'h1000, got %0h", wb_addr);
        if (wb_data !== 32'hA0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch. Expected 32'hA0, got %0h", wb_data);
        if (wb_sel !== 4'hF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_sel mismatch. Expected 4'hF, got %0h", wb_sel);
        // Respond with ack
        wb_respond(1'b1, 1'b0, 1'b0);
        // Expect B response
        exp_b_fifo.push_back('{id: 6'h01, resp: 2'b00});
        accept_b();

        // Process second transaction (len=3, 4 beats)
        $display("Test: WB transaction for second AW (len=3)");
        for (int i = 0; i < 4; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            // Check address increment
            if (wb_addr !== (28'h2000 + i*4)) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wb_addr increment mismatch. Expected %0h, got %0h", 28'h2000 + i*4, wb_addr);
            if (wb_data !== (32'hA0 + i)) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_data mismatch. Expected %0h, got %0h", 32'hA0 + i, wb_data);
            // Respond with ack
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        // Expect B response
        exp_b_fifo.push_back('{id: 6'h02, resp: 2'b00});
        accept_b();

        // [REQ_WB_STALL] Test stall behavior
        $display("Test: WB stall");
        drive_aw(6'h03, 28'h3000, 8'h01, 2'b01); // 2 beats
        drive_w(32'hB0, 4'hF, 1'b0);
        drive_w(32'hB1, 4'hF, 1'b1);
        // First beat
        while (!wb_cyc || !wb_stb) @(posedge clk);
        // Assert stall
        wb_respond(1'b0, 1'b1, 1'b0);
        // Check that stb remains asserted
        @(posedge clk);
        if (wb_stb !== 1'b1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb deasserted during stall");
        // Release stall with ack
        wb_respond(1'b1, 1'b0, 1'b0);
        // Second beat
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h03, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test error response
        $display("Test: WB error");
        drive_aw(6'h04, 28'h4000, 8'h00, 2'b01);
        drive_w(32'hC0, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        // Assert error
        wb_respond(1'b0, 1'b0, 1'b1);
        // Check that cyc and stb are deasserted
        @(posedge clk);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        // Expect error response
        exp_b_fifo.push_back('{id: 6'h04, resp: 2'b10});
        accept_b();

        // [REQ_FIFO_FULL_BACKPRESSURE] Test backpressure
        $display("Test: FIFO full backpressure");
        // Fill AW FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_aw(6'h10 + i, 28'h5000 + i*4, 8'h00, 2'b01);
        end
        // Now AW FIFO should be full, awready should be 0
        awvalid = 1'b1;
        @(posedge clk);
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 0 when AW FIFO full");
        awvalid = 1'b0;
        // Fill W FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_w(32'hD0 + i, 4'hF, 1'b1);
        end
        // Now W FIFO should be full, wready should be 0
        wvalid = 1'b1;
        @(posedge clk);
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 0 when W FIFO full");
        wvalid = 1'b0;

        // Drain FIFOs and check responses
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
            exp_b_fifo.push_back('{id: 6'h10 + i, resp: 2'b00});
            accept_b();
        end

        // [REQ_AXI_B_CHANNEL] Test backpressure on B channel
        $display("Test: B channel backpressure");
        drive_aw(6'h20, 28'h6000, 8'h00, 2'b01);
        drive_w(32'hE0, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        // Don't accept B immediately
        repeat(5) @(posedge clk);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
        // Now accept
        exp_b_fifo.push_back('{id: 6'h20, resp: 2'b00});
        accept_b();

        // [REQ_RESET] Test reset during operation
        $display("Test: Reset during operation");
        drive_aw(6'h30, 28'h7000, 8'h01, 2'b01);
        drive_w(32'hF0, 4'hF, 1'b0);
        // Apply reset
        rst_n = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        repeat(2) @(posedge clk);
        check_reset_values();
        // Clear expected FIFOs
        exp_aw_fifo.delete();
        exp_w_fifo.delete();
        exp_b_fifo.delete();

        // [REQ_AXI_AW_CHANNEL] Test AW backpressure
        $display("Test: AW backpressure");
        awvalid = 1'b1;
        awid = 6'h40;
        awaddr = 28'h8000;
        awlen = 8'h00;
        awburst = 2'b01;
        @(posedge clk);
        if (awready !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not asserted when FIFO empty");
        awvalid = 1'b0;
        // Accept the AW
        exp_aw_fifo.push_back('{id: 6'h40, addr: 28'h8000, len: 8'h00, incr: 1'b1});

        // [REQ_AXI_W_CHANNEL] Test W backpressure
        $display("Test: W backpressure");
        wvalid = 1'b1;
        wdata = 32'hF0;
        wstrb = 4'hF;
        wlast = 1'b1;
        @(posedge clk);
        if (wready !== 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not asserted when FIFO empty");
        wvalid = 1'b0;
        exp_w_fifo.push_back('{data: 32'hF0, strb: 4'hF});

        // Complete the transaction
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h40, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test wb_ack after strobe
        $display("Test: WB ack after strobe");
        drive_aw(6'h50, 28'h9000, 8'h00, 2'b01);
        drive_w(32'hF1, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        // Deassert strobe by not having data? No, strobe is asserted until ack
        // Just give ack
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h50, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test error during cycle
        $display("Test: WB error during cycle");
        drive_aw(6'h60, 28'hA000, 8'h00, 2'b01);
        drive_w(32'hF2, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posege clk);
        // Assert error
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        // Check that cyc and stb are deasserted
        @(posedge clk);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after error");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after error");
        exp_b_fifo.push_back('{id: 6'h60, resp: 2'b10});
        accept_b();

        // [REQ_FIFO_FILLING] Test filling with increment
        $display("Test: Filling with increment");
        drive_aw(6'h70, 28'hB000, 8'h02, 2'b01); // 3 beats, INCR
        // Drive 3 data beats
        for (int i = 0; i < 3; i++) begin
            drive_w(32'hF3 + i, 4'hF, (i == 2));
        end
        // Process WB transactions
        for (int i = 0; i < 3; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            if (wb_addr !== (28'hB000 + i*4)) $fatal(1, "[REQ_FIFO_FILLING] FAIL: Address increment mismatch. Expected %0h, got %0h", 28'hB000 + i*4, wb_addr);
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h70, resp: 2'b00});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length zero
        $display("Test: AW burst length zero");
        drive_aw(6'h80, 28'hC000, 8'h00, 2'b01);
        drive_w(32'hF4, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h80, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B ID non-zero
        $display("Test: B ID non-zero");
        drive_aw(6'h3F, 28'hD000, 8'h00, 2'b01);
        drive_w(32'hF5, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h3F, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state clear
        $display("Test: Error state clear");
        drive_aw(6'h90, 28'hE000, 8'h00, 2'b01);
        drive_w(32'hF6, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b0, 1'b0, 1'b1);
        exp_b_fifo.push_back('{id: 6'h90, resp: 2'b10});
        accept_b();
        // Next transaction should work normally
        drive_aw(6'h91, 28'hE004, 8'h00, 2'b01);
        drive_w(32'hF7, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h91, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test neck advance
        $display("Test: Neck advance");
        drive_aw(6'hA0, 28'hF000, 8'h01, 2'b01); // 2 beats
        drive_w(32'hF8, 4'hF, 1'b0);
        drive_w(32'hF9, 4'hF, 1'b1);
        // First beat
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        // Second beat
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hA0, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test cycle end
        $display("Test: Cycle end");
        drive_aw(6'hB0, 28'h10000, 8'h00, 2'b01);
        drive_w(32'hFA, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        // After ack, cycle should end
        @(posedge clk);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: wb_cyc not deasserted after transaction complete");
        exp_b_fifo.push_back('{id: 6'hB0, resp: 2'b00});
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data zero
        $display("Test: W data zero");
        drive_aw(6'hC0, 28'h11000, 8'h00, 2'b01);
        drive_w(32'h00000000, 4'h0, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_data !== 32'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not zero");
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hC0, resp: 2'b00});
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data non-zero
        $display("Test: W data non-zero");
        drive_aw(6'hD0, 28'h12000, 8'h00, 2'b01);
        drive_w(32'hFFFFFFFF, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_data !== 32'hFFFFFFFF) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data not all ones");
        if (wb_sel !== 4'hF) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not all ones");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hD0, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test wb_addr non-zero
        $display("Test: wb_addr non-zero");
        drive_aw(6'hE0, 28'h1234567, 8'h00, 2'b01);
        drive_w(32'hFB, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_addr !== 28'h1234567) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_addr mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hE0, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test wb_data non-zero
        $display("Test: wb_data non-zero");
        drive_aw(6'hF0, 28'h13000, 8'h00, 2'b01);
        drive_w(32'hDEADBEEF, 4'hA, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_data !== 32'hDEADBEEF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_data mismatch");
        if (wb_sel !== 4'hA) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_sel mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hF0, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B success
        $display("Test: B success response");
        drive_aw(6'hFF, 28'h14000, 8'h00, 2'b01);
        drive_w(32'hFC, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hFF, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B error response
        $display("Test: B error response");
        drive_aw(6'hEE, 28'h15000, 8'h00, 2'b01);
        drive_w(32'hFD, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b0, 1'b0, 1'b1);
        exp_b_fifo.push_back('{id: 6'hEE, resp: 2'b10});
        accept_b();

        // [REQ_FIFO_FILLING] Test filling not full
        $display("Test: Filling not full");
        drive_aw(6'hDD, 28'h16000, 8'h01, 2'b01); // 2 beats
        // Drive only one beat, FIFO should not be full
        drive_w(32'hFE, 4'hF, 1'b0);
        // Check that awready and wready are still asserted
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: awready not asserted when FIFO not full");
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FILLING] FAIL: wready not asserted when FIFO not full");
        // Drive second beat
        drive_w(32'hFF, 4'hF, 1'b1);
        // Process
        for (int i = 0; i < 2; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'hDD, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_PROGRESS] Test no stall
        $display("Test: No stall");
        drive_aw(6'hCC, 28'h17000, 8'h00, 2'b01);
        drive_w(32'h100, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        // No stall, just ack
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hCC, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err during stb
        $display("Test: Error during stb");
        drive_aw(6'hBB, 28'h18000, 8'h00, 2'b01);
        drive_w(32'h101, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        // Assert err while stb is high
        wb_err = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_cyc not deasserted after err during stb");
        if (wb_stb !== 1'b0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: wb_stb not deasserted after err during stb");
        exp_b_fifo.push_back('{id: 6'hBB, resp: 2'b10});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW FIFO not full
        $display("Test: AW FIFO not full");
        // FIFO should be empty now
        if (awready !== 1'b1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not asserted when AW FIFO empty");
        drive_aw(6'hAA, 28'h19000, 8'h00, 2'b01);
        drive_w(32'h102, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'hAA, resp: 2'b00});
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W FIFO not full
        $display("Test: W FIFO not full");
        if (wready !== 1'b1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not asserted when W FIFO empty");
        drive_aw(6'h99, 28'h1A000, 8'h00, 2'b01);
        drive_w(32'h103, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h99, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B valid pending
        $display("Test: B valid pending");
        drive_aw(6'h88, 28'h1B000, 8'h00, 2'b01);
        drive_w(32'h104, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        // B valid should be asserted
        @(posedge clk);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted after transaction");
        exp_b_fifo.push_back('{id: 6'h88, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B backpressure
        $display("Test: B backpressure");
        drive_aw(6'h77, 28'h1C000, 8'h00, 2'b01);
        drive_w(32'h105, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        // Don't assert bready
        repeat(3) @(posedge clk);
        if (bvalid !== 1'b1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not held during backpressure");
        exp_b_fifo.push_back('{id: 6'h77, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test start condition
        $display("Test: WB start condition");
        // Drive AW without W
        drive_aw(6'h66, 28'h1D000, 8'h00, 2'b01);
        // WB should not start because no data
        repeat(5) @(posedge clk);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted without data");
        // Drive W
        drive_w(32'h106, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h66, resp: 2'b00});
        accept_b();

        // [REQ_WB_TRANSACTION_START] Test start condition with data first
        $display("Test: WB start condition with data first");
        drive_w(32'h107, 4'hF, 1'b1);
        // WB should not start because no address
        repeat(5) @(posedge clk);
        if (wb_cyc !== 1'b0) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: wb_cyc asserted without address");
        drive_aw(6'h55, 28'h1E000, 8'h00, 2'b01);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h55, resp: 2'b00});
        accept_b();

        // [REQ_FIFO_FILLING] Test filling last beat
        $display("Test: Filling last beat");
        drive_aw(6'h44, 28'h1F000, 8'h02, 2'b01); // 3 beats
        drive_w(32'h108, 4'hF, 1'b0);
        drive_w(32'h109, 4'hF, 1'b0);
        drive_w(32'h10A, 4'hF, 1'b1); // last beat
        // Process
        for (int i = 0; i < 3; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h44, resp: 2'b00});
        accept_b();

        // [REQ_FIFO_FILLING] Test filling active
        $display("Test: Filling active");
        drive_aw(6'h33, 28'h20000, 8'h01, 2'b01); // 2 beats
        // Drive first beat
        drive_w(32'h10B, 4'hF, 1'b0);
        // Filling should be active, awready should be 0 for new AW?
        // Actually, spec says filling flag is set, but AW FIFO can still accept if not full
        // Drive second beat
        drive_w(32'h10C, 4'hF, 1'b1);
        // Process
        for (int i = 0; i < 2; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h33, resp: 2'b00});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length non-zero
        $display("Test: AW burst length non-zero");
        drive_aw(6'h22, 28'h21000, 8'h03, 2'b01); // 4 beats
        for (int i = 0; i < 4; i++) begin
            drive_w(32'h10D + i, 4'hF, (i == 3));
        end
        for (int i = 0; i < 4; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h22, resp: 2'b00});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW burst length zero again
        $display("Test: AW burst length zero again");
        drive_aw(6'h11, 28'h22000, 8'h00, 2'b01);
        drive_w(32'h111, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h11, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state active
        $display("Test: err_state active");
        drive_aw(6'h00, 28'h23000, 8'h00, 2'b01);
        drive_w(32'h112, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b0, 1'b0, 1'b1);
        // err_state should be active, no new WB transaction
        drive_aw(6'h01, 28'h23004, 8'h00, 2'b01);
        drive_w(32'h113, 4'hF, 1'b1);
        // The new transaction should not start until error is cleared
        // But error is cleared when B response is accepted
        exp_b_fifo.push_back('{id: 6'h00, resp: 2'b10});
        accept_b();
        // Now new transaction should start
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h01, resp: 2'b00});
        accept_b();

        // [REQ_WB_ERROR_HANDLING] Test err_state clear
        $display("Test: err_state clear");
        // Already tested above, but explicit test
        drive_aw(6'h02, 28'h24000, 8'h00, 2'b01);
        drive_w(32'h114, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b0, 1'b0, 1'b1);
        exp_b_fifo.push_back('{id: 6'h02, resp: 2'b10});
        accept_b();
        // Next transaction should work
        drive_aw(6'h03, 28'h24004, 8'h00, 2'b01);
        drive_w(32'h115, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h03, resp: 2'b00});
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data and strb various patterns
        $display("Test: W data and strb patterns");
        drive_aw(6'h04, 28'h25000, 8'h00, 2'b01);
        drive_w(32'h12345678, 4'h3, 1'b1); // Only lower two bytes valid
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_data !== 32'h12345678) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_data mismatch");
        if (wb_sel !== 4'h3) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel mismatch");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h04, resp: 2'b00});
        accept_b();

        // [REQ_AXI_W_CHANNEL] Test W data with all strobes zero
        $display("Test: W data with all strobes zero");
        drive_aw(6'h05, 28'h26000, 8'h00, 2'b01);
        drive_w(32'h87654321, 4'h0, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        if (wb_sel !== 4'h0) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wb_sel not zero");
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h05, resp: 2'b00});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW with different burst types
        $display("Test: AW with FIXED burst");
        drive_aw(6'h06, 28'h27000, 8'h01, 2'b00); // FIXED burst
        drive_w(32'h200, 4'hF, 1'b0);
        drive_w(32'h201, 4'hF, 1'b1);
        // For FIXED, address should not increment
        for (int i = 0; i < 2; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            if (wb_addr !== 28'h27000) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Address incremented for FIXED burst");
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h06, resp: 2'b00});
        accept_b();

        // [REQ_AXI_AW_CHANNEL] Test AW with INCR burst
        $display("Test: AW with INCR burst");
        drive_aw(6'h07, 28'h28000, 8'h01, 2'b01); // INCR burst
        drive_w(32'h300, 4'hF, 1'b0);
        drive_w(32'h301, 4'hF, 1'b1);
        for (int i = 0; i < 2; i++) begin
            while (!wb_cyc || !wb_stb) @(posedge clk);
            if (wb_addr !== (28'h28000 + i*4)) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: Address not incremented for INCR burst");
            wb_respond(1'b1, 1'b0, 1'b0);
        end
        exp_b_fifo.push_back('{id: 6'h07, resp: 2'b00});
        accept_b();

        // [REQ_AXI_B_CHANNEL] Test B ID matching
        $display("Test: B ID matching");
        for (int i = 0; i < 5; i++) begin
            drive_aw(6'h10 + i, 28'h29000 + i*4, 8'h00, 2'b01);
            drive_w(32'h400 + i, 4'hF, 1'b1);
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
            exp_b_fifo.push_back('{id: 6'h10 + i, resp: 2'b00});
        end
        for (int i = 0; i < 5; i++) begin
            accept_b();
        end

        // [REQ_FIFO_FULL_BACKPRESSURE] Test aw_ready when space
        $display("Test: aw_ready when space");
        // FIFO should be empty
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 1 when FIFO empty");
        // Fill half
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            drive_aw(6'h20 + i, 28'h2A000 + i*4, 8'h00, 2'b01);
        end
        if (awready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 1 when FIFO not full");
        // Fill remaining
        for (int i = FIFO_DEPTH/2; i < FIFO_DEPTH; i++) begin
            drive_aw(6'h20 + i, 28'h2A000 + i*4, 8'h00, 2'b01);
        end
        // Now should be full
        awvalid = 1'b1;
        @(posedge clk);
        if (awready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not 0 when FIFO full");
        awvalid = 1'b0;
        // Drain
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_w(32'h500 + i, 4'hF, 1'b1);
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
            exp_b_fifo.push_back('{id: 6'h20 + i, resp: 2'b00});
            accept_b();
        end

        // [REQ_FIFO_FULL_BACKPRESSURE] Test w_ready when space
        $display("Test: w_ready when space");
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 1 when FIFO empty");
        // Fill half
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            drive_w(32'h600 + i, 4'hF, 1'b1);
        end
        if (wready !== 1'b1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 1 when FIFO not full");
        // Fill remaining
        for (int i = FIFO_DEPTH/2; i < FIFO_DEPTH; i++) begin
            drive_w(32'h600 + i, 4'hF, 1'b1);
        end
        // Now should be full
        wvalid = 1'b1;
        @(posedge clk);
        if (wready !== 1'b0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not 0 when FIFO full");
        wvalid = 1'b0;
        // Drain by providing addresses and processing
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_aw(6'h30 + i, 28'h2B000 + i*4, 8'h00, 2'b01);
            while (!wb_cyc || !wb_stb) @(posedge clk);
            wb_respond(1'b1, 1'b0, 1'b0);
            exp_b_fifo.push_back('{id: 6'h30 + i, resp: 2'b00});
            accept_b();
        end

        // [REQ_RESET] Test reset release
        $display("Test: Reset release");
        apply_reset();
        check_reset_values();
        // Verify operation after reset
        drive_aw(6'h40, 28'h2C000, 8'h00, 2'b01);
        drive_w(32'h700, 4'hF, 1'b1);
        while (!wb_cyc || !wb_stb) @(posedge clk);
        wb_respond(1'b1, 1'b0, 1'b0);
        exp_b_fifo.push_back('{id: 6'h40, resp: 2'b00});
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
