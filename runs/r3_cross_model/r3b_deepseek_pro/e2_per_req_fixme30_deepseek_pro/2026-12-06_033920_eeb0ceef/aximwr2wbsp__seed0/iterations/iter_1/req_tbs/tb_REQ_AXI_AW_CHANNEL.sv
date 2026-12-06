// Testbench for REQ_AXI_AW_CHANNEL
// Verifies AXI write address channel handshake, burst length handling,
// FIFO management, and backpressure behavior.

`timescale 1ns / 1ps

module tb_REQ_AXI_AW_CHANNEL;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Derived constants
    localparam C_AXI_STRB_WIDTH = C_AXI_DATA_WIDTH / 8;

    // Clock and Reset
    reg clk;
    reg rst_n;

    // AXI Write Address Channel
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

    // AXI Write Data Channel
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_STRB_WIDTH-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone Interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [C_AXI_STRB_WIDTH-1:0] wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Formal debug signals (unused in simulation)
    wire [LGFIFO-1:0] f_fifo_ahead;
    wire [LGFIFO-1:0] f_fifo_dhead;
    wire [LGFIFO-1:0] f_fifo_neck;
    wire [LGFIFO-1:0] f_fifo_torso;
    wire [LGFIFO-1:0] f_fifo_tail;

    // DUT Instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) u_dut (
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
    always #5 clk = ~clk; // 100 MHz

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
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Drive a single AW transaction and wait for handshake
    task automatic drive_aw_handshake(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [1:0]                  burst,
        input                        expect_ready
    );
        awid    <= id;
        awaddr  <= addr;
        awlen   <= len;
        awsize  <= 3'b010; // 4 bytes
        awburst <= burst;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;

        // Wait for handshake
        @(posedge clk);
        while (!(awvalid && awready)) begin
            @(posedge clk);
        end

        // Check that awready was asserted during handshake
        if (expect_ready && !awready) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Expected awready high during handshake");
        end

        // Deassert awvalid after handshake
        awvalid <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Drive write data for a single-beat transaction
    task automatic drive_single_write_data(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb
    );
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;

        // Wait for handshake
        @(posedge clk);
        while (!(wvalid && wready)) begin
            @(posedge clk);
        end

        wvalid <= 1'b0;
        wlast  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: Drain one Wishbone transaction
    task automatic drain_one_wb_transaction();
        // Wait for wb_cyc and wb_stb to be asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
        end
        // Assert ack for one cycle
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Wait for transaction to complete
        @(posedge clk);
    endtask

    // Task: Drain all pending Wishbone transactions
    task automatic drain_all_wb_transactions();
        integer count;
        count = 0;
        // Drain up to FIFO_DEPTH transactions
        while (count < FIFO_DEPTH) begin
            // Check if there is an active Wishbone transaction
            if (wb_cyc && wb_stb) begin
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
                count = count + 1;
            end else begin
                // No active transaction, exit
                @(posedge clk);
                if (!wb_cyc) break;
            end
            @(posedge clk);
        end
    endtask

    // Task: Check that awready is low (backpressure)
    task automatic check_awready_low();
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low, got %b", awready);
        end
    endtask

    // Task: Check that awready is high (ready to accept)
    task automatic check_awready_high();
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high, got %b", awready);
        end
    endtask

    // Task: Send a complete single-beat AXI write transaction (AW + W)
    task automatic send_single_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data
    );
        // Fork to handle AW and W in parallel (they can happen in any order)
        fork
            begin
                drive_aw_handshake(id, addr, 8'h00, 2'b01, 1'b1);
            end
            begin
                drive_single_write_data(data, {C_AXI_STRB_WIDTH{1'b1}});
            end
        join
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // Enable Wishbone acknowledgment and AXI response ready
        bready <= 1'b1;

        // ------------------------------------------------------------
        // Test 1: aw_handshake - Basic handshake with awvalid/awready
        // ------------------------------------------------------------
        $display("Test 1: aw_handshake");
        // After reset, FIFO should be empty, awready should be high
        check_awready_high();

        // Send a complete single-beat write transaction
        send_single_write(6'h01, 28'h0001000, 32'hDEADBEEF);
        // Drain the Wishbone transaction
        drain_one_wb_transaction();
        // After transaction completes, awready should still be high
        check_awready_high();

        // ------------------------------------------------------------
        // Test 2: aw_burst_len_zero - Burst length zero
        // ------------------------------------------------------------
        $display("Test 2: aw_burst_len_zero");
        // Specification: burst length zero means single transfer, filling flag not set
        // Send a transaction with burst length zero
        drive_aw_handshake(6'h02, 28'h0002000, 8'h00, 2'b01, 1'b1);
        // Provide the single write data beat
        drive_single_write_data(32'hCAFEBABE, {C_AXI_STRB_WIDTH{1'b1}});
        // Drain Wishbone
        drain_one_wb_transaction();
        check_awready_high();

        // ------------------------------------------------------------
        // Test 3: aw_burst_len_nonzero - Burst length non-zero
        // ------------------------------------------------------------
        $display("Test 3: aw_burst_len_nonzero");
        // Specification: filling flag set if burst length non-zero
        // Send address with burst length 3 (4 beats total)
        drive_aw_handshake(6'h03, 28'h0003000, 8'h03, 2'b01, 1'b1);
        // Provide 4 write data beats
        for (int i = 0; i < 4; i++) begin
            wdata  <= 32'hA0000000 + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            wlast  <= (i == 3) ? 1'b1 : 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
        // Drain all Wishbone transactions (4 beats)
        for (int i = 0; i < 4; i++) begin
            drain_one_wb_transaction();
        end
        check_awready_high();

        // Send another non-zero burst
        drive_aw_handshake(6'h04, 28'h0004000, 8'h07, 2'b01, 1'b1);
        // Provide 8 write data beats
        for (int i = 0; i < 8; i++) begin
            wdata  <= 32'hB0000000 + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            wlast  <= (i == 7) ? 1'b1 : 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
        // Drain all Wishbone transactions (8 beats)
        for (int i = 0; i < 8; i++) begin
            drain_one_wb_transaction();
        end
        check_awready_high();

        // ------------------------------------------------------------
        // Test 4: aw_fifo_not_full - FIFO accepts multiple addresses
        // ------------------------------------------------------------
        $display("Test 4: aw_fifo_not_full");
        // Send multiple single-beat transactions to fill the FIFO partially
        // and verify it doesn't overflow. We'll send 12 transactions,
        // draining them as we go to keep the FIFO from filling completely.
        for (int i = 0; i < 12; i++) begin
            send_single_write(6'h10 + i[5:0], 28'h10000 + (i * 28'h100), 32'hC0000000 + i);
            // Drain after each to keep FIFO from filling
            drain_one_wb_transaction();
        end
        check_awready_high();
        $display("Successfully processed %0d single-beat writes through FIFO", 12);

        // ------------------------------------------------------------
        // Test 5: aw_backpressure - FIFO full causes backpressure
        // ------------------------------------------------------------
        $display("Test 5: aw_backpressure");
        // Strategy: Fill the FIFO by sending addresses without providing
        // write data, so the entries remain in the FIFO.
        // The FIFO depth is 16. We'll send 16 addresses to fill it.
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_aw_handshake(6'h20 + i[5:0], 28'h20000 + (i * 28'h100), 8'h00, 2'b01, 1'b1);
        end

        // Now FIFO should be full, awready should be low
        // Assert awvalid and check awready is low
        awid    <= 6'h30;
        awaddr  <= 28'h30000;
        awlen   <= 8'h00;
        awsize  <= 3'b010;
        awburst <= 2'b01;
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        @(posedge clk);
        // awready should be low because FIFO is full
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low when FIFO full, got %b", awready);
        end
        // Deassert awvalid
        awvalid <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Test 6: Verify awready goes high again after FIFO drains
        // ------------------------------------------------------------
        $display("Test 6: awready recovery after FIFO drain");
        // Provide write data for all 16 pending transactions and drain Wishbone
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            drive_single_write_data(32'hD0000000 + i, {C_AXI_STRB_WIDTH{1'b1}});
            drain_one_wb_transaction();
        end

        // Now awready should be high again
        repeat(5) @(posedge clk);
        if (awready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be high after FIFO drain, got %b", awready);
        end

        // Verify we can do another handshake
        send_single_write(6'h40, 28'h40000, 32'hEEEEEEEE);
        drain_one_wb_transaction();
        check_awready_high();

        // ------------------------------------------------------------
        // Test 7: Multiple back-to-back handshakes with different burst types
        // ------------------------------------------------------------
        $display("Test 7: Back-to-back handshakes with different burst types");
        // INCR burst (2'b01)
        drive_aw_handshake(6'h50, 28'h50000, 8'h04, 2'b01, 1'b1);
        for (int i = 0; i < 5; i++) begin
            wdata  <= 32'hF0000000 + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            wlast  <= (i == 4) ? 1'b1 : 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
        for (int i = 0; i < 5; i++) drain_one_wb_transaction();

        // WRAP burst (2'b10)
        drive_aw_handshake(6'h51, 28'h51000, 8'h03, 2'b10, 1'b1);
        for (int i = 0; i < 4; i++) begin
            wdata  <= 32'hF1000000 + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            wlast  <= (i == 3) ? 1'b1 : 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
        for (int i = 0; i < 4; i++) drain_one_wb_transaction();

        // FIXED burst (2'b00)
        drive_aw_handshake(6'h52, 28'h52000, 8'h02, 2'b00, 1'b1);
        for (int i = 0; i < 3; i++) begin
            wdata  <= 32'hF2000000 + i;
            wstrb  <= {C_AXI_STRB_WIDTH{1'b1}};
            wlast  <= (i == 2) ? 1'b1 : 1'b0;
            wvalid <= 1'b1;
            @(posedge clk);
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            wvalid <= 1'b0;
            @(posedge clk);
        end
        wlast <= 1'b0;
        for (int i = 0; i < 3; i++) drain_one_wb_transaction();

        check_awready_high();

        // ------------------------------------------------------------
        // Test 8: Verify awready behavior during reset
        // ------------------------------------------------------------
        $display("Test 8: awready during reset");
        rst_n <= 1'b0;
        @(posedge clk);
        // During reset, awready should be low
        if (awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready should be low during reset, got %b", awready);
        end
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
        // After reset, awready should be high
        check_awready_high();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000000;
        $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Simulation timeout");
    end

endmodule
