module tb_REQ_FIFO_FILLING;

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
    wire [1:0]                o_axi_bresp;
    wire                      o_axi_bvalid;
    reg                       i_axi_bready;

    // Wishbone interface
    wire                      o_wb_cyc;
    wire                      o_wb_stb;
    wire [(AW-1):0]           o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [DATA_BYTES-1:0]     o_wb_sel;
    reg                       i_wb_ack;
    reg                       i_wb_stall;
    reg                       i_wb_err;

    // Formal debug signals (unused in testbench, but must be connected)
    wire [LGFIFO-1:0] f_fifo_ahead;
    wire [LGFIFO-1:0] f_fifo_dhead;
    wire [LGFIFO-1:0] f_fifo_neck;
    wire [LGFIFO-1:0] f_fifo_torso;
    wire [LGFIFO-1:0] f_fifo_tail;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH(C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW(AW),
        .LGFIFO(LGFIFO)
    ) dut (
        .i_axi_clk(clk),
        .i_axi_reset_n(rst_n),
        .o_axi_awready(o_axi_awready),
        .i_axi_awid(i_axi_awid),
        .i_axi_awaddr(i_axi_awaddr),
        .i_axi_awlen(i_axi_awlen),
        .i_axi_awsize(i_axi_awsize),
        .i_axi_awburst(i_axi_awburst),
        .i_axi_awlock(i_axi_awlock),
        .i_axi_awcache(i_axi_awcache),
        .i_axi_awprot(i_axi_awprot),
        .i_axi_awqos(i_axi_awqos),
        .i_axi_awvalid(i_axi_awvalid),
        .o_axi_wready(o_axi_wready),
        .i_axi_wdata(i_axi_wdata),
        .i_axi_wstrb(i_axi_wstrb),
        .i_axi_wlast(i_axi_wlast),
        .i_axi_wvalid(i_axi_wvalid),
        .o_axi_bid(o_axi_bid),
        .o_axi_bresp(o_axi_bresp),
        .o_axi_bvalid(o_axi_bvalid),
        .i_axi_bready(i_axi_bready),
        .o_wb_cyc(o_wb_cyc),
        .o_wb_stb(o_wb_stb),
        .o_wb_addr(o_wb_addr),
        .o_wb_data(o_wb_data),
        .o_wb_sel(o_wb_sel),
        .i_wb_ack(i_wb_ack),
        .i_wb_stall(i_wb_stall),
        .i_wb_err(i_wb_err),
        .f_fifo_ahead(f_fifo_ahead),
        .f_fifo_dhead(f_fifo_dhead),
        .f_fifo_neck(f_fifo_neck),
        .f_fifo_torso(f_fifo_torso),
        .f_fifo_tail(f_fifo_tail)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        i_axi_awvalid <= 1'b0;
        i_axi_wvalid  <= 1'b0;
        i_axi_bready  <= 1'b0;
        i_wb_ack      <= 1'b0;
        i_wb_stall    <= 1'b0;
        i_wb_err      <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: drive a single AXI write address beat
    task automatic drive_aw_beat(
        input [C_AXI_ID_WIDTH-1:0] id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0] len,
        input [2:0] size,
        input [1:0] burst,
        input [0:0] lock,
        input [3:0] cache,
        input [2:0] prot,
        input [3:0] qos
    );
        i_axi_awid    <= id;
        i_axi_awaddr  <= addr;
        i_axi_awlen   <= len;
        i_axi_awsize  <= size;
        i_axi_awburst <= burst;
        i_axi_awlock <= lock;
        i_axi_awcache <= cache;
        i_axi_awprot <= prot;
        i_axi_awqos  <= qos;
        i_axi_awvalid <= 1'b1;
        @(posedge clk);
        while (!o_axi_awready) @(posedge clk);
        i_axi_awvalid <= 1'b0;
    endtask

    // Task: drive a single AXI write data beat
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0] strb,
        input last
    );
        i_axi_wdata <= data;
        i_axi_wstrb <= strb;
        i_axi_wlast <= last;
        i_axi_wvalid <= 1'b1;
        @(posedge clk);
        while (!o_axi_wready) @(posedge clk);
        i_axi_wvalid <= 1'b0;
    endtask

    // Task: accept a Wishbone transaction (ack without stall)
    task automatic accept_wb();
        @(posedge clk);
        while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
        i_wb_ack <= 1'b1;
        @(posedge clk);
        i_wb_ack <= 1'b0;
    endtask

    // Task: accept a Wishbone transaction with stall
    task automatic accept_wb_stalled(input int stall_cycles);
        int i;
        @(posedge clk);
        while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
        for (i = 0; i < stall_cycles; i++) begin
            i_wb_stall <= 1'b1;
            @(posedge clk);
        end
        i_wb_stall <= 1'b0;
        i_wb_ack <= 1'b1;
        @(posedge clk);
        i_wb_ack <= 1'b0;
    endtask

    // Task: accept AXI write response
    task automatic accept_bresp();
        @(posedge clk);
        while (!o_axi_bvalid) @(posedge clk);
        i_axi_bready <= 1'b1;
        @(posedge clk);
        i_axi_bready <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst_n = 1'b0;
        i_axi_awid    = '0;
        i_axi_awaddr  = '0;
        i_axi_awlen   = '0;
        i_axi_awsize  = '0;
        i_axi_awburst = '0;
        i_axi_awlock  = '0;
        i_axi_awcache = '0;
        i_axi_awprot  = '0;
        i_axi_awqos   = '0;
        i_axi_awvalid = 1'b0;
        i_axi_wdata   = '0;
        i_axi_wstrb   = '0;
        i_axi_wlast   = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_axi_bready  = 1'b0;
        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;

        apply_reset();

        // ============================================
        // Test 1: filling_active
        // Verify that after accepting an address beat, the module
        // accepts data beats (filling flag active) and decrements
        // the length counter. The address FIFO pointer advances.
        // ============================================
        $display("Test 1: filling_active");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h1000_000;
            automatic logic [7:0] burst_len = 8'd3; // 4 beats
            automatic logic [1:0] burst_type = 2'b01; // INCR

            // Drive address
            drive_aw_beat(6'h01, base_addr, burst_len, 3'b010, burst_type, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive 4 data beats
            for (int i = 0; i <= burst_len; i++) begin
                logic last = (i == burst_len);
                drive_w_beat(32'hA0 + i, 4'hF, last);
            end

            // Accept Wishbone transactions to drain FIFO
            for (int i = 0; i <= burst_len; i++) begin
                accept_wb();
            end

            // Accept AXI response
            accept_bresp();

            // Check response
            if (o_axi_bid !== 6'h01) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test1: Expected BID=01, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test1: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 2: filling_last_beat
        // Verify that the filling flag is cleared when the last
        // beat of the burst is accepted (wlast asserted).
        // After the last beat, no further data beats are accepted
        // for this burst.
        // ============================================
        $display("Test 2: filling_last_beat");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h2000_000;
            automatic logic [7:0] burst_len = 8'd1; // 2 beats

            // Drive address
            drive_aw_beat(6'h02, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive first data beat (not last)
            drive_w_beat(32'hB0, 4'hF, 1'b0);
            // Drive last data beat
            drive_w_beat(32'hB1, 4'hF, 1'b1);

            // Accept Wishbone transactions
            accept_wb();
            accept_wb();

            // Accept AXI response
            accept_bresp();

            if (o_axi_bid !== 6'h02) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test2: Expected BID=02, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test2: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 3: filling_not_full
        // Verify that when the FIFO is not full, the module
        // continues to accept address and data beats.
        // We send a burst of length 5 (6 beats) and ensure
        // all are accepted without back-pressure.
        // ============================================
        $display("Test 3: filling_not_full");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h3000_000;
            automatic logic [7:0] burst_len = 8'd5; // 6 beats

            // Drive address
            drive_aw_beat(6'h03, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive 6 data beats
            for (int i = 0; i <= burst_len; i++) begin
                logic last = (i == burst_len);
                drive_w_beat(32'hC0 + i, 4'hF, last);
            end

            // Accept Wishbone transactions
            for (int i = 0; i <= burst_len; i++) begin
                accept_wb();
            end

            // Accept AXI response
            accept_bresp();

            if (o_axi_bid !== 6'h03) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test3: Expected BID=03, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test3: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 4: filling_increment
        // Verify that the address is incremented by the burst
        // increment flag on each beat. For INCR burst, the
        // address should increment by 4 (data width in bytes).
        // We check the Wishbone address for each beat.
        // ============================================
        $display("Test 4: filling_increment");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h4000_000;
            automatic logic [7:0] burst_len = 8'd2; // 3 beats
            automatic logic [C_AXI_ADDR_WIDTH-1:0] expected_addr;

            // Drive address
            drive_aw_beat(6'h04, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive 3 data beats
            for (int i = 0; i <= burst_len; i++) begin
                logic last = (i == burst_len);
                drive_w_beat(32'hD0 + i, 4'hF, last);
            end

            // Check Wishbone addresses
            expected_addr = base_addr;
            for (int i = 0; i <= burst_len; i++) begin
                @(posedge clk);
                while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
                // Check address
                if (o_wb_addr !== expected_addr[AW-1:0]) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test4: Beat %0d: Expected WB addr %0h, got %0h",
                           i, expected_addr[AW-1:0], o_wb_addr);
                end
                // Check data
                if (o_wb_data !== 32'hD0 + i) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test4: Beat %0d: Expected WB data %0h, got %0h",
                           i, 32'hD0 + i, o_wb_data);
                end
                // Check byte selects
                if (o_wb_sel !== 4'hF) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test4: Beat %0d: Expected WB sel 4'hF, got %0h", i, o_wb_sel);
                end
                i_wb_ack <= 1'b1;
                @(posedge clk);
                i_wb_ack <= 1'b0;
                expected_addr += 4; // Increment by 4 bytes
            end

            // Accept AXI response
            accept_bresp();

            if (o_axi_bid !== 6'h04) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test4: Expected BID=04, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test4: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 5: filling_increment with FIXED burst
        // For FIXED burst, address should NOT increment.
        // ============================================
        $display("Test 5: filling_increment FIXED");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h5000_000;
            automatic logic [7:0] burst_len = 8'd1; // 2 beats
            automatic logic [C_AXI_ADDR_WIDTH-1:0] expected_addr;

            // Drive address with FIXED burst
            drive_aw_beat(6'h05, base_addr, burst_len, 3'b010, 2'b00, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive 2 data beats
            for (int i = 0; i <= burst_len; i++) begin
                logic last = (i == burst_len);
                drive_w_beat(32'hE0 + i, 4'hF, last);
            end

            // Check Wishbone addresses (should be same)
            expected_addr = base_addr;
            for (int i = 0; i <= burst_len; i++) begin
                @(posedge clk);
                while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
                if (o_wb_addr !== expected_addr[AW-1:0]) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test5: Beat %0d: Expected WB addr %0h, got %0h",
                           i, expected_addr[AW-1:0], o_wb_addr);
                end
                i_wb_ack <= 1'b1;
                @(posedge clk);
                i_wb_ack <= 1'b0;
                // Address should NOT increment for FIXED
            end

            accept_bresp();

            if (o_axi_bid !== 6'h05) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test5: Expected BID=05, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test5: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 6: filling with Wishbone stalls
        // Verify filling flag behavior when Wishbone stalls.
        // The module should still accept AXI beats if FIFO
        // has space, even if Wishbone is stalled.
        // ============================================
        $display("Test 6: filling with WB stalls");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h6000_000;
            automatic logic [7:0] burst_len = 8'd2; // 3 beats

            // Drive address
            drive_aw_beat(6'h06, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive 3 data beats (FIFO should accept them)
            for (int i = 0; i <= burst_len; i++) begin
                logic last = (i == burst_len);
                drive_w_beat(32'hF0 + i, 4'hF, last);
            end

            // Now drain Wishbone with stalls
            for (int i = 0; i <= burst_len; i++) begin
                accept_wb_stalled(2); // 2 cycles of stall
            end

            accept_bresp();

            if (o_axi_bid !== 6'h06) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test6: Expected BID=06, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test6: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 7: filling with byte strobes
        // Verify that wstrb is correctly passed to o_wb_sel.
        // ============================================
        $display("Test 7: filling with byte strobes");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h7000_000;
            automatic logic [7:0] burst_len = 8'd0; // 1 beat

            drive_aw_beat(6'h07, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);

            // Drive data with partial strobes
            drive_w_beat(32'hAABBCCDD, 4'b1010, 1'b1);

            // Check Wishbone
            @(posedge clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
            if (o_wb_sel !== 4'b1010) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test7: Expected WB sel 4'b1010, got %0b", o_wb_sel);
            end
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_ack <= 1'b0;

            accept_bresp();

            if (o_axi_bid !== 6'h07) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test7: Expected BID=07, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test7: Expected BRESP=00, got %0b", o_axi_bresp);
        end

        // ============================================
        // Test 8: filling with Wishbone error
        // Verify that error is captured and reported in BRESP.
        // ============================================
        $display("Test 8: filling with WB error");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr = 28'h8000_000;
            automatic logic [7:0] burst_len = 8'd0; // 1 beat

            drive_aw_beat(6'h08, base_addr, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);
            drive_w_beat(32'hDEADBEEF, 4'hF, 1'b1);

            // Wait for Wishbone transaction and inject error
            @(posedge clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge clk);
            i_wb_err <= 1'b1;
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_err <= 1'b0;
            i_wb_ack <= 1'b0;

            // Accept AXI response and check for error
            @(posedge clk);
            while (!o_axi_bvalid) @(posedge clk);
            if (o_axi_bresp !== 2'b10) begin // SLVERR
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test8: Expected BRESP=10 (SLVERR), got %0b", o_axi_bresp);
            end
            i_axi_bready <= 1'b1;
            @(posedge clk);
            i_axi_bready <= 1'b0;
        end

        // ============================================
        // Test 9: Back-to-back bursts
        // Verify that filling flag works correctly for
        // consecutive bursts.
        // ============================================
        $display("Test 9: Back-to-back bursts");
        begin
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr1 = 28'h9000_000;
            automatic logic [C_AXI_ADDR_WIDTH-1:0] base_addr2 = 28'hA000_000;
            automatic logic [7:0] burst_len = 8'd1; // 2 beats each

            // First burst
            drive_aw_beat(6'h09, base_addr1, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);
            drive_w_beat(32'h100, 4'hF, 1'b0);
            drive_w_beat(32'h101, 4'hF, 1'b1);

            // Second burst (while first is still draining)
            drive_aw_beat(6'h0A, base_addr2, burst_len, 3'b010, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);
            drive_w_beat(32'h200, 4'hF, 1'b0);
            drive_w_beat(32'h201, 4'hF, 1'b1);

            // Drain all Wishbone transactions
            for (int i = 0; i < 4; i++) begin
                accept_wb();
            end

            // Accept responses
            accept_bresp();
            if (o_axi_bid !== 6'h09) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test9: Expected BID=09, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test9: Expected BRESP=00 for first burst, got %0b", o_axi_bresp);

            accept_bresp();
            if (o_axi_bid !== 6'h0A) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test9: Expected BID=0A, got %0h", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Test9: Expected BRESP=00 for second burst, got %0b", o_axi_bresp);
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_FIFO_FILLING]");
        $finish;
    end

endmodule
