// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel handshake, data capture, FIFO behavior, and backpressure
module tb_REQ_AXI_W_CHANNEL;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;  // 16 entries

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]               i_axi_awlen;
    reg  [2:0]               i_axi_awsize;
    reg  [1:0]               i_axi_awburst;
    reg  [0:0]               i_axi_awlock;
    reg  [3:0]               i_axi_awcache;
    reg  [2:0]               i_axi_awprot;
    reg  [3:0]               i_axi_awqos;
    reg                      i_axi_awvalid;

    // AXI write data channel
    wire                     o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [DATA_BYTES-1:0]    i_axi_wstrb;
    reg                      i_axi_wlast;
    reg                      i_axi_wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0]               o_axi_bresp;
    wire                     o_axi_bvalid;
    reg                      i_axi_bready;

    // Wishbone interface
    wire                     o_wb_cyc;
    wire                     o_wb_stb;
    wire [(AW-1):0]          o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [DATA_BYTES-1:0]    o_wb_sel;
    reg                      i_wb_ack;
    reg                      i_wb_stall;
    reg                      i_wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // =========================================================================
    // Helper tasks
    // =========================================================================

    // Task: apply reset
    task automatic apply_reset;
        rst_n <= 1'b0;
        i_axi_awvalid <= 1'b0;
        i_axi_wvalid  <= 1'b0;
        i_axi_bready  <= 1'b0;
        i_wb_ack      <= 1'b0;
        i_wb_stall    <= 1'b0;
        i_wb_err      <= 1'b0;
        i_axi_awid    <= '0;
        i_axi_awaddr  <= '0;
        i_axi_awlen   <= '0;
        i_axi_awsize  <= '0;
        i_axi_awburst <= '0;
        i_axi_awlock  <= '0;
        i_axi_awcache <= '0;
        i_axi_awprot  <= '0;
        i_axi_awqos   <= '0;
        i_axi_wdata   <= '0;
        i_axi_wstrb   <= '0;
        i_axi_wlast   <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: wait for wready to be asserted (with timeout)
    task automatic wait_wready;
        integer timeout;
        timeout = 0;
        while (!o_axi_wready && timeout < 500) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 500) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for o_axi_wready");
        end
    endtask

    // Task: wait for awready to be asserted (with timeout)
    task automatic wait_awready;
        integer timeout;
        timeout = 0;
        while (!o_axi_awready && timeout < 500) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 500) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for o_axi_awready");
        end
    endtask

    // Task: drive a single AXI write data beat and check handshake
    // Returns 1 if handshake occurred, 0 if not (timeout)
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last,
        input                        check_handshake,
        output logic                 handshake_ok
    );
        integer timeout;
        logic  done;
        i_axi_wdata <= data;
        i_axi_wstrb <= strb;
        i_axi_wlast <= last;
        i_axi_wvalid <= 1'b1;
        handshake_ok = 1'b0;
        done = 1'b0;
        timeout = 0;
        // Wait for handshake or timeout
        while (timeout < 200) begin
            @(posedge clk);
            if (!done && o_axi_wready && i_axi_wvalid) begin
                handshake_ok = 1'b1;
                done = 1'b1;
            end
            timeout++;
        end
        i_axi_wvalid <= 1'b0;
        if (check_handshake && !handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake did not occur within timeout");
        end
    endtask

    // Task: drain a single Wishbone beat by acknowledging it
    // Returns 1 if a beat was drained, 0 on timeout
    task automatic drain_wb_beat(output logic drained);
        integer timeout;
        drained = 1'b0;
        timeout = 0;
        // Wait for a valid Wishbone cycle with strobe
        while (timeout < 500) begin
            @(posedge clk);
            if (o_wb_cyc && o_wb_stb && !drained) begin
                i_wb_ack <= 1'b1;
                drained = 1'b1;
            end else if (drained) begin
                // Deassert ack after one cycle
                i_wb_ack <= 1'b0;
                break;
            end
            timeout++;
        end
        if (timeout >= 500) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone cycle (drain_wb_beat)");
        end
        // Ensure ack is deasserted
        i_wb_ack <= 1'b0;
    endtask

    // Task: drive an AXI write address transaction
    task automatic drive_aw(
        input [C_AXI_ID_WIDTH-1:0]   awid,
        input [C_AXI_ADDR_WIDTH-1:0] awaddr,
        input [7:0]                  awlen,
        input [2:0]                  awsize,
        input [1:0]                  awburst
    );
        i_axi_awid    <= awid;
        i_axi_awaddr  <= awaddr;
        i_axi_awlen   <= awlen;
        i_axi_awsize  <= awsize;
        i_axi_awburst <= awburst;
        i_axi_awlock  <= 1'b0;
        i_axi_awcache <= 4'h0;
        i_axi_awprot  <= 3'h0;
        i_axi_awqos   <= 4'h0;
        i_axi_awvalid <= 1'b1;

        // Wait for address handshake
        wait_awready();
        while (!(o_axi_awready && i_axi_awvalid)) begin
            @(posedge clk);
        end
        @(posedge clk);
        i_axi_awvalid <= 1'b0;
    endtask

    // Task: drain multiple Wishbone beats
    task automatic drain_wb_beats(input integer count);
        integer i;
        logic   drained;
        for (i = 0; i < count; i++) begin
            drain_wb_beat(drained);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Local variables
        logic handshake_ok;
        logic drained;
        logic [C_AXI_DATA_WIDTH-1:0] expected_data;
        logic [DATA_BYTES-1:0]       expected_strb;
        integer i;
        integer beats_sent;
        integer beats_to_drain;

        clk = 1'b0;
        rst_n = 1'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Test 1: w_handshake - basic handshake check
        // Requires an address so Wishbone transaction can complete
        // ---------------------------------------------------------------
        $display("Test 1: w_handshake");
        begin
            // Drive an AXI write address first (single beat burst)
            drive_aw(6'h01, 28'h0001000, 8'h00, 3'b010, 2'b01);

            // Ensure wready is high (FIFO not full, no backpressure)
            wait_wready();

            // Drive a single data beat with wlast=1
            drive_w_beat(32'hA5A5A5A5, 4'hF, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake failed");
            end

            // Drain the Wishbone side to clear FIFO
            drain_wb_beat(drained);
            if (!drained) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake: failed to drain Wishbone beat");
            end
            $display("Test 1 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 2: w_data_nonzero - verify non-zero data captured
        // ---------------------------------------------------------------
        $display("Test 2: w_data_nonzero");
        begin
            expected_data = 32'hDEADBEEF;
            expected_strb = 4'b1011;

            // Drive an AXI write address
            drive_aw(6'h02, 28'h0002000, 8'h00, 3'b010, 2'b01);

            // Now drive data
            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero handshake failed");
            end

            // Wait for Wishbone transaction and check data
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            // Check data and strobes on Wishbone side
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data);
            end
            if (o_wb_sel !== expected_strb) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel);
            end
            // Acknowledge
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_ack <= 1'b0;
            $display("Test 2 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 3: w_data_zero - verify zero data captured
        // ---------------------------------------------------------------
        $display("Test 3: w_data_zero");
        begin
            expected_data = 32'h00000000;
            expected_strb = 4'h0;  // all strobes low

            // Drive address
            drive_aw(6'h03, 28'h0003000, 8'h00, 3'b010, 2'b01);

            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero handshake failed");
            end

            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data);
            end
            if (o_wb_sel !== expected_strb) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel);
            end
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_ack <= 1'b0;
            $display("Test 3 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 4: w_fifo_not_full - verify FIFO does not overflow
        // Strategy: Send a burst that fills the FIFO, verify wready
        // deasserts when full, then drain and verify wready reasserts.
        // Use a small burst to avoid address FIFO coupling issues.
        // ---------------------------------------------------------------
        $display("Test 4: w_fifo_not_full");
        begin
            // Send an address with burst length = FIFO_DEPTH-1 (15 beats total)
            drive_aw(6'h04, 28'h0004000, 8'h0F, 3'b010, 2'b01);

            beats_sent = 0;

            // Send data beats until wready deasserts or we've sent FIFO_DEPTH beats
            for (i = 0; i < FIFO_DEPTH; i++) begin
                // Check wready before each beat
                if (!o_axi_wready) begin
                    // FIFO is full earlier than expected; this is acceptable
                    // as long as it doesn't accept more beats
                    $display("Test 4: wready deasserted after %0d beats (FIFO depth=%0d)", i, FIFO_DEPTH);
                    break;
                end
                // Drive a beat
                drive_w_beat(32'h1000 + i, 4'hF, (i == FIFO_DEPTH-1), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: handshake failed on beat %0d", i);
                end
                beats_sent++;
            end

            // After filling, wready should be low (or we sent all beats)
            @(posedge clk);
            if (beats_sent < FIFO_DEPTH) begin
                // FIFO filled before we sent all beats; wready should be low
                if (o_axi_wready) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: wready should be low when FIFO full (sent %0d beats)", beats_sent);
                end
            end

            // Drain all pending Wishbone beats
            drain_wb_beats(beats_sent);

            // After draining, wready should be high again
            @(posedge clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: wready should be high after draining all beats");
            end

            $display("Test 4 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 5: w_backpressure - verify backpressure when wready low
        // Fill FIFO completely, verify wready low, attempt write (should
        // not be accepted), drain one beat, verify wready high again.
        // ---------------------------------------------------------------
        $display("Test 5: w_backpressure");
        begin
            // Send an address with burst length = FIFO_DEPTH-1
            drive_aw(6'h05, 28'h0005000, 8'h0F, 3'b010, 2'b01);

            beats_sent = 0;

            // Send beats until wready deasserts or we hit FIFO_DEPTH
            for (i = 0; i < FIFO_DEPTH; i++) begin
                if (!o_axi_wready) begin
                    break;
                end
                drive_w_beat(32'h2000 + i, 4'hF, (i == FIFO_DEPTH-1), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake failed on beat %0d", i);
                end
                beats_sent++;
            end

            // Now wready should be low (FIFO full)
            @(posedge clk);
            if (o_axi_wready) begin
                // If wready is still high, we may not have filled the FIFO.
                // Try to send one more beat to see if it fills.
                // But if we already sent FIFO_DEPTH beats, something is wrong.
                if (beats_sent >= FIFO_DEPTH) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be low after sending %0d beats", beats_sent);
                end
            end

            // Attempt to drive another beat while wready is low - should not be accepted
            i_axi_wdata  <= 32'hBADF00D;
            i_axi_wstrb  <= 4'hF;
            i_axi_wlast  <= 1'b1;
            i_axi_wvalid <= 1'b1;
            @(posedge clk);
            // Check that no handshake occurred (wready low)
            if (o_axi_wready && i_axi_wvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake occurred when FIFO should be full");
            end
            i_axi_wvalid <= 1'b0;

            // Drain one beat and verify wready goes high again
            drain_wb_beat(drained);
            if (!drained) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: failed to drain beat");
            end
            @(posedge clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be high after draining one beat");
            end

            // Drain remaining beats
            beats_to_drain = beats_sent - 1;
            if (beats_to_drain > 0) begin
                drain_wb_beats(beats_to_drain);
            end

            $display("Test 5 PASSED");
        end

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_AXI_W_CHANNEL]");
        $finish;
    end

endmodule
