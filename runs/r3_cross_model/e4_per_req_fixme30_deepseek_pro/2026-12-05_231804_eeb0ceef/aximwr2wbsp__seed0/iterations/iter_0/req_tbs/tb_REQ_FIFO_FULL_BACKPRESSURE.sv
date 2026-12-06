module tb_REQ_FIFO_FULL_BACKPRESSURE;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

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

    // Task to apply reset
    task apply_reset();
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

    // Task to drive a single AXI write address beat
    task drive_aw_beat(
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
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        while (!awready) @(posedge clk);
        awvalid <= 1'b0;
    endtask

    // Task to drive a single AXI write data beat
    task drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input last
    );
        wdata <= data;
        wstrb <= strb;
        wlast <= last;
        wvalid <= 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid <= 1'b0;
    endtask

    // Task to accept a Wishbone transaction (acknowledge)
    task accept_wb_transaction();
        // Wait for wb_cyc and wb_stb
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        // Respond with ack, no stall, no error
        wb_ack  <= 1'b1;
        wb_stall <= 1'b0;
        wb_err  <= 1'b0;
        @(posedge clk);
        wb_ack  <= 1'b0;
    endtask

    // Task to accept a B response
    task accept_b_response();
        while (!bvalid) @(posedge clk);
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;
    endtask

    // Task to fill the address FIFO completely
    // Returns the number of entries pushed
    task automatic fill_aw_fifo(
        output int pushed_count
    );
        int i;
        pushed_count = 0;
        // Push transactions until awready deasserts
        for (i = 0; i < FIFO_DEPTH + 2; i++) begin
            // Check awready before driving
            if (awready) begin
                drive_aw_beat(
                    .id   (6'(i)),
                    .addr (28'(i * 4)),
                    .len  (8'h00),  // single beat burst
                    .size (3'h2),   // 4 bytes
                    .burst(2'h1)    // INCR
                );
                pushed_count++;
            end else begin
                break;
            end
        end
    endtask

    // Task to fill the data FIFO completely
    // Returns the number of entries pushed
    task automatic fill_w_fifo(
        output int pushed_count
    );
        int i;
        pushed_count = 0;
        for (i = 0; i < FIFO_DEPTH + 2; i++) begin
            if (wready) begin
                drive_w_beat(
                    .data(32'(i * 16)),
                    .strb(4'hF),
                    .last(1'b0)
                );
                pushed_count++;
            end else begin
                break;
            end
        end
    endtask

    // Task to drain all pending Wishbone transactions
    task drain_wb_transactions(int count);
        int i;
        for (i = 0; i < count; i++) begin
            accept_wb_transaction();
        end
    endtask

    // Task to drain all pending B responses
    task drain_b_responses(int count);
        int i;
        for (i = 0; i < count; i++) begin
            accept_b_response();
        end
    endtask

    // ============================================================
    // Test: aw_fifo_full
    // Description: Verify that awready is deasserted when the
    // address FIFO is full, preventing overflow.
    // ============================================================
    task test_aw_fifo_full();
        int pushed_aw;
        int pushed_w;
        int i;
        $display("Running test_aw_fifo_full...");

        // Fill the address FIFO
        fill_aw_fifo(pushed_aw);
        $display("Pushed %0d address beats before awready deasserted", pushed_aw);

        // Verify that awready is now low (FIFO full)
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 0 when address FIFO is full, got %b", awready);
        end

        // Attempt another address beat - should not be accepted
        awid    <= 6'hFF;
        awaddr  <= 28'hFFFF;
        awlen   <= 8'h00;
        awsize  <= 3'h2;
        awburst <= 2'h1;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        // awready should remain low, so transaction should not complete
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready unexpectedly high when FIFO full");
        end
        awvalid <= 1'b0;

        // Now drain some Wishbone transactions to free address FIFO space
        // We need to also provide data for the pending address transactions
        // First, fill data FIFO with enough beats to match address beats
        // (each address beat is a single-beat burst, so needs 1 data beat)
        for (i = 0; i < pushed_aw; i++) begin
            if (wready) begin
                drive_w_beat(
                    .data(32'(i * 100)),
                    .strb(4'hF),
                    .last(1'b1)  // last beat for single-beat burst
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly while feeding data for address FIFO drain");
            end
        end

        // Drain Wishbone transactions
        drain_wb_transactions(pushed_aw);
        // Drain B responses
        drain_b_responses(pushed_aw);

        // Now awready should be high again
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 1 after draining FIFO, got %b", awready);
        end

        $display("test_aw_fifo_full PASSED");
    endtask

    // ============================================================
    // Test: w_fifo_full
    // Description: Verify that wready is deasserted when the
    // data FIFO is full, preventing overflow.
    // ============================================================
    task test_w_fifo_full();
        int pushed_w;
        int i;
        $display("Running test_w_fifo_full...");

        // Fill the data FIFO
        fill_w_fifo(pushed_w);
        $display("Pushed %0d data beats before wready deasserted", pushed_w);

        // Verify that wready is now low (FIFO full)
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 0 when data FIFO is full, got %b", wready);
        end

        // Attempt another data beat - should not be accepted
        wdata <= 32'hDEADBEEF;
        wstrb <= 4'hF;
        wlast <= 1'b0;
        wvalid <= 1'b1;
        @(posedge clk);
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready unexpectedly high when FIFO full");
        end
        wvalid <= 1'b0;

        // Drain data FIFO by providing address and completing Wishbone transactions
        // We need to push address beats first
        for (i = 0; i < pushed_w; i++) begin
            if (awready) begin
                drive_aw_beat(
                    .id   (6'(i)),
                    .addr (28'(i * 4)),
                    .len  (8'h00),
                    .size (3'h2),
                    .burst(2'h1)
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted unexpectedly while feeding address for data FIFO drain");
            end
        end

        // Drain Wishbone transactions
        drain_wb_transactions(pushed_w);
        // Drain B responses
        drain_b_responses(pushed_w);

        // Now wready should be high again
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 1 after draining FIFO, got %b", wready);
        end

        $display("test_w_fifo_full PASSED");
    endtask

    // ============================================================
    // Test: aw_ready_when_space
    // Description: Verify that awready is asserted when there is
    // space in the address FIFO.
    // ============================================================
    task test_aw_ready_when_space();
        int pushed_aw;
        int i;
        $display("Running test_aw_ready_when_space...");

        // After reset, awready should be high (FIFO empty)
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 1 after reset (FIFO empty), got %b", awready);
        end

        // Push a few address beats, but not fill completely
        for (i = 0; i < 3; i++) begin
            if (!awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted prematurely at beat %0d", i);
            end
            drive_aw_beat(
                .id   (6'(i)),
                .addr (28'(i * 4)),
                .len  (8'h00),
                .size (3'h2),
                .burst(2'h1)
            );
        end

        // awready should still be high (FIFO not full)
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 1 when FIFO has space, got %b", awready);
        end

        // Drain by providing data and completing Wishbone transactions
        for (i = 0; i < 3; i++) begin
            if (wready) begin
                drive_w_beat(
                    .data(32'(i * 100)),
                    .strb(4'hF),
                    .last(1'b1)
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly");
            end
        end
        drain_wb_transactions(3);
        drain_b_responses(3);

        $display("test_aw_ready_when_space PASSED");
    endtask

    // ============================================================
    // Test: w_ready_when_space
    // Description: Verify that wready is asserted when there is
    // space in the data FIFO.
    // ============================================================
    task test_w_ready_when_space();
        int i;
        $display("Running test_w_ready_when_space...");

        // After reset, wready should be high (FIFO empty)
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 1 after reset (FIFO empty), got %b", wready);
        end

        // Push a few data beats, but not fill completely
        for (i = 0; i < 3; i++) begin
            if (!wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted prematurely at beat %0d", i);
            end
            drive_w_beat(
                .data(32'(i * 16)),
                .strb(4'hF),
                .last(1'b0)
            );
        end

        // wready should still be high (FIFO not full)
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 1 when FIFO has space, got %b", wready);
        end

        // Drain by providing address and completing Wishbone transactions
        for (i = 0; i < 3; i++) begin
            if (awready) begin
                drive_aw_beat(
                    .id   (6'(i)),
                    .addr (28'(i * 4)),
                    .len  (8'h00),
                    .size (3'h2),
                    .burst(2'h1)
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted unexpectedly");
            end
        end
        drain_wb_transactions(3);
        drain_b_responses(3);

        $display("test_w_ready_when_space PASSED");
    endtask

    // ============================================================
    // Test: aw_fifo_full_with_burst
    // Description: Verify backpressure on awready when address FIFO
    // is full during a burst transaction.
    // ============================================================
    task test_aw_fifo_full_with_burst();
        int pushed_aw;
        int i;
        $display("Running test_aw_fifo_full_with_burst...");

        // Fill address FIFO with single-beat bursts
        fill_aw_fifo(pushed_aw);
        $display("Pushed %0d address beats for burst test", pushed_aw);

        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 0 when address FIFO is full (burst test)");
        end

        // Attempt a multi-beat burst address - should be stalled
        awid    <= 6'hAA;
        awaddr  <= 28'h1000;
        awlen   <= 8'h03;  // 4-beat burst
        awsize  <= 3'h2;
        awburst <= 2'h1;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready unexpectedly high during burst when FIFO full");
        end
        awvalid <= 1'b0;

        // Drain to free space
        for (i = 0; i < pushed_aw; i++) begin
            if (wready) begin
                drive_w_beat(
                    .data(32'(i * 100)),
                    .strb(4'hF),
                    .last(1'b1)
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted unexpectedly during burst drain");
            end
        end
        drain_wb_transactions(pushed_aw);
        drain_b_responses(pushed_aw);

        // Now awready should be high
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 1 after draining FIFO (burst test)");
        end

        $display("test_aw_fifo_full_with_burst PASSED");
    endtask

    // ============================================================
    // Test: w_fifo_full_with_burst
    // Description: Verify backpressure on wready when data FIFO
    // is full during a burst transaction.
    // ============================================================
    task test_w_fifo_full_with_burst();
        int pushed_w;
        int i;
        $display("Running test_w_fifo_full_with_burst...");

        // Fill data FIFO
        fill_w_fifo(pushed_w);
        $display("Pushed %0d data beats for burst test", pushed_w);

        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 0 when data FIFO is full (burst test)");
        end

        // Attempt another data beat - should be stalled
        wdata <= 32'hCAFEBABE;
        wstrb <= 4'hF;
        wlast <= 1'b0;
        wvalid <= 1'b1;
        @(posedge clk);
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready unexpectedly high during burst when FIFO full");
        end
        wvalid <= 1'b0;

        // Drain to free space
        for (i = 0; i < pushed_w; i++) begin
            if (awready) begin
                drive_aw_beat(
                    .id   (6'(i)),
                    .addr (28'(i * 4)),
                    .len  (8'h00),
                    .size (3'h2),
                    .burst(2'h1)
                );
            end else begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted unexpectedly during burst drain");
            end
        end
        drain_wb_transactions(pushed_w);
        drain_b_responses(pushed_w);

        // Now wready should be high
        if (wready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 1 after draining FIFO (burst test)");
        end

        $display("test_w_fifo_full_with_burst PASSED");
    endtask

    // ============================================================
    // Test: simultaneous_aw_w_backpressure
    // Description: Verify that both awready and wready can be
    // deasserted independently when their respective FIFOs are full.
    // ============================================================
    task test_simultaneous_aw_w_backpressure();
        int pushed_aw;
        int pushed_w;
        int i;
        $display("Running test_simultaneous_aw_w_backpressure...");

        // Fill address FIFO
        fill_aw_fifo(pushed_aw);
        $display("Pushed %0d address beats", pushed_aw);

        // Fill data FIFO
        fill_w_fifo(pushed_w);
        $display("Pushed %0d data beats", pushed_w);

        // Both should be deasserted
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready should be 0 when address FIFO full (simultaneous)");
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready should be 0 when data FIFO full (simultaneous)");
        end

        // Attempt both address and data beats simultaneously
        awid    <= 6'hBB;
        awaddr  <= 28'h2000;
        awlen   <= 8'h00;
        awsize  <= 3'h2;
        awburst <= 2'h1;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;

        wdata <= 32'hFEEDFACE;
        wstrb <= 4'hF;
        wlast <= 1'b0;
        wvalid <= 1'b1;

        @(posedge clk);
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready unexpectedly high during simultaneous backpressure");
        end
        if (wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready unexpectedly high during simultaneous backpressure");
        end

        awvalid <= 1'b0;
        wvalid  <= 1'b0;

        // Drain address FIFO first by providing data and completing transactions
        for (i = 0; i < pushed_aw; i++) begin
            if (wready) begin
                drive_w_beat(
                    .data(32'(i * 100)),
                    .strb(4'hF),
                    .last(1'b1)
                );
            end else begin
                // wready might be low if data FIFO is still full
                // We need to drain some data FIFO entries first
                // Actually, we already filled data FIFO, so wready is low.
                // We need to drain Wishbone transactions to free both FIFOs.
                // But Wishbone transactions require both address and data.
                // This is a deadlock if we don't have matching address/data.
                // The DUT should handle this by not allowing such deadlock
                // through proper FIFO management.
                // For this test, we'll drain some data FIFO by providing
                // address beats (which we can't because awready is low).
                // This demonstrates the independent backpressure.
                // Let's just verify the backpressure and then reset.
                $display("Note: Both FIFOs full, demonstrating independent backpressure");
                break;
            end
        end

        // Since we can't easily drain without deadlock in this specific test,
        // we'll apply reset to clean up for subsequent tests.
        apply_reset();

        $display("test_simultaneous_aw_w_backpressure PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Apply initial reset
        apply_reset();

        // Run all tests
        test_aw_ready_when_space();
        apply_reset();

        test_w_ready_when_space();
        apply_reset();

        test_aw_fifo_full();
        apply_reset();

        test_w_fifo_full();
        apply_reset();

        test_aw_fifo_full_with_burst();
        apply_reset();

        test_w_fifo_full_with_burst();
        apply_reset();

        test_simultaneous_aw_w_backpressure();

        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        $finish;
    end

endmodule
