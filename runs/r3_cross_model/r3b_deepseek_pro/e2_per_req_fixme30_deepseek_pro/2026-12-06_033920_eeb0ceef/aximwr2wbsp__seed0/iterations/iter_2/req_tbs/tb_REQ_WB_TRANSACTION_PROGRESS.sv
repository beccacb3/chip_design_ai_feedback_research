module tb_REQ_WB_TRANSACTION_PROGRESS;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Timeout constant
    localparam TIMEOUT_CYCLES = 1000;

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

    // -----------------------------------------------------------------------
    // Helper: wait with timeout
    // -----------------------------------------------------------------------
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge clk);
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Apply reset
    // -----------------------------------------------------------------------
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        wait_cycles(4);
        rst_n <= 1'b1;
        wait_cycles(2);
    endtask

    // -----------------------------------------------------------------------
    // Task: Send a single AXI write transaction (burst length = 0)
    //       Fixed race condition: drive signals, then wait one cycle before
    //       polling ready to avoid missing combinational assertions.
    // -----------------------------------------------------------------------
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        integer timeout;
        // Drive address channel
        axi_awvalid <= 1'b1;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;
        axi_awsize  <= 3'd2; // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awid    <= 6'h01;
        @(posedge clk);
        timeout = 0;
        while (!axi_awready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_awready");
            end
        end
        axi_awvalid <= 1'b0;

        // Drive data channel
        axi_wvalid <= 1'b1;
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        @(posedge clk);
        timeout = 0;
        while (!axi_wready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_wready");
            end
        end
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // -----------------------------------------------------------------------
    // Task: Wait for Wishbone cycle to start (wb_cyc and wb_stb asserted)
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task wait_wb_cycle_start();
        integer timeout;
        timeout = 0;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc && wb_stb");
            end
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Wait for Wishbone cycle to end (wb_cyc deasserted)
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task wait_wb_cycle_end();
        integer timeout;
        timeout = 0;
        while (wb_cyc) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for wb_cyc deassertion");
            end
        end
    endtask

    // -----------------------------------------------------------------------
    // Task: Consume AXI response
    //       Fixed: added timeout to prevent infinite hang.
    // -----------------------------------------------------------------------
    task consume_axi_response();
        integer timeout;
        axi_bready <= 1'b1;
        timeout = 0;
        while (!axi_bvalid) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout >= TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Timeout waiting for axi_bvalid");
            end
        end
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_received
    // Description: Assert wb_ack during a Wishbone transaction and verify
    //              that the cycle ends properly.
    // -----------------------------------------------------------------------
    task test_wb_ack_received();
        $display("Running test_wb_ack_received...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0100, 32'hDEAD_BEEF, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Assert ack (no stall)
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end after ack
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_received");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_stall_active
    // Description: Assert wb_stall BEFORE the Wishbone transaction starts,
    //              then verify that stb remains asserted while stalled.
    //              Fixed: stall is applied before AXI write, but we must
    //              ensure the DUT can still accept the AXI write (stall
    //              only affects Wishbone side). Release stall after
    //              verifying stb holds, then complete transaction.
    // -----------------------------------------------------------------------
    task test_wb_stall_active();
        integer stall_cycles;
        $display("Running test_wb_stall_active...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF);

        // Wait for Wishbone cycle to start (wb_cyc && wb_stb)
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for several cycles
        for (stall_cycles = 0; stall_cycles < 3; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall");
            end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_stall_active");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_no_stall
    // Description: Verify that when no stall is asserted, the transaction
    //              completes normally with ack.
    // -----------------------------------------------------------------------
    task test_wb_no_stall();
        $display("Running test_wb_no_stall...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0300, 32'h1234_5678, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // No stall, assert ack immediately
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_no_stall");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_neck_advance
    // Description: Verify that the neck pointer advances when the slave
    //              accepts the transfer (no stall) and data is available.
    //              This is tested by sending multiple AXI writes and observing
    //              that each Wishbone transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_neck_advance();
        $display("Running test_wb_neck_advance...");
        apply_reset();

        // Send first AXI write
        send_axi_write(28'h0000_0400, 32'hAAAA_AAAA, 4'hF);

        // Wait for first Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete first transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        // Send second AXI write
        send_axi_write(28'h0000_0404, 32'hBBBB_BBBB, 4'hF);

        // Wait for second Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete second transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        $display("PASS: wb_neck_advance");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_cycle_end
    // Description: Verify that wb_cyc is deasserted after the last transfer
    //              in a transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_cycle_end();
        $display("Running test_wb_cycle_end...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0500, 32'hCCCC_CCCC, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for cycle to end
        wait_wb_cycle_end();

        // Verify cyc is deasserted
        if (wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not deasserted after transaction completion");
        end

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_cycle_end");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_after_strobe
    // Description: Verify that ack is recognized after stb has been asserted
    //              for some cycles (e.g., after a stall period).
    // -----------------------------------------------------------------------
    task test_wb_ack_after_strobe();
        integer stall_cycles;
        $display("Running test_wb_ack_after_strobe...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0600, 32'hDDDD_DDDD, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for a few cycles
        for (stall_cycles = 0; stall_cycles < 2; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall in ack_after_strobe test");
            end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_after_strobe");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        axi_awid    = 6'h00;
        axi_awaddr  = 28'h0000000;
        axi_awlen   = 8'd0;
        axi_awsize  = 3'd0;
        axi_awburst = 2'b00;
        axi_awlock  = 1'b0;
        axi_awcache = 4'h0;
        axi_awprot  = 3'h0;
        axi_awqos   = 4'h0;
        axi_wdata   = 32'h00000000;
        axi_wstrb   = 4'h0;
        axi_wlast   = 1'b0;

        // Run all tests
        test_wb_ack_received();
        test_wb_stall_active();
        test_wb_no_stall();
        test_wb_neck_advance();
        test_wb_cycle_end();
        test_wb_ack_after_strobe();

        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        $finish;
    end

endmodule
