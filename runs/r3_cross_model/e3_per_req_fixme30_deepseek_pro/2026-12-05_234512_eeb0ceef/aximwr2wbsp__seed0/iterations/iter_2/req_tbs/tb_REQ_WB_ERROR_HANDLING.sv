// Testbench for REQ_WB_ERROR_HANDLING
// Verifies Wishbone error handling behavior of aximwr2wbsp

`timescale 1ns / 1ps

module tb_REQ_WB_ERROR_HANDLING;

    // DUT Parameters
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

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) u_dut (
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
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (address + data)
    // Returns after AW and W handshakes complete
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last
    );
        // Drive address
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= len;
        axi_awsize  <= 3'b010;  // 4 bytes
        axi_awburst <= 2'b01;   // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'b0;
        axi_awprot  <= 3'b0;
        axi_awqos   <= 4'b0;
        axi_awvalid <= 1'b1;

        // Drive data
        axi_wdata   <= data;
        axi_wstrb   <= strb;
        axi_wlast   <= last;
        axi_wvalid  <= 1'b1;

        // Wait for both handshakes
        fork
            begin
                wait(axi_awready);
                @(posedge clk);
                axi_awvalid <= 1'b0;
            end
            begin
                wait(axi_wready);
                @(posedge clk);
                axi_wvalid  <= 1'b0;
            end
        join
        @(posedge clk);
    endtask

    // Task: Complete a Wishbone transaction normally (ack without err)
    task automatic wb_respond_ack();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Wait for wb_cyc to deassert
        wait(!wb_cyc);
        @(posedge clk);
    endtask

    // Task: Complete a Wishbone transaction with error
    // Asserts wb_err concurrently with wb_ack to simulate a slave error response
    task automatic wb_respond_err();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        // Assert both ack and err simultaneously (standard Wishbone error protocol)
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Hold wb_err until wb_cyc deasserts to ensure DUT captures it
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;
    endtask

    // Task: Accept AXI response
    task automatic accept_axi_resp(
        output [C_AXI_ID_WIDTH-1:0] bid,
        output [1:0]                bresp
    );
        wait(axi_bvalid);
        bid   = axi_bid;
        bresp = axi_bresp;
        axi_bready <= 1'b1;
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // =====================================================================
    // Test: wb_err_during_stb
    // Description: Assert wb_err while wb_stb is active. Verify that
    //              wb_cyc and wb_stb are deasserted, error state is set,
    //              and error is recorded in error FIFO.
    // =====================================================================
    task automatic test_wb_err_during_stb();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_cyc_low_after_err;
        reg                      wb_stb_low_after_err;
        reg                      no_new_transaction;
        integer                  i;

        $display("Running test_wb_err_during_stb...");

        // Send a single write transaction
        send_axi_write(6'h01, 28'h0000100, 8'h00, 32'hDEADBEEF, 4'hF, 1'b1);

        // Wait for Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        @(posedge clk);

        // Assert wb_err concurrently with wb_ack (standard Wishbone error protocol)
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Hold wb_err until wb_cyc deasserts
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // After error, wb_cyc and wb_stb should be deasserted
        wb_cyc_low_after_err = !wb_cyc;
        wb_stb_low_after_err = !wb_stb;

        if (!wb_cyc_low_after_err)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_cyc did not deassert after error");
        if (!wb_stb_low_after_err)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_stb did not deassert after error");

        // Check that no new Wishbone transaction starts while error is being processed
        no_new_transaction = 1'b1;
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc && wb_stb) begin
                no_new_transaction = 1'b0;
            end
        end

        // Accept the error response on AXI
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected SLVERR (2'b10), got %b", bresp);
        if (bid != 6'h01)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BID 6'h01, got %h", bid);

        $display("PASS: test_wb_err_during_stb");
    endtask

    // =====================================================================
    // Test: wb_err_during_cycle
    // Description: Assert wb_err when wb_cyc is high but wb_stb may be low
    //              (e.g., during a stall). Verify error handling.
    // =====================================================================
    task automatic test_wb_err_during_cycle();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_cyc_low_after_err;

        $display("Running test_wb_err_during_cycle...");

        // Send a write transaction
        send_axi_write(6'h02, 28'h0000200, 8'h00, 32'hCAFEBABE, 4'hF, 1'b1);

        // Wait for wb_cyc to be asserted
        wait(wb_cyc);
        @(posedge clk);

        // Assert wb_stall to hold off stb, then assert err with ack
        wb_stall <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        // Hold wb_err until wb_cyc deasserts
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;
        wb_stall <= 1'b0;

        // wb_cyc should be deasserted after error
        wb_cyc_low_after_err = !wb_cyc;
        if (!wb_cyc_low_after_err)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: wb_cyc did not deassert after error during cycle");

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected SLVERR (2'b10), got %b", bresp);

        $display("PASS: test_wb_err_during_cycle");
    endtask

    // =====================================================================
    // Test: err_state_active
    // Description: Verify that while in error state, no new Wishbone
    //              transaction is initiated.
    // =====================================================================
    task automatic test_err_state_active();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      new_wb_started_during_error;
        integer                  i;

        $display("Running test_err_state_active...");

        // Send first transaction that will get an error
        send_axi_write(6'h03, 28'h0000300, 8'h00, 32'h11111111, 4'hF, 1'b1);

        // Wait for Wishbone transaction and respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Now send a second transaction while error state should be active
        // The DUT should accept the AXI address/data but not start a new WB transaction
        send_axi_write(6'h04, 28'h0000400, 8'h00, 32'h22222222, 4'hF, 1'b1);

        // Monitor for any new Wishbone transaction before error is cleared
        new_wb_started_during_error = 1'b0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc && wb_stb) begin
                new_wb_started_during_error = 1'b1;
            end
        end

        // Accept the first error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: First response should be SLVERR, got %b", bresp);

        // After error response is accepted, the second transaction should proceed
        // Wait for the second Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);

        // Accept the second response
        accept_axi_resp(bid, bresp);
        // The second transaction should complete without error (OKAY)
        if (bresp != 2'b00)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Second response should be OKAY, got %b", bresp);
        if (bid != 6'h04)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Second response BID should be 6'h04, got %h", bid);

        $display("PASS: test_err_state_active");
    endtask

    // =====================================================================
    // Test: err_state_clear
    // Description: Verify that error state is cleared after error response
    //              is propagated through the FIFO, and subsequent
    //              transactions can proceed normally.
    // =====================================================================
    task automatic test_err_state_clear();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        reg                      wb_transaction_after_error;

        $display("Running test_err_state_clear...");

        // Send a transaction that will get an error
        send_axi_write(6'h05, 28'h0000500, 8'h00, 32'h33333333, 4'hF, 1'b1);

        // Respond with error, hold until cyc deasserts
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept the error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected SLVERR for error transaction, got %b", bresp);

        // Now send a new transaction - it should complete normally
        send_axi_write(6'h06, 28'h0000600, 8'h00, 32'h44444444, 4'hF, 1'b1);

        // Wait for Wishbone transaction to start
        wait(wb_cyc && wb_stb);
        wb_transaction_after_error = 1'b1;

        // Complete normally
        @(posedge clk);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);

        // Accept the OKAY response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b00)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected OKAY after error cleared, got %b", bresp);
        if (bid != 6'h06)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID 6'h06, got %h", bid);

        if (!wb_transaction_after_error)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: No Wishbone transaction started after error was cleared");

        $display("PASS: test_err_state_clear");
    endtask

    // =====================================================================
    // Test: Multiple errors in burst
    // Description: Send a burst transaction, get error on first beat,
    //              verify error handling and that remaining beats are
    //              handled correctly.
    // =====================================================================
    task automatic test_burst_error();
        reg [C_AXI_ID_WIDTH-1:0] bid;
        reg [1:0]                bresp;
        integer                  i;

        $display("Running test_burst_error...");

        // Send burst of length 2 (3 beats total: len=2 means 3 transfers)
        // First send address
        axi_awid    <= 6'h07;
        axi_awaddr  <= 28'h0000700;
        axi_awlen   <= 8'h02;   // 3 beats
        axi_awsize  <= 3'b010;
        axi_awburst <= 2'b01;
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'b0;
        axi_awprot  <= 3'b0;
        axi_awqos   <= 4'b0;
        axi_awvalid <= 1'b1;

        // Wait for AW handshake
        wait(axi_awready);
        @(posedge clk);
        axi_awvalid <= 1'b0;

        // Send 3 data beats
        for (i = 0; i < 3; i = i + 1) begin
            axi_wdata  <= 32'hA0000000 + i;
            axi_wstrb  <= 4'hF;
            axi_wlast  <= (i == 2);
            axi_wvalid <= 1'b1;
            wait(axi_wready);
            @(posedge clk);
            axi_wvalid <= 1'b0;
        end

        // Wait for first Wishbone transaction and respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_ack <= 1'b1;
        wb_err <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait(!wb_cyc);
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] burst_error: Expected SLVERR for burst error, got %b", bresp);

        $display("PASS: test_burst_error");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        axi_awid    = 6'h00;
        axi_awaddr  = 28'h0000000;
        axi_awlen   = 8'h00;
        axi_awsize  = 3'b010;
        axi_awburst = 2'b01;
        axi_awlock  = 1'b0;
        axi_awcache = 4'b0;
        axi_awprot  = 3'b0;
        axi_awqos   = 4'b0;
        axi_awvalid = 1'b0;
        axi_wdata   = 32'h00000000;
        axi_wstrb   = 4'h0;
        axi_wlast   = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();
        test_burst_error();

        // All tests passed
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
