module tb_REQ_WB_TRANSACTION_PROGRESS;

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
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response mismatch. Expected %b, got %b",
                   expected_resp, axi_bresp);
        end
        axi_bready <= 1'b0;
    endtask

    // Task: Wait for Wishbone stb assertion, with optional timeout
    task wait_wb_stb();
        integer timeout;
        timeout = 100;
        while (!wb_stb && timeout > 0) begin
            @(posedge clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_stb");
        end
    endtask

    // Task: Wait for Wishbone cycle to end
    task wait_wb_cyc_end();
        integer timeout;
        timeout = 100;
        while (wb_cyc && timeout > 0) begin
            @(posedge clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc deassertion");
        end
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
        wait_wb_stb();

        // Check that stb and cyc are asserted
        if (!wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not asserted with stb");
        if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb not asserted");

        // Apply ack (no stall)
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // After ack, the transaction should complete (cyc deasserted)
        wait_wb_cyc_end();

        // Check AXI response
        wait_axi_response(2'b00); // OKAY

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wb_stall_active - strobe held during stall
        //   Assert stall BEFORE the DUT initiates the Wishbone cycle,
        //   so the DUT samples stall from the start and holds stb.
        // ------------------------------------------------------------
        $display("Test 2: wb_stall_active");
        // Pre-assert stall before sending transaction
        wb_stall <= 1'b1;

        send_axi_write(28'h0000_0020, 32'hCAFE_BABE, 4'hF, 1'b1);

        // Wait for stb assertion
        wait_wb_stb();

        // Check that stb and cyc are asserted during stall
        if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb not asserted during stall");
        if (!wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not asserted during stall");

        // Hold stall for several cycles and verify stb remains asserted
        repeat(3) begin
            @(posedge clk);
            if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall");
            if (!wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc deasserted during stall");
        end

        // Release stall and give ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack   <= 1'b0;

        // Wait for completion
        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: wb_no_stall - neck advances when slave accepts
        // ------------------------------------------------------------
        $display("Test 3: wb_no_stall");
        send_axi_write(28'h0000_0030, 32'h1234_5678, 4'hF, 1'b1);

        // Wait for stb
        wait_wb_stb();

        // No stall, apply ack immediately
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for completion
        wait_wb_cyc_end();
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
        wait_wb_stb();
        // Check data
        if (wb_data !== 32'hAAAA_BBBB) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] First beat data mismatch");
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for next stb (burst continues, cyc may stay high)
        // After ack, the DUT should present next beat
        wait_wb_stb();
        if (wb_data !== 32'hCCCC_DDDD) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Second beat data mismatch");
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for completion
        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: wb_cycle_end - cycle deasserted when neck catches torso
        // ------------------------------------------------------------
        $display("Test 5: wb_cycle_end");
        send_axi_write(28'h0000_0050, 32'hDEAD_0001, 4'hF, 1'b1);

        // Wait for stb
        wait_wb_stb();

        // Apply ack
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // After ack, cyc should deassert
        wait_wb_cyc_end();
        // Check that stb is also deasserted
        if (wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb still asserted after cycle end");
        wait_axi_response(2'b00);
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: wb_ack_after_strobe - ack after stb assertion
        // ------------------------------------------------------------
        $display("Test 6: wb_ack_after_strobe");
        send_axi_write(28'h0000_0060, 32'hFEED_FACE, 4'hF, 1'b1);

        // Wait for stb
        wait_wb_stb();

        // Wait one extra cycle before ack
        @(posedge clk);
        // stb should still be asserted (no stall, no ack yet)
        if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted before ack");

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Error response propagation
        // ------------------------------------------------------------
        $display("Test 7: Error response");
        send_axi_write(28'h0000_0070, 32'hBAAD_F00D, 4'hF, 1'b1);

        wait_wb_stb();

        // Assert error
        wb_err <= 1'b1;
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        wb_ack <= 1'b0;

        wait_wb_cyc_end();
        wait_axi_response(2'b10); // SLVERR
        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Stall then ack sequence (stall asserted after stb)
        // This tests the scenario where stall arrives mid-transaction.
        // The DUT should hold stb once stall is sampled.
        // ------------------------------------------------------------
        $display("Test 8: Stall then ack (stall after stb)");
        send_axi_write(28'h0000_0080, 32'h5555_AAAA, 4'hF, 1'b1);

        wait_wb_stb();

        // Let stb be asserted for one cycle, then assert stall
        @(posedge clk);
        wb_stall <= 1'b1;

        // Stall for 2 cycles, verify stb remains asserted
        repeat(2) begin
            @(posedge clk);
            if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall (test 8)");
            if (!wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc deasserted during stall (test 8)");
        end

        // Release stall
        wb_stall <= 1'b0;

        // Now ack
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        wait_wb_cyc_end();
        wait_axi_response(2'b00);
        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        $finish;
    end

endmodule
