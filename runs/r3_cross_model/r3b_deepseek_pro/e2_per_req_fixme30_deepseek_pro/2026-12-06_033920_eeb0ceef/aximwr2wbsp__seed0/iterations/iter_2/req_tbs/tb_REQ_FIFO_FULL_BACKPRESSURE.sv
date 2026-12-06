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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for aw handshake");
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for w handshake");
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for wb_cyc and wb_stb");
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for bvalid");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after reset when FIFO empty");
        end
        // Drive one address beat and verify handshake
        drive_aw_beat(6'h01, 28'h000_0000, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted with space available");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted with data FIFO space available");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full");
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full");
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        complete_wb_transaction(1'b0);
        accept_b_response();

        // Now both awready and wready should be asserted (one slot free)
        @(posedge clk);
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after drain when space available");
        end
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after drain when space available");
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
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when full");
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when full");
        end

        // Drain all transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // After complete drain, both should be asserted
        @(posedge clk);
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after complete drain");
        end
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after complete drain");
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
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted during burst when data FIFO full");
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
        $finish;
    end

endmodule
