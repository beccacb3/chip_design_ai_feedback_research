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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be high after reset when FIFO has space");
        end
        $display("Test 1 PASSED: awready is high when FIFO has space");

        // ------------------------------------------------------------
        // Test 2: w_ready_when_space
        // Verify wready is high after reset when FIFOs are empty
        // ------------------------------------------------------------
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] wready should be high after reset when FIFO has space");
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be low when address FIFO is full");
            end
            $display("Test 3 PASSED: awready deasserted after filling address FIFO (%0d entries)", aw_count);
        end else begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] Could not fill address FIFO to capacity (only %0d entries)", aw_count);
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly while providing data for address FIFO drain");
            end
        end

        // Now drain Wishbone transactions
        drain_wb(aw_count);
        // Drain B responses
        drain_bresp(aw_count);

        // Verify awready is high again after drain
        if (!awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be high after draining address FIFO");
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be low when data FIFO is full");
            end
            $display("Test 4 PASSED: wready deasserted after filling data FIFO (%0d entries)", w_count);
        end else begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill data FIFO to capacity (only %0d entries)", w_count);
        end

        // Drain Wishbone to free data FIFO
        drain_wb(w_count);
        drain_bresp(w_count);

        // Verify wready is high again
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be high after draining data FIFO");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Could not fill address FIFO in combined test");
        end

        // awready should be low
        if (awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] awready should be low when address FIFO is full (combined test)");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be low when address FIFO is full (combined test after data fill)");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be high after freeing one address FIFO slot");
        end
        if (!wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] wready should be high after freeing one data FIFO slot");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_ACKPRESSURE] Could not fill data FIFO in edge case test");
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
        for (i = 0; i < aw_count; i = i + 1) begin
            if (wready) begin
                drive_w_beat(32'(i), 4'hF, (i == aw_count-1) ? 1'b1 : 1'b0);
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly while providing data for address FIFO drain (edge case 2)");
            end
        end
        drain_wb(aw_count);
        drain_bresp(aw_count);

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        $finish;
    end

endmodule
