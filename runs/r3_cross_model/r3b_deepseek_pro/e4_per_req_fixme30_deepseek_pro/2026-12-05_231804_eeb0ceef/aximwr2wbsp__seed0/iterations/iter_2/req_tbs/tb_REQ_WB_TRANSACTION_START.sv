module tb_REQ_WB_TRANSACTION_START;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4
    localparam TIMEOUT_CYCLES = 100;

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

    // Task: wait for wb_cyc and wb_stb assertion with timeout
    task automatic wait_wb_start(output integer timed_out);
        integer cycle_count;
        begin
            cycle_count = 0;
            timed_out = 0;
            while ((wb_cyc !== 1'b1 || wb_stb !== 1'b1) && cycle_count < TIMEOUT_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= TIMEOUT_CYCLES) begin
                timed_out = 1;
            end
        end
    endtask

    // Task: wait for wb_cyc and wb_stb deassertion with timeout
    task automatic wait_wb_end(output integer timed_out);
        integer cycle_count;
        begin
            cycle_count = 0;
            timed_out = 0;
            while ((wb_cyc !== 1'b0 || wb_stb !== 1'b0) && cycle_count < TIMEOUT_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= TIMEOUT_CYCLES) begin
                timed_out = 1;
            end
        end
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
        integer                    timed_out;
        begin
            $display("Running test_wb_start_condition...");
            apply_reset();

            // Send one AXI write transaction
            send_axi_write(6'h01, 28'hA000_000, 32'hDEAD_BEEF, 4'hF);

            // Wait for DUT to assert cyc and stb
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_cyc or o_wb_stb not asserted within timeout when FIFOs have entries");
            end

            if (wb_cyc !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_cyc not asserted when FIFOs have entries");
            end
            if (wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition: o_wb_stb not asserted when FIFOs have entries");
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
        integer                    timed_out;
        begin
            $display("Running test_wb_cyc_asserted...");
            apply_reset();

            send_axi_write(6'h02, 28'h1000_000, 32'hCAFE_1234, 4'hF);

            // Wait for cyc assertion
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc not asserted within timeout");
            end

            if (wb_cyc !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc is not high during Wishbone transaction");
            end

            // Complete transaction
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, cyc should eventually deassert
            wait_wb_end(timed_out);
            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc did not deassert within timeout after transaction completion");
            end
            if (wb_cyc !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted: o_wb_cyc did not deassert after transaction completion");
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
        integer                    timed_out;
        begin
            $display("Running test_wb_stb_asserted...");
            apply_reset();

            send_axi_write(6'h03, 28'h2000_000, 32'hABCD_0001, 4'hF);

            // Wait for stb assertion
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb not asserted within timeout");
            end

            if (wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb is not high during Wishbone data transfer");
            end

            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // After completion, stb should deassert
            wait_wb_end(timed_out);
            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb did not deassert within timeout after transaction completion");
            end
            if (wb_stb !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted: o_wb_stb did not deassert after transaction completion");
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
        reg [AW-1:0]               expected_wb_addr;
        integer                    timed_out;
        begin
            $display("Running test_wb_addr_nonzero...");
            apply_reset();

            expected_addr = 28'hA5A5_A5A;
            expected_wb_addr = expected_addr[AW-1:0];
            send_axi_write(6'h04, expected_addr, 32'h5555_AAAA, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: Wishbone transaction did not start within timeout");
            end

            // Allow one cycle for address/data to propagate from FIFO to outputs
            @(posedge clk);

            // Check that wb_addr is non-zero and matches expected
            if (wb_addr == {AW{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr is zero when non-zero address expected");
            end

            // The DUT may truncate or adjust the address; check that lower AW bits match
            if (wb_addr !== expected_wb_addr) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero: o_wb_addr does not match expected address");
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
        integer                    timed_out;
        begin
            $display("Running test_wb_data_nonzero...");
            apply_reset();

            expected_data = 32'h1234_5678;
            send_axi_write(6'h05, 28'h3000_000, expected_data, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: Wishbone transaction did not start within timeout");
            end

            // Allow one cycle for address/data to propagate from FIFO to outputs
            @(posedge clk);

            if (wb_data == {C_AXI_DATA_WIDTH{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data is zero when non-zero data expected");
            end

            if (wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero: o_wb_data does not match expected data");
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
        integer                    timed_out;
        begin
            $display("Running test_wb_sel_match...");
            apply_reset();

            expected_sel = 4'b1010;
            send_axi_write(6'h06, 28'h4000_000, 32'hFFFF_0000, expected_sel);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel_match: Wishbone transaction did not start within timeout");
            end

            // Allow one cycle for address/data/sel to propagate from FIFO to outputs
            @(posedge clk);

            if (wb_sel !== expected_sel) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel_match: o_wb_sel does not match i_axi_wstrb");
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
        integer                    timed_out;
        begin
            $display("Running test_back_to_back...");
            apply_reset();

            // First transaction
            send_axi_write(6'h07, 28'h5000_000, 32'hAAAA_AAAA, 4'hF);
            wait_wb_start(timed_out);
            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: First transaction not started within timeout");
            end
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: First transaction not started");
            end
            complete_wb_txn();
            recv_axi_bresp(bid, bresp);

            // Second transaction
            send_axi_write(6'h08, 28'h6000_000, 32'hBBBB_BBBB, 4'hF);
            wait_wb_start(timed_out);
            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: Second transaction not started within timeout");
            end
            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] back_to_back: Second transaction not started");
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
        integer                    timed_out;
        begin
            $display("Running test_wb_stall...");
            apply_reset();

            send_axi_write(6'h09, 28'h7000_000, 32'hCCCC_CCCC, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start(timed_out);

            if (timed_out) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: cyc/stb not asserted within timeout before stall");
            end

            if (wb_cyc !== 1'b1 || wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: cyc/stb not asserted before stall");
            end

            // Assert stall
            wb_stall <= 1'b1;
            repeat(3) @(posedge clk);

            // During stall, cyc and stb should remain asserted
            if (wb_cyc !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_cyc deasserted during stall");
            end
            if (wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stall: o_wb_stb deasserted during stall");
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
        $finish;
    end

endmodule
