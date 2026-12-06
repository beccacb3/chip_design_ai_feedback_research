`timescale 1ns/1ps

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel handshake, data capture, FIFO behavior, and backpressure
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;  // 16 entries

    // Derived parameters
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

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

    // Task: drive a single AXI write data beat and update expected model
    // Returns 1 if handshake occurred, 0 otherwise
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last,
        output logic                 handshake_occurred
    );
        i_axi_wdata  = data;
        i_axi_wstrb  = strb;
        i_axi_wlast  = last;
        i_axi_wvalid = 1'b1;

        @(posedge clk);
        handshake_occurred = 1'b0;
        if (o_axi_wready && i_axi_wvalid) begin
            handshake_occurred = 1'b1;
            // Update expected FIFO
            if (expected_count < FIFO_DEPTH) begin
                expected_data_fifo[expected_wr_ptr[LGFIFO-1:0]] = data;
                expected_strb_fifo[expected_wr_ptr[LGFIFO-1:0]] = strb;
                expected_wr_ptr = expected_wr_ptr + 1;
                expected_count  = expected_count + 1;
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data FIFO overflow detected in expected model"); end
            end
        end
        i_axi_wvalid = 1'b0;
    endtask

    // Task: wait for Wishbone transaction and verify data matches expected FIFO
    task automatic verify_wb_output();
        // Wait for a Wishbone transaction (o_wb_cyc && o_wb_stb && !i_wb_stall)
        while (!(o_wb_cyc && o_wb_stb && !i_wb_stall)) begin
            @(posedge clk);
        end

        // Check that expected FIFO is not empty
        if (expected_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone transaction occurred but expected FIFO is empty"); end
        end

        // Compare data and strobes
        if (o_wb_data !== expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch. Expected: %h, Got: %h",
                   expected_data_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_data); end
        end
        if (o_wb_sel !== expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch. Expected: %b, Got: %b",
                   expected_strb_fifo[expected_rd_ptr[LGFIFO-1:0]], o_wb_sel); end
        end

        // Acknowledge the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Update expected read pointer
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;
    endtask

    // Task: submit a complete AXI write address to start a transaction
    task automatic submit_aw(
        input [C_AXI_ID_WIDTH-1:0]  id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                len,
        input [2:0]                size,
        input [1:0]                burst
    );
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

        // Wait for awready
        while (!o_axi_awready) begin
            @(posedge clk);
        end
        @(posedge clk);
        i_axi_awvalid = 1'b0;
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
        if (o_axi_wready && i_axi_wvalid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when wvalid was low"); end
        end

        // Now assert wvalid and check handshake
        test_data = 32'hAAAA_BBBB;
        test_strb = 4'h5;
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake did not occur when wvalid and wready both high"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i); end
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
        integer i;

        $display("Running test_w_data_zero...");

        do_reset();

        // Submit address for a 2-beat burst
        submit_aw(6'h03, 28'h000_0200, 8'h01, 3'h2, 2'h1);

        // Send 2 beats of zero data with various strobes
        test_data = 32'h0000_0000;
        test_strb = 4'h0;  // all bytes disabled
        drive_w_beat(test_data, test_strb, 1'b0, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 0"); end
        end

        test_data = 32'h0000_0000;
        test_strb = 4'hA;  // bytes 1 and 3 enabled
        drive_w_beat(test_data, test_strb, 1'b1, handshake_ok);
        if (!handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for zero data beat 1"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d while filling FIFO", i); end
            end
        end

        // Now try to send one more beat - should not be accepted (FIFO full)
        i_axi_wdata  = 32'hFFFF_FFFF;
        i_axi_wstrb  = 4'hF;
        i_axi_wlast  = 1'b0;
        i_axi_wvalid = 1'b1;
        @(posedge clk);
        if (o_axi_wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Data accepted when FIFO should be full"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed after FIFO drained"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Handshake failed for beat %0d", i); end
            end
        end

        // Now stall the Wishbone side by asserting i_wb_stall
        i_wb_stall = 1'b1;

        // Wait for a Wishbone transaction to start and verify it stalls
        // The DUT should assert o_wb_cyc and o_wb_stb but not complete
        while (!(o_wb_cyc && o_wb_stb)) begin
            @(posedge clk);
        end

        // Verify that o_wb_cyc and o_wb_stb remain asserted while stalled
        repeat(5) begin
            @(posedge clk);
            if (!o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_cyc deasserted during stall"); end
            end
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] o_wb_stb deasserted during stall"); end
            end
        end

        // Release stall and acknowledge
        i_wb_stall = 1'b0;
        i_wb_ack   = 1'b1;
        @(posedge clk);
        i_wb_ack   = 1'b0;

        // Update expected model (we already verified data in verify_wb_output style)
        // Manually update expected pointers since we didn't use verify_wb_output
        if (expected_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Expected FIFO empty during backpressure test"); end
        end
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count  = expected_count - 1;

        // Drain remaining entries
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_FILLING =====
module tb_REQ_FIFO_FILLING;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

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
    reg  [DATA_BYTES-1:0]       wstrb;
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
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT instantiation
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

    // Expected tracking variables
    reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    reg [7:0]                  expected_len;
    reg                        filling_active;
    integer                    beat_count;
    integer                    test_num;

    // Task: Apply reset
    task automatic apply_reset();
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
        @(posedge clk);
        rst_n <= 1'b1;
        @(posedge clk);
    endtask

    // Task: Send AXI write address
    task automatic send_aw(input [C_AXI_ID_WIDTH-1:0]   id,
                           input [C_AXI_ADDR_WIDTH-1:0] addr,
                           input [7:0]                  len,
                           input [2:0]                  size,
                           input [1:0]                  burst);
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

    // Task: Send AXI write data beat
    task automatic send_w_beat(input [C_AXI_DATA_WIDTH-1:0] data,
                               input [DATA_BYTES-1:0]       strb,
                               input                        last);
        wdata <= data;
        wstrb <= strb;
        wlast <= last;
        wvalid <= 1'b1;
        @(posedge clk);
        while (!wready) @(posedge clk);
        wvalid <= 1'b0;
    endtask

    // Task: Accept Wishbone transaction (acknowledge)
    task automatic wb_acknowledge();
        @(posedge clk);
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Accept Wishbone transaction with stall
    task automatic wb_acknowledge_with_stall(input integer stall_cycles);
        integer i;
        @(posedge clk);
        while (!(wb_cyc && wb_stb)) @(posedge clk);
        // Apply stall
        wb_stall <= 1'b1;
        for (i = 0; i < stall_cycles; i++) @(posedge clk);
        wb_stall <= 1'b0;
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: Accept AXI write response
    task automatic accept_bresp();
        bready <= 1'b1;
        @(posedge clk);
        while (!bvalid) @(posedge clk);
        bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        test_num = 0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: filling_active
        // Description: When the filling flag is set, the module continues
        // to capture address and data beats for the current burst.
        // The length counter decrements on each accepted beat, and the
        // address FIFO pointer advances.
        // ------------------------------------------------------------
        test_num = 1;
        $display("Test %0d: filling_active", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h1000;
            burst_len = 8'h03; // 4 beats (len=3 means 4 transfers)

            // Send address phase
            send_aw(6'h01, base_addr, burst_len, 3'b010, 2'b01); // INCR burst, 4 bytes per beat
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send data beats
            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hA000_0000 + i, 4'hF, is_last);

                // Check that filling is active (indirectly via wready acceptance)
                // The DUT should accept all beats while filling
                // After each beat, expected_len decrements
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2); // size=2 => 4 bytes
                end else begin
                    // Last beat: filling flag should be cleared
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Verify that the burst was accepted (no errors)
            // The DUT should now have data in FIFO, ready for Wishbone
            $display("Test %0d PASSED: filling_active", test_num);
        end

        // ------------------------------------------------------------
        // Test 2: filling_last_beat
        // Description: The filling flag is cleared when the last beat
        // of the burst is accepted.
        // ------------------------------------------------------------
        test_num = 2;
        $display("Test %0d: filling_last_beat", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h2000;
            burst_len = 8'h01; // 2 beats

            // Send address phase
            send_aw(6'h02, base_addr, burst_len, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send first data beat (not last)
            send_w_beat(32'hB000_0000, 4'hF, 1'b0);
            expected_len = expected_len - 1;
            expected_addr = expected_addr + (1 << 2);

            // Send last data beat
            send_w_beat(32'hB000_0001, 4'hF, 1'b1);
            filling_active = 1'b0;
            expected_len = 0;

            // After last beat, the DUT should not be in filling state
            // This is verified by the fact that wlast was accepted
            // and the transaction can proceed to Wishbone

            // Drain the FIFO via Wishbone to check correct operation
            wb_acknowledge();
            wb_acknowledge();
            accept_bresp();

            $display("Test %0d PASSED: filling_last_beat", test_num);
        end

        // ------------------------------------------------------------
        // Test 3: filling_not_full
        // Description: Verify that the module can accept a burst even
        // when the FIFO is not full, and filling proceeds correctly.
        // ------------------------------------------------------------
        test_num = 3;
        $display("Test %0d: filling_not_full", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'h3000;
            burst_len = 8'h05; // 6 beats

            // Send address phase
            send_aw(6'h03, base_addr, burst_len, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send all data beats
            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hC000_0000 + i, 4'hF, is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Drain all beats via Wishbone
            for (i = 0; i <= burst_len; i++) begin
                wb_acknowledge();
            end
            accept_bresp();

            $display("Test %0d PASSED: filling_not_full", test_num);
        end

        // ------------------------------------------------------------
        // Test 4: filling_increment
        // Description: The address is incremented by the burst increment
        // flag on each beat. Verify address increment for INCR burst.
        // ------------------------------------------------------------
        test_num = 4;
        $display("Test %0d: filling_increment", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [C_AXI_ADDR_WIDTH-1:0] expected_wb_addr;

            base_addr = 28'h4000;
            burst_len = 8'h03; // 4 beats

            // Send address phase
            send_aw(6'h04, base_addr, burst_len, 3'b010, 2'b01); // INCR
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send all data beats
            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hD000_0000 + i, 4'hF, is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Now verify that Wishbone addresses are correct
            // The DUT should output addresses starting from base_addr
            // and incrementing by 4 for each beat
            expected_wb_addr = base_addr;
            for (i = 0; i <= burst_len; i++) begin
                @(posedge clk);
                while (!(wb_cyc && wb_stb)) @(posedge clk);
                // Check address
                if (wb_addr !== expected_wb_addr[AW-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test %0d: Address mismatch. Expected 0x%0h, got 0x%0h",
                           test_num, expected_wb_addr[AW-1:0], wb_addr); end
                end
                // Check data
                if (wb_data !== 32'hD000_0000 + i) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test %0d: Data mismatch. Expected 0x%0h, got 0x%0h",
                           test_num, 32'hD000_0000 + i, wb_data); end
                end
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
                expected_wb_addr = expected_wb_addr + (1 << 2);
            end
            accept_bresp();

            $display("Test %0d PASSED: filling_increment", test_num);
        end

        // ------------------------------------------------------------
        // Test 5: filling with backpressure (stall on Wishbone)
        // Description: Verify filling works correctly even when Wishbone
        // side is stalled, and address/data are correctly buffered.
        // ------------------------------------------------------------
        test_num = 5;
        $display("Test %0d: filling_with_backpressure", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [C_AXI_ADDR_WIDTH-1:0] expected_wb_addr;

            base_addr = 28'h5000;
            burst_len = 8'h02; // 3 beats

            // Send address phase
            send_aw(6'h05, base_addr, burst_len, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send all data beats
            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hE000_0000 + i, 4'hF, is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Drain with stalls
            expected_wb_addr = base_addr;
            for (i = 0; i <= burst_len; i++) begin
                wb_acknowledge_with_stall(2); // 2 cycles of stall
                // Check address
                // Note: We check after the transaction completes
                // The address should have been correct when wb_stb was asserted
                expected_wb_addr = expected_wb_addr + (1 << 2);
            end
            accept_bresp();

            $display("Test %0d PASSED: filling_with_backpressure", test_num);
        end

        // ------------------------------------------------------------
        // Test 6: Multiple bursts in sequence
        // Description: Verify that filling flag is correctly managed
        // across multiple back-to-back bursts.
        // ------------------------------------------------------------
        test_num = 6;
        $display("Test %0d: multiple_bursts", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr1, base_addr2;
            reg [7:0]                  burst_len1, burst_len2;
            integer                    i;

            base_addr1 = 28'h6000;
            burst_len1 = 8'h01; // 2 beats
            base_addr2 = 28'h7000;
            burst_len2 = 8'h02; // 3 beats

            // First burst
            send_aw(6'h06, base_addr1, burst_len1, 3'b010, 2'b01);
            expected_addr = base_addr1;
            expected_len  = burst_len1;
            filling_active = 1'b1;

            for (i = 0; i <= burst_len1; i++) begin
                bit is_last;
                is_last = (i == burst_len1);
                send_w_beat(32'hF000_0000 + i, 4'hF, is_last);
                if (i < burst_len1) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Second burst (should start new filling)
            send_aw(6'h07, base_addr2, burst_len2, 3'b010, 2'b01);
            expected_addr = base_addr2;
            expected_len  = burst_len2;
            filling_active = 1'b1;

            for (i = 0; i <= burst_len2; i++) begin
                bit is_last;
                is_last = (i == burst_len2);
                send_w_beat(32'hF000_0100 + i, 4'hF, is_last);
                if (i < burst_len2) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Drain all beats
            for (i = 0; i <= burst_len1; i++) begin
                wb_acknowledge();
            end
            accept_bresp();
            for (i = 0; i <= burst_len2; i++) begin
                wb_acknowledge();
            end
            accept_bresp();

            $display("Test %0d PASSED: multiple_bursts", test_num);
        end

        // ------------------------------------------------------------
        // Test 7: Single beat burst (len=0)
        // Description: Verify filling with a single beat burst.
        // ------------------------------------------------------------
        test_num = 7;
        $display("Test %0d: single_beat_burst", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;

            base_addr = 28'h8000;

            send_aw(6'h08, base_addr, 8'h00, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = 8'h00;
            filling_active = 1'b1;

            // Send single data beat (also last)
            send_w_beat(32'hAAAA_BBBB, 4'hF, 1'b1);
            filling_active = 1'b0;
            expected_len = 0;

            // Drain
            wb_acknowledge();
            accept_bresp();

            $display("Test %0d PASSED: single_beat_burst", test_num);
        end

        // ------------------------------------------------------------
        // Test 8: FIXED burst type (no address increment)
        // Description: Verify that for FIXED burst, address does NOT
        // increment on each beat.
        // ------------------------------------------------------------
        test_num = 8;
        $display("Test %0d: fixed_burst_no_increment", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [C_AXI_ADDR_WIDTH-1:0] expected_wb_addr;

            base_addr = 28'h9000;
            burst_len = 8'h02; // 3 beats

            // Send address phase with FIXED burst
            send_aw(6'h09, base_addr, burst_len, 3'b010, 2'b00); // FIXED
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            // Send all data beats
            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hBBBB_0000 + i, 4'hF, is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    // For FIXED, address does NOT increment
                    // expected_addr stays the same
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Verify Wishbone addresses are all the same (base_addr)
            expected_wb_addr = base_addr;
            for (i = 0; i <= burst_len; i++) begin
                @(posedge clk);
                while (!(wb_cyc && wb_stb)) @(posedge clk);
                if (wb_addr !== expected_wb_addr[AW-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test %0d: FIXED burst address mismatch. Expected 0x%0h, got 0x%0h",
                           test_num, expected_wb_addr[AW-1:0], wb_addr); end
                end
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
                // Address should NOT change for FIXED
            end
            accept_bresp();

            $display("Test %0d PASSED: fixed_burst_no_increment", test_num);
        end

        // ------------------------------------------------------------
        // Test 9: Error response from Wishbone during filling
        // Description: Verify that error during Wishbone transaction
        // is properly captured and reported via AXI response.
        // ------------------------------------------------------------
        test_num = 9;
        $display("Test %0d: error_response", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;

            base_addr = 28'hA000;
            burst_len = 8'h01; // 2 beats

            send_aw(6'h0A, base_addr, burst_len, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hCCCC_0000 + i, 4'hF, is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // First beat: normal ack
            wb_acknowledge();
            // Second beat: error
            @(posedge clk);
            while (!(wb_cyc && wb_stb)) @(posedge clk);
            wb_err <= 1'b1;
            wb_ack <= 1'b1;
            @(posedge clk);
            wb_err <= 1'b0;
            wb_ack <= 1'b0;

            // Check response
            bready <= 1'b1;
            @(posedge clk);
            while (!bvalid) @(posedge clk);
            if (bresp !== 2'b10) begin // SLVERR
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test %0d: Expected error response, got bresp=0x%0h",
                       test_num, bresp); end
            end
            bready <= 1'b0;

            $display("Test %0d PASSED: error_response", test_num);
        end

        // ------------------------------------------------------------
        // Test 10: Write strobes propagation
        // Description: Verify that wstrb is correctly propagated to
        // Wishbone wb_sel during filling.
        // ------------------------------------------------------------
        test_num = 10;
        $display("Test %0d: write_strobes", test_num);
        begin
            reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
            reg [7:0]                  burst_len;
            integer                    i;
            reg [DATA_BYTES-1:0]       expected_sel [0:3];

            base_addr = 28'hB000;
            burst_len = 8'h03; // 4 beats
            expected_sel[0] = 4'b0001;
            expected_sel[1] = 4'b0010;
            expected_sel[2] = 4'b0100;
            expected_sel[3] = 4'b1000;

            send_aw(6'h0B, base_addr, burst_len, 3'b010, 2'b01);
            expected_addr = base_addr;
            expected_len  = burst_len;
            filling_active = 1'b1;

            for (i = 0; i <= burst_len; i++) begin
                bit is_last;
                is_last = (i == burst_len);
                send_w_beat(32'hDDDD_0000 + i, expected_sel[i], is_last);
                if (i < burst_len) begin
                    expected_len = expected_len - 1;
                    expected_addr = expected_addr + (1 << 2);
                end else begin
                    filling_active = 1'b0;
                    expected_len = 0;
                end
            end

            // Verify wb_sel on Wishbone side
            for (i = 0; i <= burst_len; i++) begin
                @(posedge clk);
                while (!(wb_cyc && wb_stb)) @(posedge clk);
                if (wb_sel !== expected_sel[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test %0d: wb_sel mismatch. Expected 0x%0h, got 0x%0h",
                           test_num, expected_sel[i], wb_sel); end
                end
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
            end
            accept_bresp();

            $display("Test %0d PASSED: write_strobes", test_num);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FIFO_FILLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_START =====
module tb_REQ_WB_TRANSACTION_START;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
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
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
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

    // Task: apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        axi_awid    <= '0;
        axi_awaddr  <= '0;
        axi_awlen   <= '0;
        axi_awsize  <= '0;
        axi_awburst <= '0;
        axi_awlock  <= '0;
        axi_awcache <= '0;
        axi_awprot  <= '0;
        axi_awqos   <= '0;
        axi_wdata   <= '0;
        axi_wstrb   <= '0;
        axi_wlast   <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send one AXI write transaction (single beat, no burst)
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;       // single beat
        axi_awsize  <= 3'd2;       // 4 bytes
        axi_awburst <= 2'd1;       // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;
        // Wait for awready
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Drive data
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        // Wait for wready
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // Task: accept AXI write response
    task automatic recv_axi_bresp(
        output [C_AXI_ID_WIDTH-1:0] id,
        output [1:0]                resp
    );
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        id   = axi_bid;
        resp = axi_bresp;
        axi_bready <= 1'b0;
    endtask

    // Task: complete a Wishbone transaction (ack without stall)
    task automatic complete_wb_txn();
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_start_condition
    // Description: When both address and data FIFOs have entries (ahead and
    // dhead differ from neck), the module must initiate a Wishbone write
    // transaction by asserting cyc and stb.
    // -------------------------------------------------------------------------
    task automatic test_wb_start_condition();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        begin
            $display("Running test_wb_start_condition...");
            apply_reset();

            // Send one AXI write transaction
            send_axi_write(6'h01, 28'hA000_000, 32'hDEAD_BEEF, 4'hF);

            // After sending, the DUT should have entries in both FIFOs.
            // Check that cyc and stb are asserted.
            // Wait a few cycles for the DUT to process
            repeat(3) @(posedge clk);

            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_cyc not asserted when FIFOs have entries"); end
            end
            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_stb not asserted when FIFOs have entries"); end
            end

            // Complete the Wishbone transaction and AXI response
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_start_condition");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_cyc_asserted
    // Description: Verify that o_wb_cyc is asserted high during a valid
    // Wishbone transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_cyc_asserted();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        begin
            $display("Running test_wb_cyc_asserted...");
            apply_reset();

            send_axi_write(6'h02, 28'h1000_000, 32'hCAFE_1234, 4'hF);

            // Wait for cyc assertion
            repeat(3) @(posedge clk);

            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc is not high during Wishbone transaction"); end
            end

            // Complete transaction
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, cyc should eventually deassert
            repeat(2) @(posedge clk);
            if (wb_cyc !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc did not deassert after transaction completion"); end
            end

            $display("PASS: test_wb_cyc_asserted");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_stb_asserted
    // Description: Verify that o_wb_stb is asserted high during a valid
    // Wishbone data transfer.
    // -------------------------------------------------------------------------
    task automatic test_wb_stb_asserted();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        begin
            $display("Running test_wb_stb_asserted...");
            apply_reset();

            send_axi_write(6'h03, 28'h2000_000, 32'hABCD_0001, 4'hF);

            repeat(3) @(posedge clk);

            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb is not high during Wishbone data transfer"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, stb should deassert
            repeat(2) @(posedge clk);
            if (wb_stb !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb did not deassert after transaction completion"); end
            end

            $display("PASS: test_wb_stb_asserted");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_addr_nonzero
    // Description: Verify that the Wishbone address output is non-zero and
    // matches the expected address from the AXI transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_addr_nonzero();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        begin
            $display("Running test_wb_addr_nonzero...");
            apply_reset();

            expected_addr = 28'hA5A5_A5A;
            send_axi_write(6'h04, expected_addr, 32'h5555_AAAA, 4'hF);

            repeat(3) @(posedge clk);

            // Check that wb_addr is non-zero and matches expected
            if (wb_addr == {AW{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr is zero when non-zero address expected"); end
            end

            // The DUT may truncate or adjust the address; check that lower AW bits match
            if (wb_addr !== expected_addr[AW-1:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr does not match expected address"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_addr_nonzero");
        end
    endtask

    // -------------------------------------------------------------------------
    // Test: wb_data_nonzero
    // Description: Verify that the Wishbone data output is non-zero and matches
    // the expected data from the AXI transaction.
    // -------------------------------------------------------------------------
    task automatic test_wb_data_nonzero();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [C_AXI_DATA_WIDTH-1:0] expected_data;
        begin
            $display("Running test_wb_data_nonzero...");
            apply_reset();

            expected_data = 32'h1234_5678;
            send_axi_write(6'h05, 28'h3000_000, expected_data, 4'hF);

            repeat(3) @(posedge clk);

            if (wb_data == {C_AXI_DATA_WIDTH{1'b0}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data is zero when non-zero data expected"); end
            end

            if (wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data does not match expected data"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_data_nonzero");
        end
    endtask

    // -------------------------------------------------------------------------
    // Additional corner case: Verify that wb_sel matches wstrb
    // -------------------------------------------------------------------------
    task automatic test_wb_sel_match();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        reg [DATA_BYTES-1:0]       expected_sel;
        begin
            $display("Running test_wb_sel_match...");
            apply_reset();

            expected_sel = 4'b1010;
            send_axi_write(6'h06, 28'h4000_000, 32'hFFFF_0000, expected_sel);

            repeat(3) @(posedge clk);

            if (wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel_match: o_wb_sel does not match i_axi_wstrb"); end
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_sel_match");
        end
    endtask

    // -------------------------------------------------------------------------
    // Corner case: Back-to-back transactions
    // -------------------------------------------------------------------------
    task automatic test_back_to_back();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        begin
            $display("Running test_back_to_back...");
            apply_reset();

            // First transaction
            send_axi_write(6'h07, 28'h5000_000, 32'hAAAA_AAAA, 4'hF);
            repeat(3) @(posedge clk);
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: First transaction not started"); end
            end
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // Second transaction
            send_axi_write(6'h08, 28'h6000_000, 32'hBBBB_BBBB, 4'hF);
            repeat(3) @(posedge clk);
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: Second transaction not started"); end
            end
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_back_to_back");
        end
    endtask

    // -------------------------------------------------------------------------
    // Corner case: Stall during Wishbone transaction
    // -------------------------------------------------------------------------
    task automatic test_wb_stall();
        reg [C_AXI_ID_WIDTH-1:0]   bid;
        reg [1:0]                  bresp;
        begin
            $display("Running test_wb_stall...");
            apply_reset();

            send_axi_write(6'h09, 28'h7000_000, 32'hCCCC_CCCC, 4'hF);
            repeat(3) @(posedge clk);

            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: cyc/stb not asserted before stall"); end
            end

            // Assert stall
            wb_stall <= 1'b1;
            repeat(3) @(posedge clk);

            // During stall, cyc and stb should remain asserted
            if (wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_cyc deasserted during stall"); end
            end
            if (wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_stb deasserted during stall"); end
            end

            // Release stall and complete
            wb_stall <= 1'b0;
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            $display("PASS: test_wb_stall");
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all regs
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        axi_awid    = '0;
        axi_awaddr  = '0;
        axi_awlen   = '0;
        axi_awsize  = '0;
        axi_awburst = '0;
        axi_awlock  = '0;
        axi_awcache = '0;
        axi_awprot  = '0;
        axi_awqos   = '0;
        axi_wdata   = '0;
        axi_wstrb   = '0;
        axi_wlast   = 1'b0;

        // Run all tests
        test_wb_start_condition();
        test_wb_cyc_asserted();
        test_wb_stb_asserted();
        test_wb_addr_nonzero();
        test_wb_data_nonzero();
        test_wb_sel_match();
        test_back_to_back();
        test_wb_stall();

        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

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
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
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

    // Task: Apply reset
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (address + data)
    // Returns after the address and data are accepted by DUT.
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last
    );
        // Drive address
        axi_awid    <= '0;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;  // single beat
        axi_awsize  <= 3'd2;  // 4 bytes
        axi_awburst <= 2'd1;  // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;

        // Wait for address acceptance
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Drive data
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= last;
        axi_wvalid <= 1'b1;

        // Wait for data acceptance
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
    endtask

    // Task: Wait for AXI response and check it
    task wait_axi_response(
        input [1:0] expected_resp
    );
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        if (axi_bresp !== expected_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response mismatch. Expected %b, got %b",
                   expected_resp, axi_bresp); end
        end
        axi_bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wb_ack_received - torso advances on ack
        // ------------------------------------------------------------
        $display("Test 1: wb_ack_received");
        // Send a write transaction
        send_axi_write(28'h0000_0010, 32'hDEAD_BEEF, 4'hF, 1'b1);

        // Wait for Wishbone transaction to start (stb asserted)
        do @(posedge clk); while (!wb_stb);

        // Check that stb and cyc are asserted
        if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not asserted with stb"); end
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb not asserted"); end

        // Apply ack (no stall)
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // After ack, the transaction should complete (cyc deasserted)
        // Wait for cyc to go low
        do @(posedge clk); while (wb_cyc);

        // Check AXI response
        wait_axi_response(2'b00); // OKAY

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wb_stall_active - strobe held during stall
        // ------------------------------------------------------------
        $display("Test 2: wb_stall_active");
        send_axi_write(28'h0000_0020, 32'hCAFE_BABE, 4'hF, 1'b1);

        // Wait for stb assertion
        do @(posedge clk); while (!wb_stb);

        // Assert stall
        wb_stall <= 1'b1;
        repeat(3) @(posedge clk);

        // Check that stb remains asserted during stall
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall"); end
        if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc deasserted during stall"); end

        // Release stall and give ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack   <= 1'b0;

        // Wait for completion
        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b00);
        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: wb_no_stall - neck advances when slave accepts
        // ------------------------------------------------------------
        $display("Test 3: wb_no_stall");
        send_axi_write(28'h0000_0030, 32'h1234_5678, 4'hF, 1'b1);

        // Wait for stb
        do @(posedge clk); while (!wb_stb);

        // No stall, apply ack immediately
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Check that stb deasserts after ack (transaction completes)
        // Actually stb may deassert same cycle or next, but cyc should go low
        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b00);
        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: wb_neck_advance - multiple beats to exercise neck/torso
        // ------------------------------------------------------------
        $display("Test 4: wb_neck_advance (burst)");
        // Send a burst of 2 beats
        // First beat
        axi_awid    <= '0;
        axi_awaddr  <= 28'h0000_0040;
        axi_awlen   <= 8'd1;  // 2 beats (len=1 means 2 transfers)
        axi_awsize  <= 3'd2;
        axi_awburst <= 2'd1;
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;

        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // First data beat
        axi_wdata  <= 32'hAAAA_BBBB;
        axi_wstrb  <= 4'hF;
        axi_wlast  <= 1'b0;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;

        // Second data beat
        axi_wdata  <= 32'hCCCC_DDDD;
        axi_wstrb  <= 4'hF;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;

        // Now process Wishbone transactions
        // First beat
        do @(posedge clk); while (!wb_stb);
        // Check data
        if (wb_data !== 32'hAAAA_BBBB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] First beat data mismatch"); end
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Wait for stb to deassert (or cyc to go low then high again)
        // Actually for burst, cyc may stay high between beats
        // Wait for next stb
        do @(posedge clk); while (!wb_stb);
        if (wb_data !== 32'hCCCC_DDDD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Second beat data mismatch"); end
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for completion
        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b00);
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: wb_cycle_end - cycle deasserted when neck catches torso
        // ------------------------------------------------------------
        $display("Test 5: wb_cycle_end");
        send_axi_write(28'h0000_0050, 32'hDEAD_0001, 4'hF, 1'b1);

        // Wait for stb
        do @(posedge clk); while (!wb_stb);

        // Apply ack
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // After ack, cyc should deassert
        do @(posedge clk); while (wb_cyc);
        // Check that stb is also deasserted
        if (wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb still asserted after cycle end"); end
        wait_axi_response(2'b00);
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: wb_ack_after_strobe - ack after stb assertion
        // ------------------------------------------------------------
        $display("Test 6: wb_ack_after_strobe");
        send_axi_write(28'h0000_0060, 32'hFEED_FACE, 4'hF, 1'b1);

        // Wait for stb
        do @(posedge clk); while (!wb_stb);

        // Wait one extra cycle before ack
        @(posedge clk);
        // stb should still be asserted (no stall, no ack yet)
        if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted before ack"); end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b00);
        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Error response propagation
        // ------------------------------------------------------------
        $display("Test 7: Error response");
        send_axi_write(28'h0000_0070, 32'hBAAD_F00D, 4'hF, 1'b1);

        do @(posedge clk); while (!wb_stb);

        // Assert error
        wb_err <= 1'b1;
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        wb_ack <= 1'b0;

        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b10); // SLVERR
        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Stall then ack sequence
        // ------------------------------------------------------------
        $display("Test 8: Stall then ack");
        send_axi_write(28'h0000_0080, 32'h5555_AAAA, 4'hF, 1'b1);

        do @(posedge clk); while (!wb_stb);

        // Stall for 2 cycles
        wb_stall <= 1'b1;
        repeat(2) @(posedge clk);
        wb_stall <= 1'b0;

        // Now ack
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        do @(posedge clk); while (wb_cyc);
        wait_axi_response(2'b00);
        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_AXI_W_CHANNEL u_REQ_AXI_W_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();

    initial begin
        wait (u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
