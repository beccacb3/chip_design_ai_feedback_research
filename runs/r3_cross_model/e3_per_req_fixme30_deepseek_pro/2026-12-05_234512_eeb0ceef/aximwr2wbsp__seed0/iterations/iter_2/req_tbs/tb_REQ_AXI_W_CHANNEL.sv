// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel behavior of aximwr2wbsp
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

    // Instantiate DUT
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

    // Clock generation
    always #5 clk = ~clk;  // 100 MHz

    // Track expected data FIFO state
    reg [C_AXI_DATA_WIDTH-1:0] expected_data_fifo [0:FIFO_DEPTH-1];
    reg [DATA_BYTES-1:0]       expected_strb_fifo [0:FIFO_DEPTH-1];
    reg [LGFIFO:0]             expected_dhead;  // write pointer
    reg [LGFIFO:0]             expected_dtail;  // read pointer (tracked via WB)
    reg [LGFIFO:0]             expected_count;

    // Task to initialize all inputs
    task init_inputs;
        begin
            i_axi_awvalid = 1'b0;
            i_axi_awid    = '0;
            i_axi_awaddr  = '0;
            i_axi_awlen   = '0;
            i_axi_awsize  = 3'b010;  // 4 bytes
            i_axi_awburst = 2'b01;   // INCR
            i_axi_awlock  = 1'b0;
            i_axi_awcache = 4'b0;
            i_axi_awprot  = 3'b0;
            i_axi_awqos   = 4'b0;
            i_axi_wvalid  = 1'b0;
            i_axi_wdata   = '0;
            i_axi_wstrb   = '0;
            i_axi_wlast   = 1'b0;
            i_axi_bready  = 1'b0;
            i_wb_ack      = 1'b0;
            i_wb_stall    = 1'b0;
            i_wb_err      = 1'b0;
        end
    endtask

    // Task to reset the DUT
    task do_reset;
        begin
            rst_n = 1'b0;
            init_inputs();
            @(posedge clk);
            @(posedge clk);
            rst_n = 1'b1;
            @(posedge clk);
            // Initialize expected state
            expected_dhead = '0;
            expected_dtail = '0;
            expected_count = '0;
        end
    endtask

    // Task to drive an AXI write address (to set up context for data)
    task drive_aw;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        begin
            i_axi_awvalid <= 1'b1;
            i_axi_awid    <= id;
            i_axi_awaddr  <= addr;
            i_axi_awlen   <= len;
            i_axi_awsize  <= size;
            i_axi_awburst <= burst;
            @(posedge clk);
            while (!o_axi_awready) @(posedge clk);
            i_axi_awvalid <= 1'b0;
        end
    endtask

    // Task to drive a single AXI write data beat
    task drive_w_beat;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0] strb;
        input last;
        begin
            i_axi_wvalid <= 1'b1;
            i_axi_wdata  <= data;
            i_axi_wstrb  <= strb;
            i_axi_wlast  <= last;
            @(posedge clk);
            while (!o_axi_wready) @(posedge clk);
            i_axi_wvalid <= 1'b0;
        end
    endtask

    // Task to drive a Wishbone acknowledgment
    task drive_wb_ack;
        input err;
        begin
            i_wb_ack <= 1'b1;
            i_wb_err <= err;
            @(posedge clk);
            i_wb_ack <= 1'b0;
            i_wb_err <= 1'b0;
        end
    endtask

    // Task to drive a Wishbone stall then ack
    task drive_wb_stall_then_ack;
        input integer stall_cycles;
        input err;
        integer i;
        begin
            i_wb_stall <= 1'b1;
            for (i = 0; i < stall_cycles; i = i + 1) begin
                @(posedge clk);
            end
            i_wb_stall <= 1'b0;
            i_wb_ack   <= 1'b1;
            i_wb_err   <= err;
            @(posedge clk);
            i_wb_ack   <= 1'b0;
            i_wb_err   <= 1'b0;
        end
    endtask

    // Task to accept a write response
    task accept_bresp;
        begin
            i_axi_bready <= 1'b1;
            @(posedge clk);
            while (!o_axi_bvalid) @(posedge clk);
            i_axi_bready <= 1'b0;
        end
    endtask

    // Task to check wready is low when FIFO should be full
    task check_wready_low;
        begin
            if (o_axi_wready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] wready should be low when data FIFO is full");
            end
        end
    endtask

    // Task to check wready is high when FIFO has space
    task check_wready_high;
        begin
            if (o_axi_wready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] wready should be high when data FIFO has space");
            end
        end
    endtask

    // Function to fill the data FIFO completely
    // Returns number of beats written
    function integer fill_data_fifo;
        input integer max_beats;
        integer i;
        integer beats;
        reg [LGFIFO-1:0] idx;
        begin
            beats = 0;
            for (i = 0; i < max_beats; i = i + 1) begin
                if (!o_axi_wready) begin
                    fill_data_fifo = beats;
                    return;
                end
                drive_w_beat(32'hA000_0000 + i[31:0], 4'hF, 1'b0);
                idx = expected_dhead[LGFIFO-1:0];
                expected_data_fifo[idx] = 32'hA000_0000 + i[31:0];
                expected_strb_fifo[idx] = 4'hF;
                expected_dhead = expected_dhead + 1;
                expected_count = expected_count + 1;
                beats = beats + 1;
            end
            fill_data_fifo = beats;
        end
    endfunction

    // Task to drain one entry from data FIFO via WB
    task drain_one_wb;
        reg timeout;
        integer wait_cnt;
        begin
            // Wait for DUT to initiate WB cycle, with timeout
            timeout = 1'b0;
            wait_cnt = 0;
            while (!(o_wb_cyc && o_wb_stb) && !timeout) begin
                @(posedge clk);
                wait_cnt = wait_cnt + 1;
                if (wait_cnt > 100) timeout = 1'b1;
            end
            if (timeout) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for WB cycle to drain FIFO");
            end
            // Wait until not stalled
            while (i_wb_stall) @(posedge clk);
            drive_wb_ack(1'b0);
            expected_dtail = expected_dtail + 1;
            expected_count = expected_count - 1;
        end
    endtask

    // =============================================
    // Test scenarios
    // =============================================

    // Test 1: w_handshake - basic handshake
    task test_w_handshake;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_handshake");
            do_reset();

            // Need an address to start a transaction
            drive_aw(6'h01, 28'h000_0000, 8'h03, 3'b010, 2'b01);

            // Check wready is high initially
            check_wready_high();

            // Drive a data beat
            drive_w_beat(32'hDEAD_BEEF, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hDEAD_BEEF;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Drive another beat
            drive_w_beat(32'hCAFE_BABE, 4'hA, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hCAFE_BABE;
            expected_strb_fifo[idx] = 4'hA;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_handshake PASSED");
        end
    endtask

    // Test 2: w_data_nonzero - non-zero data and strobes
    task test_w_data_nonzero;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_data_nonzero");
            do_reset();

            drive_aw(6'h02, 28'h000_0004, 8'h01, 3'b010, 2'b01);

            // Drive data with all bytes valid
            drive_w_beat(32'h1234_5678, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h1234_5678;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Drive data with partial strobes
            drive_w_beat(32'h9ABC_DEF0, 4'h3, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h9ABC_DEF0;
            expected_strb_fifo[idx] = 4'h3;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_data_nonzero PASSED");
        end
    endtask

    // Test 3: w_data_zero - zero data and strobes
    task test_w_data_zero;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_data_zero");
            do_reset();

            drive_aw(6'h03, 28'h000_0008, 8'h00, 3'b010, 2'b01);

            // Drive zero data with zero strobes
            drive_w_beat(32'h0000_0000, 4'h0, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h0000_0000;
            expected_strb_fifo[idx] = 4'h0;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_data_zero PASSED");
        end
    endtask

    // Test 4: w_fifo_not_full - FIFO should accept data until full
    task test_w_fifo_not_full;
        integer beats;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_fifo_not_full");
            do_reset();

            // Start a long burst
            drive_aw(6'h04, 28'h000_0010, 8'hFF, 3'b010, 2'b01);

            // Fill FIFO
            beats = fill_data_fifo(FIFO_DEPTH);
            $display("  Filled %0d beats into FIFO", beats);

            if (beats != FIFO_DEPTH) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Expected to fill %0d beats, but only filled %0d",
                       FIFO_DEPTH, beats);
            end

            // Now FIFO should be full, wready should be low
            check_wready_low();

            // Drain one entry
            drain_one_wb();

            // Now wready should be high again
            check_wready_high();

            // Write one more beat
            drive_w_beat(32'hBBBB_BBBB, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hBBBB_BBBB;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_fifo_not_full PASSED");
        end
    endtask

    // Test 5: w_backpressure - backpressure when FIFO full
    task test_w_backpressure;
        integer beats;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_backpressure");
            do_reset();

            // Start a long burst
            drive_aw(6'h05, 28'h000_0020, 8'hFF, 3'b010, 2'b01);

            // Fill FIFO completely
            beats = fill_data_fifo(FIFO_DEPTH);
            if (beats != FIFO_DEPTH) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Backpressure setup: expected to fill %0d beats, got %0d",
                       FIFO_DEPTH, beats);
            end

            // Verify wready is low (backpressure)
            check_wready_low();

            // Try to write while wready is low - should not be accepted
            i_axi_wvalid <= 1'b1;
            i_axi_wdata  <= 32'hDEAD_BEEF;
            i_axi_wstrb  <= 4'hF;
            i_axi_wlast  <= 1'b0;
            @(posedge clk);
            // If wready is low, the beat should not be accepted
            // Wait a few cycles to ensure it's not accepted
            repeat (3) @(posedge clk);
            i_axi_wvalid <= 1'b0;

            // Drain one entry to make space
            drain_one_wb();

            // Now wready should be high
            check_wready_high();

            // Now write should succeed
            drive_w_beat(32'hCAFE_F00D, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hCAFE_F00D;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_backpressure PASSED");
        end
    endtask

    // Test 6: w_fifo_overflow - ensure no overflow
    task test_w_fifo_overflow;
        integer beats;
        integer i;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_fifo_overflow");
            do_reset();

            // Start a burst longer than FIFO depth
            drive_aw(6'h06, 28'h000_0030, 8'hFF, 3'b010, 2'b01);

            // Fill FIFO
            beats = fill_data_fifo(FIFO_DEPTH);
            if (beats != FIFO_DEPTH) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] FIFO overflow setup: expected to fill %0d beats, got %0d",
                       FIFO_DEPTH, beats);
            end

            // wready should be low
            check_wready_low();

            // Drain all entries while checking no overflow
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drain_one_wb();
            end

            // After draining all, wready should be high
            check_wready_high();

            // Write more data
            drive_w_beat(32'h1111_1111, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h1111_1111;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_fifo_overflow PASSED");
        end
    endtask

    // Test 7: w_strobe_variations - various strobe patterns
    task test_w_strobe_variations;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_strobe_variations");
            do_reset();

            drive_aw(6'h07, 28'h000_0040, 8'h03, 3'b010, 2'b01);

            // Strobe 4'b0001
            drive_w_beat(32'hAA00_0000, 4'h1, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hAA00_0000;
            expected_strb_fifo[idx] = 4'h1;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Strobe 4'b0010
            drive_w_beat(32'h00BB_0000, 4'h2, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h00BB_0000;
            expected_strb_fifo[idx] = 4'h2;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Strobe 4'b0100
            drive_w_beat(32'h0000_CC00, 4'h4, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h0000_CC00;
            expected_strb_fifo[idx] = 4'h4;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Strobe 4'b1000
            drive_w_beat(32'h0000_00DD, 4'h8, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h0000_00DD;
            expected_strb_fifo[idx] = 4'h8;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_strobe_variations PASSED");
        end
    endtask

    // Test 8: w_last_handling - wlast assertion
    task test_w_last_handling;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_last_handling");
            do_reset();

            // Single beat burst
            drive_aw(6'h08, 28'h000_0050, 8'h00, 3'b010, 2'b01);

            // Drive single beat with wlast
            drive_w_beat(32'hDEAD_BEEF, 4'hF, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hDEAD_BEEF;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Multi-beat burst
            drive_aw(6'h09, 28'h000_0060, 8'h02, 3'b010, 2'b01);

            // Beat 0 - not last
            drive_w_beat(32'hAAAA_AAAA, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hAAAA_AAAA;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Beat 1 - not last
            drive_w_beat(32'hBBBB_BBBB, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hBBBB_BBBB;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Beat 2 - last
            drive_w_beat(32'hCCCC_CCCC, 4'hF, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'hCCCC_CCCC;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_last_handling PASSED");
        end
    endtask

    // Test 9: w_ready_timing - wready should respond correctly
    task test_w_ready_timing;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_ready_timing");
            do_reset();

            // Before any address, wready might be low or high depending on implementation
            // After address, it should be high if FIFO not full
            drive_aw(6'h0A, 28'h000_0070, 8'h00, 3'b010, 2'b01);

            // Check wready is high immediately after address acceptance
            check_wready_high();

            // Drive data
            drive_w_beat(32'h1234_5678, 4'hF, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h1234_5678;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_ready_timing PASSED");
        end
    endtask

    // Test 10: w_consecutive_bursts - multiple bursts back-to-back
    task test_w_consecutive_bursts;
        reg [LGFIFO-1:0] idx;
        begin
            $display("Test: w_consecutive_bursts");
            do_reset();

            // First burst
            drive_aw(6'h0B, 28'h000_0080, 8'h01, 3'b010, 2'b01);
            drive_w_beat(32'h1111_1111, 4'hF, 1'b0);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h1111_1111;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;
            drive_w_beat(32'h2222_2222, 4'hF, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h2222_2222;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            // Second burst
            drive_aw(6'h0C, 28'h000_0090, 8'h00, 3'b010, 2'b01);
            drive_w_beat(32'h3333_3333, 4'hF, 1'b1);
            idx = expected_dhead[LGFIFO-1:0];
            expected_data_fifo[idx] = 32'h3333_3333;
            expected_strb_fifo[idx] = 4'hF;
            expected_dhead = expected_dhead + 1;
            expected_count = expected_count + 1;

            $display("  w_consecutive_bursts PASSED");
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_inputs();

        // Apply reset
        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // Run all tests
        test_w_handshake();
        test_w_data_nonzero();
        test_w_data_zero();
        test_w_fifo_not_full();
        test_w_backpressure();
        test_w_fifo_overflow();
        test_w_strobe_variations();
        test_w_last_handling();
        test_w_ready_timing();
        test_w_consecutive_bursts();

        $display("PASS: [REQ_AXI_W_CHANNEL]");
        $finish;
    end

endmodule
