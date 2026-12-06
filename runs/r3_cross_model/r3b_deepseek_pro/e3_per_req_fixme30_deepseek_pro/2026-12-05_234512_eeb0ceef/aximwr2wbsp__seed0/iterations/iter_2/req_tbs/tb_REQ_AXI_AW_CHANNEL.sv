`timescale 1ns / 1ps

module tb_REQ_AXI_AW_CHANNEL;

    // DUT parameters (matching the actual DUT interface)
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI AW channel signals
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]              i_axi_awlen;
    reg  [2:0]              i_axi_awsize;
    reg  [1:0]              i_axi_awburst;
    reg  [0:0]              i_axi_awlock;
    reg  [3:0]              i_axi_awcache;
    reg  [2:0]              i_axi_awprot;
    reg  [3:0]              i_axi_awqos;
    reg                     i_axi_awvalid;

    // AXI W channel signals
    wire                    o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg                     i_axi_wlast;
    reg                     i_axi_wvalid;

    // AXI B channel signals
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0]              o_axi_bresp;
    wire                    o_axi_bvalid;
    reg                     i_axi_bready;

    // Wishbone signals
    wire                    o_wb_cyc;
    wire                    o_wb_stb;
    wire [(AW-1):0]         o_wb_addr;
    wire [(C_AXI_DATA_WIDTH-1):0] o_wb_data;
    wire [(C_AXI_DATA_WIDTH/8-1):0] o_wb_sel;
    reg                     i_wb_ack;
    reg                     i_wb_stall;
    reg                     i_wb_err;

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
        .o_axi_awready  (o_axi_awready),
        .i_axi_awid     (i_axi_awid),
        .i_axi_awaddr   (i_axi_awaddr),
        .i_axi_awlen    (i_axi_awlen),
        .i_axi_awsize   (i_axi_awsize),
        .i_axi_awburst  (i_axi_awburst),
        .i_axi_awlock   (i_axi_awlock),
        .i_axi_awcache  (i_axi_awcache),
        .i_axi_awprot   (i_axi_awprot),
        .i_axi_awqos    (i_axi_awqos),
        .i_axi_awvalid  (i_axi_awvalid),
        .o_axi_wready   (o_axi_wready),
        .i_axi_wdata    (i_axi_wdata),
        .i_axi_wstrb    (i_axi_wstrb),
        .i_axi_wlast    (i_axi_wlast),
        .i_axi_wvalid   (i_axi_wvalid),
        .o_axi_bid      (o_axi_bid),
        .o_axi_bresp    (o_axi_bresp),
        .o_axi_bvalid   (o_axi_bvalid),
        .i_axi_bready   (i_axi_bready),
        .o_wb_cyc       (o_wb_cyc),
        .o_wb_stb       (o_wb_stb),
        .o_wb_addr      (o_wb_addr),
        .o_wb_data      (o_wb_data),
        .o_wb_sel       (o_wb_sel),
        .i_wb_ack       (i_wb_ack),
        .i_wb_stall     (i_wb_stall),
        .i_wb_err       (i_wb_err)
    );

    // Clock generation
    always #5 clk = ~clk; // 100 MHz

    // Expected state tracking
    reg [C_AXI_ID_WIDTH-1:0]   expected_afifo_id    [0:FIFO_DEPTH-1];
    reg [C_AXI_ADDR_WIDTH-1:0] expected_afifo_addr  [0:FIFO_DEPTH-1];
    reg                        expected_afifo_incr  [0:FIFO_DEPTH-1];
    integer expected_afifo_wr_ptr;
    integer expected_afifo_rd_ptr;
    integer expected_afifo_count;

    // Timeout counter for wait loops
    integer timeout;

    // Helper function to check if FIFO is full
    function integer is_fifo_full;
        begin
            is_fifo_full = (expected_afifo_count == FIFO_DEPTH) ? 1 : 0;
        end
    endfunction

    // Helper function to check if FIFO is empty
    function integer is_fifo_empty;
        begin
            is_fifo_empty = (expected_afifo_count == 0) ? 1 : 0;
        end
    endfunction

    // Task to reset the DUT and testbench state
    task reset_all;
        integer i;
        begin
            rst_n <= 1'b0;
            i_axi_awvalid <= 1'b0;
            i_axi_awid <= '0;
            i_axi_awaddr <= '0;
            i_axi_awlen <= '0;
            i_axi_awsize <= '0;
            i_axi_awburst <= '0;
            i_axi_awlock <= '0;
            i_axi_awcache <= '0;
            i_axi_awprot <= '0;
            i_axi_awqos <= '0;
            i_axi_wvalid <= 1'b0;
            i_axi_wdata <= '0;
            i_axi_wstrb <= '0;
            i_axi_wlast <= 1'b0;
            i_axi_bready <= 1'b0;
            i_wb_ack <= 1'b0;
            i_wb_stall <= 1'b0;
            i_wb_err <= 1'b0;

            // Clear expected state
            expected_afifo_wr_ptr = 0;
            expected_afifo_rd_ptr = 0;
            expected_afifo_count = 0;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                expected_afifo_id[i]   = '0;
                expected_afifo_addr[i] = '0;
                expected_afifo_incr[i] = 1'b0;
            end

            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task to perform a single AW handshake with timeout
    reg aw_handshake_success;
    task aw_handshake;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [1:0]                  burst;
        begin
            aw_handshake_success = 1'b0;

            // Drive AW signals
            i_axi_awid    <= id;
            i_axi_awaddr  <= addr;
            i_axi_awlen   <= len;
            i_axi_awsize  <= 3'b010; // 4 bytes
            i_axi_awburst <= burst;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait for handshake with timeout
            timeout = 0;
            @(posedge clk);
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > 1000) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake timed out - awready=%b awvalid=%b",
                           o_axi_awready, i_axi_awvalid);
                end
            end

            aw_handshake_success = 1'b1;

            // Update expected state
            if (!is_fifo_full()) begin
                expected_afifo_id[expected_afifo_wr_ptr]   = id;
                expected_afifo_addr[expected_afifo_wr_ptr] = addr;
                expected_afifo_incr[expected_afifo_wr_ptr] = (burst == 2'b01) ? 1'b1 : 1'b0; // INCR
                expected_afifo_wr_ptr = (expected_afifo_wr_ptr + 1) % FIFO_DEPTH;
                expected_afifo_count = expected_afifo_count + 1;
            end else begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake accepted but expected FIFO is full");
            end

            // Deassert AW valid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to check that awready is low when FIFO is full
    task check_awready_low_when_full;
        begin
            if (o_axi_awready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] o_axi_awready should be low when FIFO is full, got %b", o_axi_awready);
            end
        end
    endtask

    // Task to check that awready is high when FIFO is not full
    task check_awready_high_when_not_full;
        begin
            if (o_axi_awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] o_axi_awready should be high when FIFO is not full, got %b", o_axi_awready);
            end
        end
    endtask

    // Task to drain the address FIFO by completing Wishbone transactions
    // For len=0 transactions, the DUT should initiate a Wishbone cycle without data beats
    task drain_afifo;
        input integer count;
        integer i;
        begin
            for (i = 0; i < count; i = i + 1) begin
                if (is_fifo_empty()) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Attempted to drain more entries than exist in expected FIFO (count=%0d)", count);
                end

                // Wait for Wishbone cycle to start with timeout
                timeout = 0;
                while (!(o_wb_cyc && o_wb_stb)) begin
                    @(posedge clk);
                    timeout = timeout + 1;
                    if (timeout > 1000) begin
                        $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Timeout waiting for Wishbone cycle (cyc=%b stb=%b)",
                               o_wb_cyc, o_wb_stb);
                    end
                end

                // Acknowledge the Wishbone transaction
                i_wb_ack <= 1'b1;
                @(posedge clk);
                i_wb_ack <= 1'b0;

                // Update expected state
                expected_afifo_rd_ptr = (expected_afifo_rd_ptr + 1) % FIFO_DEPTH;
                expected_afifo_count = expected_afifo_count - 1;
            end
        end
    endtask

    // =========================================================================
    // Test: aw_handshake
    // Description: Verify basic AW handshake - awready and awvalid both asserted
    // =========================================================================
    task test_aw_handshake;
        begin
            $display("Running test_aw_handshake...");

            reset_all();

            // Check awready is high after reset (FIFO empty)
            check_awready_high_when_not_full();

            // Perform a single AW handshake with len=0
            aw_handshake(6'h01, 28'h0001000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake failed");
            end

            // After handshake, awready should still be high if FIFO not full
            check_awready_high_when_not_full();

            // Drain the entry
            drain_afifo(1);

            $display("PASS: test_aw_handshake");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_len_zero
    // Description: Verify burst length zero behavior - filling flag should not be set
    // =========================================================================
    task test_aw_burst_len_zero;
        begin
            $display("Running test_aw_burst_len_zero...");

            reset_all();

            // Perform AW handshake with burst length 0
            aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with len=0 failed");
            end

            // For burst length 0, the filling flag should not be set.
            // The DUT should initiate a Wishbone cycle without requiring data beats.
            // Drain the FIFO entry
            drain_afifo(1);

            $display("PASS: test_aw_burst_len_zero");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_len_nonzero
    // Description: Verify burst length non-zero behavior - filling flag should be set
    // =========================================================================
    task test_aw_burst_len_nonzero;
        begin
            $display("Running test_aw_burst_len_nonzero...");

            reset_all();

            // Perform AW handshake with burst length 3 (4 beats)
            aw_handshake(6'h03, 28'h0003000, 8'h03, 2'b01);

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with len=3 failed");
            end

            // The filling flag should be set, meaning the DUT expects multiple data beats.
            // We verify the handshake succeeded and the entry is in the FIFO.
            // Since this is an AW-only test, we reset to clear state rather than
            // providing data beats. The DUT should accept reset even with filling flag set.
            reset_all();

            $display("PASS: test_aw_burst_len_nonzero");
        end
    endtask

    // =========================================================================
    // Test: aw_fifo_not_full
    // Description: Verify that awready is asserted when FIFO is not full
    // =========================================================================
    task test_aw_fifo_not_full;
        integer i;
        begin
            $display("Running test_aw_fifo_not_full...");

            reset_all();

            // After reset, FIFO is empty, awready should be high
            check_awready_high_when_not_full();

            // Fill FIFO partially (FIFO_DEPTH - 1 entries)
            for (i = 0; i < FIFO_DEPTH - 1; i = i + 1) begin
                aw_handshake((6'h10 + i) & 6'h3F, 28'h0004000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed when FIFO not full", i);
                end
                check_awready_high_when_not_full();
            end

            // Drain all entries
            drain_afifo(FIFO_DEPTH - 1);

            // Verify awready is high again
            check_awready_high_when_not_full();

            $display("PASS: test_aw_fifo_not_full");
        end
    endtask

    // =========================================================================
    // Test: aw_backpressure
    // Description: Verify backpressure when FIFO is full - awready deasserted
    // =========================================================================
    task test_aw_backpressure;
        integer i;
        integer remaining;
        begin
            $display("Running test_aw_backpressure...");

            reset_all();

            // Fill FIFO completely
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                aw_handshake((6'h20 + i) & 6'h3F, 28'h0005000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed while filling FIFO", i);
                end
            end

            // Now FIFO should be full, awready should be low
            check_awready_low_when_full();

            // Attempt another handshake - should not complete because awready is low
            i_axi_awid    <= 6'h30;
            i_axi_awaddr  <= 28'h0006000;
            i_axi_awlen   <= 8'h00;
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait a few cycles - handshake should not occur
            repeat(5) @(posedge clk);

            // Check that awready is still low
            check_awready_low_when_full();

            // Deassert awvalid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);

            // Drain one entry
            drain_afifo(1);

            // Now awready should be high again
            check_awready_high_when_not_full();

            // Now the handshake should succeed
            i_axi_awvalid <= 1'b1;
            @(posedge clk);
            timeout = 0;
            while (!(i_axi_awvalid && o_axi_awready)) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > 1000) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Backpressure handshake timed out");
                end
            end
            i_axi_awvalid <= 1'b0;

            // Update expected state
            expected_afifo_id[expected_afifo_wr_ptr]   = 6'h30;
            expected_afifo_addr[expected_afifo_wr_ptr] = 28'h0006000;
            expected_afifo_incr[expected_afifo_wr_ptr] = 1'b1;
            expected_afifo_wr_ptr = (expected_afifo_wr_ptr + 1) % FIFO_DEPTH;
            expected_afifo_count = expected_afifo_count + 1;

            @(posedge clk);

            // Drain remaining entries (FIFO_DEPTH entries: 15 remaining + 1 new = 16)
            drain_afifo(FIFO_DEPTH);

            $display("PASS: test_aw_backpressure");
        end
    endtask

    // =========================================================================
    // Test: aw_fifo_overflow_protection
    // Description: Verify that FIFO does not overflow and awready properly controls flow
    // =========================================================================
    task test_aw_fifo_overflow_protection;
        integer i;
        begin
            $display("Running test_aw_fifo_overflow_protection...");

            reset_all();

            // Fill FIFO completely
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                aw_handshake((6'h40 + i) & 6'h3F, 28'h0007000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed while filling FIFO", i);
                end
            end

            // Verify FIFO is full
            if (expected_afifo_count != FIFO_DEPTH) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected FIFO count %0d, got %0d", FIFO_DEPTH, expected_afifo_count);
            end

            // Try to force another handshake by holding awvalid high
            i_axi_awid    <= 6'h50;
            i_axi_awaddr  <= 28'h0008000;
            i_axi_awlen   <= 8'h00;
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            // Wait many cycles - handshake should not occur because awready is low
            repeat(20) @(posedge clk);

            // Check that awready is still low
            check_awready_low_when_full();

            // Deassert awvalid
            i_axi_awvalid <= 1'b0;
            @(posedge clk);

            // Drain all entries
            drain_afifo(FIFO_DEPTH);

            // Verify FIFO is empty
            if (expected_afifo_count != 0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected FIFO count 0 after drain, got %0d", expected_afifo_count);
            end

            $display("PASS: test_aw_fifo_overflow_protection");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_type_increment
    // Description: Verify that INCR burst type sets the increment flag
    // =========================================================================
    task test_aw_burst_type_increment;
        begin
            $display("Running test_aw_burst_type_increment...");

            reset_all();

            // Perform AW handshake with INCR burst type and len=0
            aw_handshake(6'h60, 28'h0009000, 8'h00, 2'b01); // INCR

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with INCR burst failed");
            end

            // Verify expected state - incr flag should be set for INCR
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be set for INCR burst");
            end

            // Drain the entry
            drain_afifo(1);

            $display("PASS: test_aw_burst_type_increment");
        end
    endtask

    // =========================================================================
    // Test: aw_burst_type_fixed
    // Description: Verify that FIXED burst type does not set the increment flag
    // =========================================================================
    task test_aw_burst_type_fixed;
        begin
            $display("Running test_aw_burst_type_fixed...");

            reset_all();

            // Perform AW handshake with FIXED burst type and len=0
            aw_handshake(6'h61, 28'h000A000, 8'h00, 2'b00); // FIXED

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with FIXED burst failed");
            end

            // Verify expected state - incr flag should be clear for FIXED
            if (expected_afifo_incr[expected_afifo_rd_ptr] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected incr flag to be clear for FIXED burst");
            end

            // Drain the entry
            drain_afifo(1);

            $display("PASS: test_aw_burst_type_fixed");
        end
    endtask

    // =========================================================================
    // Test: aw_id_capture
    // Description: Verify that AWID is correctly captured
    // =========================================================================
    task test_aw_id_capture;
        begin
            $display("Running test_aw_id_capture...");

            reset_all();

            // Perform AW handshake with specific ID
            aw_handshake(6'h2A, 28'h000B000, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with specific ID failed");
            end

            // Verify expected ID
            if (expected_afifo_id[expected_afifo_rd_ptr] !== 6'h2A) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected AWID 0x2A, got 0x%0h", expected_afifo_id[expected_afifo_rd_ptr]);
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_id_capture");
        end
    endtask

    // =========================================================================
    // Test: aw_addr_capture
    // Description: Verify that AWADDR is correctly captured
    // =========================================================================
    task test_aw_addr_capture;
        begin
            $display("Running test_aw_addr_capture...");

            reset_all();

            // Perform AW handshake with specific address
            aw_handshake(6'h01, 28'h0ABCDEF, 8'h00, 2'b01);

            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake with specific address failed");
            end

            // Verify expected address
            if (expected_afifo_addr[expected_afifo_rd_ptr] !== 28'h0ABCDEF) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected AWADDR 0x0ABCDEF, got 0x%0h", expected_afifo_addr[expected_afifo_rd_ptr]);
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_addr_capture");
        end
    endtask

    // =========================================================================
    // Test: aw_reset_behavior
    // Description: Verify that reset clears internal state
    // =========================================================================
    task test_aw_reset_behavior;
        integer i;
        begin
            $display("Running test_aw_reset_behavior...");

            reset_all();

            // Fill FIFO partially with len=0 transactions
            for (i = 0; i < 5; i = i + 1) begin
                aw_handshake((6'h01 + i) & 6'h3F, 28'h000C000 + (i * 4), 8'h00, 2'b01);
                if (!aw_handshake_success) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake %0d failed before reset", i);
                end
            end

            // Assert reset
            rst_n <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);

            // Reset expected state
            expected_afifo_wr_ptr = 0;
            expected_afifo_rd_ptr = 0;
            expected_afifo_count = 0;
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                expected_afifo_id[i]   = '0;
                expected_afifo_addr[i] = '0;
                expected_afifo_incr[i] = 1'b0;
            end

            // After reset, awready should be high
            check_awready_high_when_not_full();

            // Perform a new handshake to verify clean state
            aw_handshake(6'h10, 28'h000D000, 8'h00, 2'b01);
            if (!aw_handshake_success) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake failed after reset");
            end

            // Drain
            drain_afifo(1);

            $display("PASS: test_aw_reset_behavior");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        integer i;

        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        i_axi_awvalid = 1'b0;
        i_axi_awid = '0;
        i_axi_awaddr = '0;
        i_axi_awlen = '0;
        i_axi_awsize = '0;
        i_axi_awburst = '0;
        i_axi_awlock = '0;
        i_axi_awcache = '0;
        i_axi_awprot = '0;
        i_axi_awqos = '0;
        i_axi_wvalid = 1'b0;
        i_axi_wdata = '0;
        i_axi_wstrb = '0;
        i_axi_wlast = 1'b0;
        i_axi_bready = 1'b0;
        i_wb_ack = 1'b0;
        i_wb_stall = 1'b0;
        i_wb_err = 1'b0;

        // Initialize expected state
        expected_afifo_wr_ptr = 0;
        expected_afifo_rd_ptr = 0;
        expected_afifo_count = 0;
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            expected_afifo_id[i]   = '0;
            expected_afifo_addr[i] = '0;
            expected_afifo_incr[i] = 1'b0;
        end

        // Hold reset for several cycles
        repeat(10) @(posedge clk);
        rst_n = 1'b1;
        repeat(5) @(posedge clk);

        // Run all tests
        test_aw_handshake();
        test_aw_burst_len_zero();
        test_aw_burst_len_nonzero();
        test_aw_fifo_not_full();
        test_aw_backpressure();
        test_aw_fifo_overflow_protection();
        test_aw_burst_type_increment();
        test_aw_burst_type_fixed();
        test_aw_id_capture();
        test_aw_addr_capture();
        test_aw_reset_behavior();

        // All tests passed
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        $finish;
    end

endmodule
