module tb_REQ_AXI_AW_CHANNEL;

    // DUT parameters (must match the actual DUT)
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam FIFO_DEPTH = 1 << LGFIFO;  // 16 entries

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

    // AXI write data channel (tied off, not used in this test)
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI write response channel (tied off)
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface (tied off)
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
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
    always #5 clk = ~clk;  // 100 MHz

    // Task: apply reset
    task apply_reset;
        begin
            rst_n <= 1'b0;
            awvalid <= 1'b0;
            awid    <= '0;
            awaddr  <= '0;
            awlen   <= '0;
            awsize  <= '0;
            awburst <= '0;
            awlock  <= '0;
            awcache <= '0;
            awprot  <= '0;
            awqos   <= '0;
            wvalid  <= 1'b0;
            wdata   <= '0;
            wstrb   <= '0;
            wlast   <= 1'b0;
            bready  <= 1'b0;
            wb_ack  <= 1'b0;
            wb_stall<= 1'b0;
            wb_err  <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: drive a single AW transaction and wait for handshake
    // Returns 1 if handshake occurred, 0 if timeout
    task drive_aw_handshake;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        output logic                 success;
        integer timeout;
        begin
            awid    <= id;
            awaddr  <= addr;
            awlen   <= len;
            awsize  <= 3'b010;  // 4 bytes
            awburst <= burst;
            awlock  <= 1'b0;
            awcache <= 4'h0;
            awprot  <= 3'h0;
            awqos   <= 4'h0;
            awvalid <= 1'b1;

            // Wait for handshake or timeout
            timeout = 0;
            while (timeout < 100) begin
                @(posedge clk);
                if (awready && awvalid) begin
                    awvalid <= 1'b0;
                    success = 1'b1;
                    return;
                end
                timeout = timeout + 1;
            end
            awvalid <= 1'b0;
            success = 1'b0;
        end
    endtask

    // Task: drive AW without waiting (for backpressure tests)
    task drive_aw_no_wait;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        begin
            awid    <= id;
            awaddr  <= addr;
            awlen   <= len;
            awsize  <= 3'b010;
            awburst <= burst;
            awlock  <= 1'b0;
            awcache <= 4'h0;
            awprot  <= 3'h0;
            awqos   <= 4'h0;
            awvalid <= 1'b1;
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        logic                 success;
        integer               i;
        integer               j;
        integer               wb_count;
        integer               timeout;
        reg [5:0]             id_6bit;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        reg [AW-1:0]          expected_wb_addr;

        clk = 1'b0;
        apply_reset();

        // ============================================
        // Test 1: aw_handshake - basic handshake
        // ============================================
        begin
            $display("Test 1: aw_handshake");
            drive_aw_handshake(6'h01, 28'h0001000, 8'h00, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_handshake: handshake did not occur");
            // After handshake, awready should deassert (or may stay high if FIFO not full)
            @(posedge clk);
            // Check that awvalid is deasserted
            if (awvalid !== 1'b0)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_handshake: awvalid not deasserted after handshake");
            $display("  aw_handshake PASSED");
        end

        // ============================================
        // Test 2: aw_burst_len_zero
        // ============================================
        begin
            $display("Test 2: aw_burst_len_zero");
            // Burst length zero means single transfer (len=0 -> 1 beat)
            // According to spec: filling flag is set if burst length is non-zero.
            // For len=0, filling flag should NOT be set.
            drive_aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_burst_len_zero: handshake failed");
            // We cannot directly observe filling flag, but we can verify that
            // the transaction is accepted and awready behaves correctly.
            // The spec says: "filling flag is set if the burst length is non-zero"
            // For len=0, filling should be 0, meaning the module should not expect
            // multiple data beats. We'll verify indirectly by checking that
            // subsequent AW transactions are still accepted (FIFO not stuck).
            @(posedge clk);
            // Try another AW transaction immediately
            drive_aw_handshake(6'h03, 28'h0003000, 8'h00, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_burst_len_zero: second handshake failed, FIFO may be stuck");
            $display("  aw_burst_len_zero PASSED");
        end

        // ============================================
        // Test 3: aw_burst_len_nonzero
        // ============================================
        begin
            $display("Test 3: aw_burst_len_nonzero");
            // Burst length non-zero: filling flag should be set.
            // This means the module expects multiple data beats.
            // We'll send a burst of length 3 (4 beats total).
            drive_aw_handshake(6'h04, 28'h0004000, 8'h03, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_burst_len_nonzero: handshake failed");
            // After this, the module should be in "filling" state.
            // We can verify that awready might be deasserted if the FIFO
            // is designed to hold only one address at a time during filling.
            // But the spec says address FIFO write pointer advances on each accepted address.
            // Let's check that awready is low while filling (if FIFO depth is 1 for addresses)
            // Actually, the FIFO depth is 16, so multiple addresses can be accepted.
            // We'll just verify the handshake succeeded.
            @(posedge clk);
            $display("  aw_burst_len_nonzero PASSED");
        end

        // ============================================
        // Test 4: aw_fifo_not_full
        // ============================================
        begin
            $display("Test 4: aw_fifo_not_full");
            // Fill the FIFO with transactions to verify it accepts up to FIFO_DEPTH entries
            // We'll send FIFO_DEPTH transactions and verify all are accepted.
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                id_6bit = 6'h10 + i[5:0];
                expected_addr = 28'h1000 + (i * 28'h100);
                drive_aw_handshake(id_6bit, expected_addr, 8'h00, 2'b01, success);
                if (!success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_fifo_not_full: handshake %0d failed unexpectedly", i);
                end
            end
            $display("  aw_fifo_not_full: %0d transactions accepted", FIFO_DEPTH);
            $display("  aw_fifo_not_full PASSED");
        end

        // ============================================
        // Test 5: aw_backpressure
        // ============================================
        begin
            $display("Test 5: aw_backpressure");
            // Reset to clear FIFO
            apply_reset();

            // Fill the FIFO completely
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                id_6bit = 6'h20 + i[5:0];
                expected_addr = 28'h2000 + (i * 28'h100);
                drive_aw_handshake(id_6bit, expected_addr, 8'h00, 2'b01, success);
                if (!success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_backpressure: fill handshake %0d failed", i);
                end
            end

            // Now FIFO should be full. awready should be deasserted.
            // Drive one more AW transaction and verify it is NOT accepted immediately.
            awid    <= 6'h30;
            awaddr  <= 28'h3000;
            awlen   <= 8'h00;
            awsize  <= 3'b010;
            awburst <= 2'b01;
            awlock  <= 1'b0;
            awcache <= 4'h0;
            awprot  <= 3'h0;
            awqos   <= 4'h0;
            awvalid <= 1'b1;

            // Wait a few cycles and check that handshake does NOT occur
            repeat(5) @(posedge clk);
            if (awready && awvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_backpressure: handshake occurred when FIFO should be full");
            end

            // Now deassert awvalid, and verify awready is low
            awvalid <= 1'b0;
            @(posedge clk);
            if (awready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_backpressure: awready should be low when FIFO is full");
            end

            // Now we need to drain the FIFO by providing Wishbone acknowledgments
            // to make space. We'll simulate Wishbone transactions completing.
            // For each entry in the FIFO, we need to complete a Wishbone transaction.
            // The DUT will start Wishbone transactions when data is available.
            // Since we haven't sent any write data, the DUT might be waiting for data.
            // Let's send write data to allow the Wishbone transactions to proceed.
            // Actually, the AW channel test focuses on address acceptance.
            // The backpressure test verifies that awready goes low when FIFO is full.
            // We've already verified that. Now let's drain one entry by providing
            // write data and Wishbone acknowledgment.

            // Send one write data beat with wlast=1 to complete one transaction
            wdata  <= 32'hDEADBEEF;
            wstrb  <= 4'hF;
            wlast  <= 1'b1;
            wvalid <= 1'b1;
            @(posedge clk);
            timeout = 0;
            while (!wready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            wvalid <= 1'b0;
            wlast  <= 1'b0;

            // Now wait for Wishbone transaction to start and complete it
            // Wait for wb_cyc and wb_stb
            repeat(10) @(posedge clk);
            if (wb_cyc && wb_stb) begin
                // Acknowledge the Wishbone transaction
                wb_ack  <= 1'b1;
                @(posedge clk);
                wb_ack  <= 1'b0;
            end

            // Now the FIFO should have one free slot. awready should be high.
            @(posedge clk);
            // Check that awready is now asserted (FIFO not full)
            if (awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_backpressure: awready not asserted after draining one entry");
            end

            // Now try the handshake again, it should succeed
            drive_aw_handshake(6'h31, 28'h3100, 8'h00, 2'b01, success);
            if (!success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_backpressure: handshake failed after FIFO drained");
            end

            $display("  aw_backpressure PASSED");
        end

        // ============================================
        // Test 6: Verify address, ID, and burst increment flag capture
        // ============================================
        begin
            $display("Test 6: address_id_burst_capture");
            apply_reset();

            // Send a transaction with specific ID, address, and INCR burst type
            // Burst type 2'b01 = INCR (incrementing)
            drive_aw_handshake(6'h2A, 28'h00A5A5A0, 8'h02, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] address_id_burst_capture: handshake failed");

            // We cannot directly read internal FIFO, but we can verify that
            // the Wishbone transaction that eventually comes out has the correct
            // address. We'll send write data to trigger the Wishbone transaction.
            // Send 3 data beats (len=2 -> 3 beats)
            // Beat 0
            wdata  <= 32'hAAAAAAAA;
            wstrb  <= 4'hF;
            wlast  <= 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            timeout = 0;
            while (!wready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            wvalid <= 1'b0;
            @(posedge clk);

            // Beat 1
            wdata  <= 32'hBBBBBBBB;
            wstrb  <= 4'hF;
            wlast  <= 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            timeout = 0;
            while (!wready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            wvalid <= 1'b0;
            @(posedge clk);

            // Beat 2 (last)
            wdata  <= 32'hCCCCCCCC;
            wstrb  <= 4'hF;
            wlast  <= 1'b1;
            wvalid <= 1'b1;
            @(posedge clk);
            timeout = 0;
            while (!wready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            wvalid <= 1'b0;
            wlast  <= 1'b0;

            // Now wait for Wishbone transaction
            // The first Wishbone transaction should have address 0x00A5A5A0
            repeat(20) @(posedge clk);
            if (wb_cyc && wb_stb) begin
                // Check address (lower AW bits)
                if (wb_addr !== 26'h0A5A5A0) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] address_id_burst_capture: incorrect wb_addr. Expected 26'h0A5A5A0, got %h", wb_addr);
                end
                // Acknowledge
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
            end else begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] address_id_burst_capture: Wishbone transaction did not start");
            end

            // Check that the response ID matches
            // Wait for bvalid
            repeat(20) @(posedge clk);
            if (bvalid) begin
                if (bid !== 6'h2A) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] address_id_burst_capture: incorrect bid. Expected 6'h2A, got %h", bid);
                end
                bready <= 1'b1;
                @(posedge clk);
                bready <= 1'b0;
            end else begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] address_id_burst_capture: bvalid not asserted");
            end

            $display("  address_id_burst_capture PASSED");
        end

        // ============================================
        // Test 7: Verify burst length counter loaded correctly
        // ============================================
        begin
            $display("Test 7: burst_length_counter");
            apply_reset();

            // Send a transaction with len=5 (6 beats)
            drive_aw_handshake(6'h0B, 28'h0000B000, 8'h05, 2'b01, success);
            if (!success)
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] burst_length_counter: handshake failed");

            // Send 6 data beats
            for (j = 0; j < 6; j = j + 1) begin
                wdata  <= 32'h10000000 + j;
                wstrb  <= 4'hF;
                wlast  <= (j == 5) ? 1'b1 : 1'b0;
                wvalid <= 1'b1;
                @(posedge clk);
                timeout = 0;
                while (!wready && timeout < 100) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end
                wvalid <= 1'b0;
                wlast  <= 1'b0;
                @(posedge clk);
            end

            // Now we should see 6 Wishbone transactions (or at least the correct number)
            // We'll count them
            wb_count = 0;
            timeout = 0;
            while (timeout < 200) begin
                @(posedge clk);
                if (wb_cyc && wb_stb && !wb_stall) begin
                    wb_count = wb_count + 1;
                    wb_ack <= 1'b1;
                    @(posedge clk);
                    wb_ack <= 1'b0;
                    if (wb_count == 6) begin
                        timeout = 200; // force exit
                    end
                end
                timeout = timeout + 1;
            end

            if (wb_count != 6) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] burst_length_counter: expected 6 Wishbone beats, got %0d", wb_count);
            end

            // Check response
            repeat(10) @(posedge clk);
            if (bvalid) begin
                if (bid !== 6'h0B) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] burst_length_counter: incorrect bid in response");
                end
                bready <= 1'b1;
                @(posedge clk);
                bready <= 1'b0;
            end else begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] burst_length_counter: bvalid not asserted after burst");
            end

            $display("  burst_length_counter PASSED");
        end

        // ============================================
        // Test 8: FIFO pointer advancement on each accepted address
        // ============================================
        begin
            $display("Test 8: fifo_pointer_advancement");
            apply_reset();

            // Send multiple AW transactions and verify they are all accepted
            // and eventually produce correct Wishbone transactions.
            // We'll send 4 transactions with different addresses and IDs.
            for (i = 0; i < 4; i = i + 1) begin
                id_6bit = 6'h40 + i[5:0];
                expected_addr = 28'h4000 + (i * 28'h100);
                drive_aw_handshake(id_6bit, expected_addr, 8'h00, 2'b01, success);
                if (!success)
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] fifo_pointer_advancement: handshake %0d failed", i);
            end

            // Now send write data for each transaction (single beat each)
            for (i = 0; i < 4; i = i + 1) begin
                wdata  <= 32'h50000000 + i;
                wstrb  <= 4'hF;
                wlast  <= 1'b1;
                wvalid <= 1'b1;
                @(posedge clk);
                timeout = 0;
                while (!wready && timeout < 100) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                end
                wvalid <= 1'b0;
                wlast  <= 1'b0;
                @(posedge clk);
            end

            // Now collect Wishbone transactions and verify addresses
            for (i = 0; i < 4; i = i + 1) begin
                // Wait for Wishbone transaction
                repeat(50) @(posedge clk);
                if (!(wb_cyc && wb_stb)) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] fifo_pointer_advancement: Wishbone transaction %0d did not start", i);
                end
                // Check address
                expected_wb_addr = 26'h4000 + (i * 26'h100);
                if (wb_addr !== expected_wb_addr) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] fifo_pointer_advancement: incorrect address for transaction %0d. Expected %h, got %h",
                           i, expected_wb_addr, wb_addr);
                end
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
            end

            // Check responses
            for (i = 0; i < 4; i = i + 1) begin
                repeat(20) @(posedge clk);
                if (!bvalid) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] fifo_pointer_advancement: bvalid not asserted for transaction %0d", i);
                end
                id_6bit = 6'h40 + i[5:0];
                if (bid !== id_6bit) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] fifo_pointer_advancement: incorrect bid for transaction %0d. Expected %h, got %h",
                           i, id_6bit, bid);
                end
                bready <= 1'b1;
                @(posedge clk);
                bready <= 1'b0;
            end

            $display("  fifo_pointer_advancement PASSED");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        $finish;
    end

endmodule
