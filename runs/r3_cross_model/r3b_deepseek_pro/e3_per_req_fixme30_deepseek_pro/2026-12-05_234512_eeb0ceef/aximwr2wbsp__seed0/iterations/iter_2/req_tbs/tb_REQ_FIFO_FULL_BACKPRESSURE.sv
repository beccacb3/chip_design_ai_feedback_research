module tb_REQ_FIFO_FULL_BACKPRESSURE;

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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for awready");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for wready");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for Wishbone cycle");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for bvalid");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after reset when FIFO has space");
        end
        $display("Test 1 PASSED: awready is high when FIFO has space");

        // ============================================================
        // Test 2: w_ready_when_space
        // Verify wready is high after reset when FIFOs are empty
        // ============================================================
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after reset when FIFO has space");
        end
        $display("Test 2 PASSED: wready is high when FIFO has space");

        // ============================================================
        // Test 3: aw_fifo_full
        // Fill address FIFO until awready deasserts
        // ============================================================
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO to capacity (only %0d entries, expected at least %0d)", aw_count, FIFO_DEPTH);
        end
        // awready should be low when FIFO is full
        if (awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after draining address FIFO");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO to capacity (only %0d entries, expected at least %0d)", w_count, FIFO_DEPTH);
        end
        // wready should be low when FIFO is full
        if (wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full");
        end
        $display("Test 4 PASSED: wready deasserted after filling data FIFO (%0d entries)", w_count);

        // Drain Wishbone to free data FIFO
        drain_all(w_count);

        // Verify wready is high again
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after draining data FIFO");
        end
        $display("Test 4b PASSED: wready reasserted after draining data FIFO");

        // ============================================================
        // Test 5: Combined backpressure - fill both FIFOs
        // ============================================================
        apply_reset;

        // Fill address FIFO
        fill_aw_fifo(aw_count);
        if (aw_count < FIFO_DEPTH) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in combined test");
        end

        // awready should be low
        if (awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test)");
        end

        // Now provide data for some addresses to partially fill data FIFO
        fill_w_fifo(aw_count, w_count);

        // Now both FIFOs might be full or near full
        // Verify that awready is still low (address FIFO should still be full)
        if (awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test after data fill)");
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        drain_one_wb();
        drain_one_bresp();

        // Now one slot should be free in both FIFOs
        // awready and wready should be high again
        repeat(2) @(posedge clk);
        if (!awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after freeing one address FIFO slot");
        end
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after freeing one data FIFO slot");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO in edge case test");
        end

        // wready should be low
        if (wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full (edge case)");
        end

        // awready should still be high if address FIFO has space
        // (We only wrote one address, so address FIFO should have space)
        if (!awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high when only data FIFO is full");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in edge case test 2");
        end

        // awready should be low
        if (awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (edge case 2)");
        end

        // wready should still be high if data FIFO has space
        // (We haven't written any data yet)
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high when only address FIFO is full");
        end
        $display("Test 7 PASSED: wready remains high when only address FIFO is full");

        // Provide data for all addresses and drain
        fill_w_fifo(aw_count, w_count);
        drain_all(w_count);

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        $finish;
    end

endmodule
