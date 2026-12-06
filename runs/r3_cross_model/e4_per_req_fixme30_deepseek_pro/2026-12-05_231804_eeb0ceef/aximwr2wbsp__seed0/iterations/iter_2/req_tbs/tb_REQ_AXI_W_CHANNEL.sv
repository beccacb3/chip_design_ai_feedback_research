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

    // Derived parameters
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Timeout constant
    localparam TIMEOUT_CYCLES = 10000;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0]  i_axi_awid;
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
        .C_AXI_ID_WIDTH   (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH (C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH (C_AXI_ADDR_WIDTH),
        .AW               (AW),
        .LGFIFO           (LGFIFO)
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

    // Expected data FIFO model
    reg [C_AXI_DATA_WIDTH-1:0] expected_data_fifo [0:FIFO_DEPTH-1];
    reg [DATA_BYTES-1:0]       expected_strb_fifo [0:FIFO_DEPTH-1];
    reg [LGFIFO:0]             expected_wr_ptr;  // extra bit for full detection
    reg [LGFIFO:0]             expected_rd_ptr;
    reg [LGFIFO:0]             expected_count;

    // Task: initialize all signals
    task automatic init_signals();
        i_axi_awvalid = 1'b0;
        i_axi_awid    = '0;
        i_axi_awaddr  = '0;
        i_axi_awlen   = '0;
        i_axi_awsize  = '0;
        i_axi_awburst = '0;
        i_axi_awlock  = '0;
        i_axi_awcache = '0;
        i_axi_awprot  = '0;
        i_axi_awqos   = '0;

        i_axi_wvalid  = 1'b0;
        i_axi_wdata   = '0;
        i_axi_wstrb   = '0;
        i_axi_wlast   = 1'b0;

        i_axi_bready  = 1'b0;

        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;
    endtask

    // Task: reset the DUT
    task automatic do_reset();
        rst_n = 1'b0;
        init_signals();
        @(negedge clk);
        rst_n = 1'b1;
        @(posedge clk);
        // Clear expected model
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_count  = '0;
    endtask

    // Task: submit a complete AXI write address to start a transaction
    // Deasserts awvalid in the same cycle awready is sampled high
    task automatic submit_aw(
        input [C_AXI_ID_WIDTH-1:0]  id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                len,
        input [2:0]                size,
        input [1:0]                burst
    );
        integer timeout;
        timeout = 0;

        i_axi_awid    = id;
        i_axi_awaddr  = addr;
        i_axi_awlen   = len;
        i_axi_awsize  = size;
        i_axi_awburst = burst;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'h0;
        i_axi_awprot  = 3'h0;
        i_axi_awqos   = 4'h0;
        i_axi_awvalid = 1'b1;

        // Wait for awready with timeout
        while (!o_axi_awready && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            timeout = timeout + 1;
        end

        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for awready");
        end

        // Deassert awvalid immediately when awready is seen
        i_axi_awvalid = 1'b0;
        @(posedge clk);
    endtask

    // Task: drive a single AXI write data beat and update expected model
    // Returns 1 if handshake occurred, 0 otherwise
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last,
        output logic                 handshake_occurred
    );
        integer timeout;
        handshake_occurred = 1'b0;
        timeout = 0;

        // Drive signals before clock edge to avoid races
        i_axi_wdata  = data;
        i_axi_wstrb  = strb;
        i_axi_wlast  = last;
        i_axi_wvalid = 1'b1;

        // Wait for handshake or timeout
        while (!handshake_occurred && timeout < TIMEOUT_CYCLES) begin
            @(posedge clk);
            if (o_axi_wready && i_axi_wvalid) begin
                handshake_occurred = 1'b1;
                // Update expected FIFO
                if (expected_count < FIFO_DEPTH) begin
                    expected_data_fifo[expected_wr_ptr[LGFIFO-1:0]] = data;
                    expected_strb_fifo[expected_wr_ptr[LGFIFO-1:0]] = strb;
                    expected_wr_ptr = expected_wr_ptr + 1;
                    expected_count  = expected_count + 1;
                end else begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data FIFO overflow detected in expected model");
                end
            end
            timeout = timeout + 1;
        end

        // Deassert wvalid after handshake or timeout
        i_axi_wvalid = 1'b0;

        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for wready handshake");
        end
    endtask

    // Task: wait for Wishbone transaction and verify data matches expected FIFO
    task automatic verify_wb_output();
        integer timeout;
        timeout = 0;

        // Wait for a Wishbone transaction (o_wb_cyc && o_wb_stb && !i_wb_stall)
        while (!(o_wb_cyc && o_wb_stb && !i_wb_stall)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone transaction (cyc=%b stb=%b stall=%b)",
                       o_wb_cyc, o_wb_stb, i_wb_stall);
            end
        end

        // Check that expected FIFO is not empty
        if (expected_count == 0) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone transaction occurred but expected FIFO is empty");
        end

        // Compare data and strobes
        if (o_wb_data !== expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch. Expected: %h, Got: %h",
                   expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_data);
        end
        if (o_wb_sel !== expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch. Expected: %b, Got: %b",
                   expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_sel);
        end

        // Acknowledge the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Update expected read pointer
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;
    endtask

    // =========================================================================
    // Test: w_handshake
    // Verify that write data is accepted only when wready and wvalid are both high
    // =========================================================================
    task automatic test_w_handshake();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;

        $display("Running test_w_handshake...");

        do_reset();

        // Submit an address to allow data FIFO to accept data
        submit_aw(6'h01, 28'h000_0000, 8'h03, 3'h2, 2'h1);  // 4-beat burst

        // Drive data without asserting wvalid -> should not be accepted
        i_axi_wdata  = 32'hDEAD_BEEF;
        i_axi_wstrb  = 4'hF;
        i_axi_wlast  = 1'b0;
        i_axi_wvalid = 1'b0;
        @(posedge clk);
        @(posedge clk);  // Extra cycle to ensure no spurious acceptance
        if (o_axi_wready && i_axi_wvalid) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when wvalid was low");
        end

        // Now assert wvalid and check handshake
        test_data = 32'hAAAA_BBBB;
        test_strb = 4'h5;
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake did not occur when wvalid and wready both high");
        end

        // Verify the data appears on Wishbone side
        verify_wb_output();

        $display("PASS: test_w_handshake");
    endtask

    // =========================================================================
    // Test: w_data_nonzero
    // Verify that non-zero write data is correctly captured and forwarded
    // =========================================================================
    task automatic test_w_data_nonzero();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;

        $display("Running test_w_data_nonzero...");

        do_reset();

        // Submit address for a 4-beat burst
        submit_aw(6'h02, 28'h000_0100, 8'h03, 3'h2, 2'h1);

        // Send 4 beats of non-zero data
        for (i = 0; i < 4; i = i + 1) begin
            test_data = 32'h1234_5678 + (i * 32'h1000_0000);
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == 3), handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i);
            end
        end

        // Verify all 4 beats appear on Wishbone side
        for (i = 0; i < 4; i = i + 1) begin
            verify_wb_output();
        end

        $display("PASS: test_w_data_nonzero");
    endtask

    // =========================================================================
    // Test: w_data_zero
    // Verify that zero write data is correctly captured and forwarded
    // =========================================================================
    task automatic test_w_data_zero();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;

        $display("Running test_w_data_zero...");

        do_reset();

        // Submit address for a 2-beat burst
        submit_aw(6'h03, 28'h000_0200, 8'h01, 3'h2, 2'h1);

        // Send 2 beats of zero data with various strobes
        test_data = 32'h0000_0000;
        test_strb = 4'h0;  // all bytes disabled
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 0");
        end

        test_data = 32'h0000_0000;
        test_strb = 4'hA;  // bytes 1 and 3 enabled
        drive_w_beat(test_data, test_strb, 1'b1, handshake_ok);
        if (!handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 1");
        end

        // Verify both beats
        verify_wb_output();
        verify_wb_output();

        $display("PASS: test_w_data_zero");
    endtask

    // =========================================================================
    // Test: w_fifo_not_full
    // Verify that the data FIFO does not overflow when filled to capacity
    // =========================================================================
    task automatic test_w_fifo_not_full();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;
        integer timeout;

        $display("Running test_w_fifo_not_full...");

        do_reset();

        // Submit address for a large burst (FIFO_DEPTH beats)
        submit_aw(6'h04, 28'h000_0300, 8'(FIFO_DEPTH - 1), 3'h2, 2'h1);

        // Fill the FIFO completely
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            test_data = 32'h1000_0000 + i;
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == FIFO_DEPTH - 1), handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d while filling FIFO", i);
            end
        end

        // Now try to send one more beat - should not be accepted (FIFO full)
        // Drive wvalid and check that wready is deasserted
        i_axi_wdata  = 32'hFFFF_FFFF;
        i_axi_wstrb  = 4'hF;
        i_axi_wlast  = 1'b0;
        i_axi_wvalid = 1'b1;
        timeout = 0;

        // Wait a few cycles to ensure wready stays low
        repeat(10) begin
            @(posedge clk);
            if (o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when FIFO should be full (wready asserted)");
            end
            timeout = timeout + 1;
        end
        i_axi_wvalid = 1'b0;

        // Drain the FIFO by acknowledging Wishbone transactions
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            verify_wb_output();
        end

        // Now FIFO should be empty, verify we can send another beat
        test_data = 32'hBEEF_CAFE;
        test_strb = 4'h3;
        drive_w_beat(test_data, test_strb, 1'b1, handshake_ok);
        if (!handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed after FIFO drained");
        end
        verify_wb_output();

        $display("PASS: test_w_fifo_not_full");
    endtask

    // =========================================================================
    // Test: w_backpressure
    // Verify backpressure when Wishbone side stalls
    // =========================================================================
    task automatic test_w_backpressure();
        logic handshake_ok;
        reg [C_AXI_DATA_WIDTH-1:0] test_data;
        reg [DATA_BYTES-1:0]       test_strb;
        integer i;
        integer timeout;

        $display("Running test_w_backpressure...");

        do_reset();

        // Submit address for a 4-beat burst
        submit_aw(6'h05, 28'h000_0400, 8'h03, 3'h2, 2'h1);

        // Send 4 beats of data
        for (i = 0; i < 4; i = i + 1) begin
            test_data = 32'hA000_0000 + i;
            test_strb = 4'hF;
            drive_w_beat(test_data, test_strb, (i == 3), handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i);
            end
        end

        // Now stall the Wishbone side by asserting i_wb_stall
        i_wb_stall = 1'b1;

        // Wait for a Wishbone transaction to start and verify it stalls
        timeout = 0;
        while (!(o_wb_cyc && o_wb_stb)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for Wishbone cycle during stall test");
            end
        end

        // Verify that o_wb_cyc and o_wb_stb remain asserted while stalled
        repeat(5) begin
            @(posedge clk);
            if (!o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_cyc deasserted during stall");
            end
            if (!o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_stb deasserted during stall");
            end
        end

        // Verify data and strobes are correct during stall
        if (expected_count == 0) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Expected FIFO empty during backpressure test");
        end
        if (o_wb_data !== expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch during stall. Expected: %h, Got: %h",
                   expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_data);
        end
        if (o_wb_sel !== expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch during stall. Expected: %b, Got: %b",
                   expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_sel);
        end

        // Release stall and acknowledge
        i_wb_stall = 1'b0;
        i_wb_ack   = 1'b1;
        @(posedge clk);
        i_wb_ack   = 1'b0;

        // Update expected model after successful Wishbone transaction
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;

        // Drain remaining entries using verify_wb_output
        for (i = 0; i < 3; i = i + 1) begin
            verify_wb_output();
        end

        $display("PASS: test_w_backpressure");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk   = 1'b0;
        rst_n = 1'b0;
        init_signals();

        // Apply reset
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // Run all tests
        test_w_handshake();
        test_w_data_nonzero();
        test_w_data_zero();
        test_w_fifo_not_full();
        test_w_backpressure();

        $display("PASS: [REQ_AXI_W_CHANNEL]");
        $finish;
    end

endmodule
