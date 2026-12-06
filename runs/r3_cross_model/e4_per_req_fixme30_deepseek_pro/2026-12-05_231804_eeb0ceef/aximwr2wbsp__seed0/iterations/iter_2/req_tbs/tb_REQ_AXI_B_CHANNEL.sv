module tb_REQ_AXI_B_CHANNEL;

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
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                wb_cyc;
    wire                wb_stb;
    wire [AW-1:0]       wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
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

    // Task: apply reset
    task apply_reset;
        begin
            rst_n <= 1'b0;
            // Initialize all inputs
            awid    <= '0;
            awaddr  <= '0;
            awlen   <= '0;
            awsize  <= '0;
            awburst <= '0;
            awlock  <= '0;
            awcache <= '0;
            awprot  <= '0;
            awqos   <= '0;
            awvalid <= 1'b0;
            wdata   <= '0;
            wstrb   <= '0;
            wlast   <= 1'b0;
            wvalid  <= 1'b0;
            bready  <= 1'b0;
            wb_ack  <= 1'b0;
            wb_stall<= 1'b0;
            wb_err  <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: drive AXI write address phase only
    task drive_axi_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        begin
            awid    <= id;
            awaddr  <= addr;
            awlen   <= len;
            awsize  <= 3'd2;   // 4 bytes per beat
            awburst <= 2'd1;   // INCR
            awlock  <= 1'b0;
            awcache <= 4'd0;
            awprot  <= 3'd0;
            awqos   <= 4'd0;
            awvalid <= 1'b1;

            // Wait for awready handshake
            do @(posedge clk); while (!awready);
            @(posedge clk);
            awvalid <= 1'b0;
            awid    <= '0;
            awaddr  <= '0;
            awlen   <= '0;
        end
    endtask

    // Task: drive AXI write data for a single beat (wlast=1)
    task drive_axi_wdata_single;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        begin
            wdata  <= data;
            wstrb  <= strb;
            wlast  <= 1'b1;
            wvalid <= 1'b1;

            // Wait for wready handshake
            do @(posedge clk); while (!wready);
            @(posedge clk);
            wvalid <= 1'b0;
            wlast  <= 1'b0;
            wdata  <= '0;
            wstrb  <= '0;
        end
    endtask

    // Task: complete a Wishbone transaction
    task complete_wb_transaction;
        input wb_error;
        begin
            // Wait for wb_cyc and wb_stb to be asserted
            do @(posedge clk); while (!(wb_cyc && wb_stb));

            // Apply wb_ack and optionally wb_err on the next cycle
            @(posedge clk);
            wb_ack <= 1'b1;
            wb_err <= wb_error;
            @(posedge clk);
            wb_ack <= 1'b0;
            wb_err <= 1'b0;
        end
    endtask

    // Task: drive a complete single-beat AXI write and complete Wishbone side
    task drive_axi_write_and_complete_wb;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [DATA_BYTES-1:0]       strb;
        input                        wb_error;
        output [C_AXI_ID_WIDTH-1:0]  exp_id;
        output [1:0]                 exp_resp;
        begin
            // Drive address phase
            drive_axi_aw(id, addr, 8'd0);

            // Drive data phase
            drive_axi_wdata_single(data, strb);

            // Complete Wishbone transaction
            complete_wb_transaction(wb_error);

            exp_id   = id;
            exp_resp = wb_error ? 2'b10 : 2'b00; // SLVERR or OKAY
        end
    endtask

    // Task: check B channel response and complete handshake
    task check_b_response;
        input [C_AXI_ID_WIDTH-1:0] exp_id;
        input [1:0]                exp_resp;
        begin
            // Wait for bvalid to be asserted
            do @(posedge clk); while (!bvalid);

            // Check ID
            if (bid !== exp_id) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid);
            end

            // Check response
            if (bresp !== exp_resp) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %b, got %b", exp_resp, bresp);
            end

            // Complete handshake by asserting bready
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // After handshake, bvalid should deassert within a few cycles
            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake");
            end
        end
    endtask

    // Task: check B channel response without completing handshake (for pending tests)
    task check_b_response_no_handshake;
        input [C_AXI_ID_WIDTH-1:0] exp_id;
        input [1:0]                exp_resp;
        begin
            if (bvalid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID not asserted when expected");
            end
            if (bid !== exp_id) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch while pending. Expected %0d, got %0d", exp_id, bid);
            end
            if (bresp !== exp_resp) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch while pending. Expected %b, got %b", exp_resp, bresp);
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: b_success - single transaction, no error
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_success");
            drive_axi_write_and_complete_wb(6'h01, 28'h000_0000, 32'hDEAD_BEEF, 4'hF, 1'b0, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 2: b_error - single transaction with Wishbone error
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_error");
            drive_axi_write_and_complete_wb(6'h02, 28'h000_0004, 32'hCAFE_BABE, 4'hF, 1'b1, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 3: b_id_nonzero - transaction with non-zero ID
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_id_nonzero");
            drive_axi_write_and_complete_wb(6'h2A, 28'h000_0008, 32'h1234_5678, 4'hF, 1'b0, exp_id, exp_resp);
            check_b_response(exp_id, exp_resp);
        end

        // ------------------------------------------------------------
        // Test 4: b_handshake - verify proper handshake (bvalid && bready)
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: b_handshake");
            drive_axi_write_and_complete_wb(6'h03, 28'h000_000C, 32'hAAAA_BBBB, 4'hF, 1'b0, exp_id, exp_resp);

            // Wait for bvalid
            do @(posedge clk); while (!bvalid);

            // Check ID and response while bvalid is high
            if (bid !== exp_id) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch in handshake test. Expected %0d, got %0d", exp_id, bid);
            end
            if (bresp !== exp_resp) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch in handshake test. Expected %b, got %b", exp_resp, bresp);
            end

            // Now assert bready
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // bvalid should deassert
            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake in handshake test");
            end
        end

        // ------------------------------------------------------------
        // Test 5: b_valid_pending - bvalid remains asserted until bready
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            integer                  wait_cnt;
            $display("Test: b_valid_pending");
            drive_axi_write_and_complete_wb(6'h04, 28'h000_0010, 32'hBBBB_CCCC, 4'hF, 1'b0, exp_id, exp_resp);

            // Wait for bvalid
            do @(posedge clk); while (!bvalid);

            // Keep bready low for several cycles, bvalid should stay high
            for (wait_cnt = 0; wait_cnt < 5; wait_cnt = wait_cnt + 1) begin
                @(posedge clk);
                check_b_response_no_handshake(exp_id, exp_resp);
            end

            // Now complete handshake
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after handshake in pending test");
            end
        end

        // ------------------------------------------------------------
        // Test 6: b_backpressure - multiple transactions, check FIFO behavior
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id [0:2];
            reg [1:0]                exp_resp [0:2];
            integer i;
            $display("Test: b_backpressure");

            // Send three transactions without accepting B responses
            for (i = 0; i < 3; i = i + 1) begin
                drive_axi_write_and_complete_wb(
                    6'h10 + i[5:0],
                    28'h000_0020 + (i * 4),
                    32'h1111_0000 + i,
                    4'hF,
                    (i == 1) ? 1'b1 : 1'b0, // second one has error
                    exp_id[i],
                    exp_resp[i]
                );
            end

            // Now accept all three responses in order
            for (i = 0; i < 3; i = i + 1) begin
                check_b_response(exp_id[i], exp_resp[i]);
            end
        end

        // ------------------------------------------------------------
        // Test 7: b_backpressure with interleaved bready
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id [0:1];
            reg [1:0]                exp_resp [0:1];
            $display("Test: b_backpressure_interleaved");

            // Send two transactions
            drive_axi_write_and_complete_wb(6'h20, 28'h000_0030, 32'h2222_3333, 4'hF, 1'b0, exp_id[0], exp_resp[0]);
            drive_axi_write_and_complete_wb(6'h21, 28'h000_0034, 32'h4444_5555, 4'hF, 1'b0, exp_id[1], exp_resp[1]);

            // Wait for first bvalid
            do @(posedge clk); while (!bvalid);
            if (bid !== exp_id[0]) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Backpressure interleaved: unexpected first BID. Expected %0d, got %0d", exp_id[0], bid);
            end

            // Accept first
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // Second should appear
            do @(posedge clk); while (!bvalid);
            if (bid !== exp_id[1]) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Backpressure interleaved: unexpected second BID. Expected %0d, got %0d", exp_id[1], bid);
            end

            // Accept second
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            repeat(3) @(posedge clk);
            if (bvalid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BVALID did not deassert after backpressure interleaved test");
            end
        end

        // ------------------------------------------------------------
        // Test 8: bresp encoding - OKAY (00) and SLVERR (10)
        // ------------------------------------------------------------
        begin
            reg [C_AXI_ID_WIDTH-1:0] exp_id;
            reg [1:0]                exp_resp;
            $display("Test: bresp_encoding");

            // OKAY
            drive_axi_write_and_complete_wb(6'h30, 28'h000_0040, 32'h0000_0001, 4'hF, 1'b0, exp_id, exp_resp);
            do @(posedge clk); while (!bvalid);
            if (bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP not OKAY. Expected 00, got %b", bresp);
            end
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // SLVERR
            drive_axi_write_and_complete_wb(6'h31, 28'h000_0044, 32'h0000_0002, 4'hF, 1'b1, exp_id, exp_resp);
            do @(posedge clk); while (!bvalid);
            if (bresp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP not SLVERR. Expected 10, got %b", bresp);
            end
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        $finish;
    end

endmodule
