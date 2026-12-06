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

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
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
    always #5 clk = ~clk;

    // Task: Apply reset
    task automatic apply_reset;
        clk   = 0;
        rst_n = 0;
        // Initialize all AXI inputs
        awid    = '0;
        awaddr  = '0;
        awlen   = '0;
        awsize  = '0;
        awburst = '0;
        awlock  = '0;
        awcache = '0;
        awprot  = '0;
        awqos   = '0;
        awvalid = 1'b0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        // Initialize Wishbone inputs
        wb_ack   = 1'b0;
        wb_stall = 1'b0;
        wb_err   = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send AXI write address only
    task automatic send_axi_aw;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        begin
            awid    = id;
            awaddr  = addr;
            awlen   = len;
            awsize  = 3'b010;  // 4 bytes
            awburst = 2'b01;   // INCR
            awlock  = 1'b0;
            awcache = 4'b0;
            awprot  = 3'b0;
            awqos   = 4'b0;
            awvalid = 1'b1;
            do @(posedge clk); while (!awready);
            awvalid = 1'b0;
        end
    endtask

    // Task: Send AXI write data (single beat)
    task automatic send_axi_wdata_single;
        input [C_AXI_DATA_WIDTH-1:0] data_val;
        input [DATA_BYTES-1:0]       strb_val;
        begin
            wdata  = data_val;
            wstrb  = strb_val;
            wlast  = 1'b1;
            wvalid = 1'b1;
            do @(posedge clk); while (!wready);
            wvalid = 1'b0;
            wlast  = 1'b0;
        end
    endtask

    // Task: Send a complete single-beat AXI write transaction
    task automatic send_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0]                  len;
        input [C_AXI_DATA_WIDTH-1:0] data_val;
        input [DATA_BYTES-1:0]       strb_val;
        begin
            send_axi_aw(id, addr, len);
            send_axi_wdata_single(data_val, strb_val);
        end
    endtask

    // Task: Wait for Wishbone transaction to start (cyc & stb asserted)
    task automatic wait_wb_start;
        do @(posedge clk); while (!(wb_cyc && wb_stb));
    endtask

    // Task: Complete a Wishbone transaction normally (ack, no err)
    task automatic complete_wb_normal;
        @(posedge clk);
        wb_ack = 1'b1;
        @(posedge clk);
        wb_ack = 1'b0;
    endtask

    // Task: Assert wb_err during an active Wishbone transaction
    // Drives err on negedge to avoid races, holds for 2 full cycles
    task automatic assert_wb_err;
        @(negedge clk);
        wb_err = 1'b1;
        @(negedge clk);
        @(negedge clk);
        wb_err = 1'b0;
    endtask

    // Task: Accept AXI response and verify
    task automatic accept_axi_resp;
        output [C_AXI_ID_WIDTH-1:0] resp_id;
        output [1:0]                resp_resp;
        begin
            bready = 1'b1;
            do @(posedge clk); while (!bvalid);
            resp_id   = bid;
            resp_resp = bresp;
            @(posedge clk);
            bready = 1'b0;
        end
    endtask

    // Task: Verify Wishbone cycle and strobe are deasserted within timeout
    task automatic verify_wb_deasserted;
        input string test_name;
        integer i;
        reg     cyc_low;
        reg     stb_low;
        begin
            cyc_low = 1'b0;
            stb_low = 1'b0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
                if (!wb_cyc) cyc_low = 1'b1;
                if (!wb_stb) stb_low = 1'b1;
                if (cyc_low && stb_low) i = 20;
            end
            if (wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: o_wb_cyc not deasserted after error", test_name);
            end
            if (wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: o_wb_stb not deasserted after error", test_name);
            end
        end
    endtask

    // Task: Verify no Wishbone transaction starts within observation window
    task automatic verify_no_wb_transaction;
        input string test_name;
        integer i;
        begin
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
                if (wb_cyc && wb_stb) begin
                    $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] %s: New Wishbone transaction started unexpectedly", test_name);
                end
            end
        end
    endtask

    // =====================================================================
    // Test: wb_err_during_stb
    // Description: Assert wb_err while wb_stb is active. Verify that
    //              the Wishbone cycle and strobe are terminated, error
    //              state is set, and error is recorded in error FIFO.
    //              The AXI response should carry SLVERR with correct ID.
    // =====================================================================
    task automatic test_wb_err_during_stb;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_wb_err_during_stb...");

            // Send a write transaction
            send_axi_write(6'h01, 28'h0000100, 8'h00, 32'hDEADBEEF, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err while stb is active
            assert_wb_err();

            // After error, cyc and stb must be deasserted
            verify_wb_deasserted("wb_err_during_stb");

            // Accept the AXI response - should be SLVERR (2'b10) with matching ID
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h01) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BID=0x01, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BRESP=SLVERR(2'b10), got 2'b%0b", resp_resp);
            end

            $display("PASS: test_wb_err_during_stb");
        end
    endtask

    // =====================================================================
    // Test: wb_err_during_cycle
    // Description: Assert wb_err while wb_cyc is active but during a stall
    //              condition. Verify error handling terminates the cycle.
    // =====================================================================
    task automatic test_wb_err_during_cycle;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_wb_err_during_cycle...");

            // Send a write transaction
            send_axi_write(6'h02, 28'h0000200, 8'h00, 32'hCAFEBABE, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Stall the Wishbone transaction
            wb_stall = 1'b1;
            @(posedge clk);
            // stb should remain high, cyc should remain high
            if (!wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: o_wb_cyc deasserted during stall");
            end
            if (!wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: o_wb_stb deasserted during stall");
            end

            // Assert wb_err during stall (cyc high, stb high)
            // Drive on negedge to avoid races
            @(negedge clk);
            wb_err = 1'b1;
            @(negedge clk);
            @(negedge clk);
            wb_err   = 1'b0;
            wb_stall = 1'b0;

            // After error, cyc and stb must be deasserted
            verify_wb_deasserted("wb_err_during_cycle");

            // Accept the AXI response - should be SLVERR
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h02) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected BID=0x02, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected BRESP=SLVERR, got 2'b%0b", resp_resp);
            end

            $display("PASS: test_wb_err_during_cycle");
        end
    endtask

    // =====================================================================
    // Test: err_state_active
    // Description: Verify that while in error state, no new Wishbone
    //              transaction is started, even if new AXI transactions
    //              are accepted (if FIFO allows). The DUT must not assert
    //              wb_cyc while error state is active.
    // =====================================================================
    task automatic test_err_state_active;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_err_state_active...");

            // Send first write transaction
            send_axi_write(6'h03, 28'h0000300, 8'h00, 32'h11111111, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("err_state_active");

            // Now error state should be active
            // Attempt to send a second AXI write transaction
            // The DUT may or may not accept it depending on FIFO state
            // But it must NOT start a new Wishbone transaction while error state is active
            awid    = 6'h04;
            awaddr  = 28'h0000400;
            awlen   = 8'h00;
            awsize  = 3'b010;
            awburst = 2'b01;
            awlock  = 1'b0;
            awcache = 4'b0;
            awprot  = 3'b0;
            awqos   = 4'b0;
            awvalid = 1'b1;
            // Wait for address ready or timeout
            repeat(10) @(posedge clk);
            awvalid = 1'b0;

            // Check that no new Wishbone transaction started (cyc should remain low)
            verify_no_wb_transaction("err_state_active");

            // Accept the first error response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h03) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Expected BID=0x03, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Expected BRESP=SLVERR, got 2'b%0b", resp_resp);
            end

            $display("PASS: test_err_state_active");
        end
    endtask

    // =====================================================================
    // Test: err_state_clear
    // Description: Verify that after the error response is propagated
    //              through the FIFO (accepted by master), the error state
    //              is cleared and new Wishbone transactions can proceed
    //              normally.
    // =====================================================================
    task automatic test_err_state_clear;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        reg                      transaction_started;
        integer                  i;
        begin
            $display("Running test_err_state_clear...");

            // Send first write transaction (will get error)
            send_axi_write(6'h05, 28'h0000500, 8'h00, 32'h22222222, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("err_state_clear");

            // Accept the error response (clears error state)
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h05) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID=0x05, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BRESP=SLVERR, got 2'b%0b", resp_resp);
            end

            // Now send a second write transaction - should complete normally
            send_axi_write(6'h06, 28'h0000600, 8'h00, 32'h33333333, 4'hF);

            // Wait for Wishbone transaction to start
            transaction_started = 1'b0;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk);
                if (wb_cyc && wb_stb) begin
                    transaction_started = 1'b1;
                    // Complete normally
                    wb_ack = 1'b1;
                    @(posedge clk);
                    wb_ack = 1'b0;
                    // Exit loop
                    i = 50;
                end
            end

            if (!transaction_started) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: No new Wishbone transaction started after error state cleared");
            end

            // Accept the normal response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h06) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID=0x06, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BRESP=OKAY, got 2'b%0b", resp_resp);
            end

            $display("PASS: test_err_state_clear");
        end
    endtask

    // =====================================================================
    // Test: Multiple errors in sequence
    // Description: Verify that multiple consecutive errors are handled
    //              correctly, each generating SLVERR response with the
    //              correct ID, and that normal operation resumes after.
    // =====================================================================
    task automatic test_multiple_errors;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        integer                  i;
        reg [5:0]                expected_id;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        reg [31:0]               expected_data;
        begin
            $display("Running test_multiple_errors...");

            for (i = 0; i < 3; i = i + 1) begin
                expected_id   = 6'h10 + i[5:0];
                expected_addr = 28'h0001000 + (i * 28'h100);
                expected_data = 32'hA0000000 + i[31:0];
                // Send write transaction
                send_axi_write(expected_id, expected_addr, 8'h00, expected_data, 4'hF);

                // Wait for Wishbone transaction to start
                wait_wb_start();

                // Assert wb_err
                assert_wb_err();

                // Verify cyc and stb are deasserted
                verify_wb_deasserted("multiple_errors");

                // Accept error response
                accept_axi_resp(resp_id, resp_resp);
                if (resp_id !== expected_id) begin
                    $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Expected BID=0x%0h, got 0x%0h", expected_id, resp_id);
                end
                if (resp_resp !== 2'b10) begin
                    $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Expected BRESP=SLVERR, got 2'b%0b", resp_resp);
                end
            end

            // After errors, a normal transaction should work
            send_axi_write(6'h20, 28'h0002000, 8'h00, 32'hBBBBBBBB, 4'hF);
            wait_wb_start();
            complete_wb_normal();
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h20) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Normal transaction BID mismatch, expected 0x20, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] multiple_errors: Normal transaction BRESP not OKAY, got 2'b%0b", resp_resp);
            end

            $display("PASS: test_multiple_errors");
        end
    endtask

    // =====================================================================
    // Test: Error during burst transaction
    // Description: Verify error handling during a burst write transaction.
    //              When wb_err is asserted on the first beat, the entire
    //              burst should be terminated with SLVERR and no further
    //              Wishbone transactions should occur for that burst.
    // =====================================================================
    task automatic test_error_during_burst;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        integer                  beat;
        reg [31:0]               beat_data;
        begin
            $display("Running test_error_during_burst...");

            // Send burst write address (length = 3, so 4 beats)
            send_axi_aw(6'h30, 28'h0003000, 8'h03);

            // Send all data beats
            for (beat = 0; beat < 4; beat = beat + 1) begin
                beat_data = 32'hC0000000 + beat[31:0];
                wdata  = beat_data;
                wstrb  = 4'hF;
                if (beat == 3)
                    wlast = 1'b1;
                else
                    wlast = 1'b0;
                wvalid = 1'b1;
                do @(posedge clk); while (!wready);
                wvalid = 1'b0;
            end
            wlast = 1'b0;

            // Wait for first Wishbone transaction
            wait_wb_start();

            // Assert error on first beat
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("error_during_burst");

            // Accept error response (should be for the burst)
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h30) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_during_burst: Expected BID=0x30, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_during_burst: Expected BRESP=SLVERR, got 2'b%0b", resp_resp);
            end

            // Verify no more Wishbone transactions for this burst
            verify_no_wb_transaction("error_during_burst");

            $display("PASS: test_error_during_burst");
        end
    endtask

    // =====================================================================
    // Test: Error with back-to-back transactions
    // Description: Send two transactions back-to-back, error on first,
    //              verify second completes normally after error clears.
    // =====================================================================
    task automatic test_error_back_to_back;
        reg [C_AXI_ID_WIDTH-1:0] resp_id;
        reg [1:0]                resp_resp;
        begin
            $display("Running test_error_back_to_back...");

            // Send first transaction address
            send_axi_aw(6'h40, 28'h0004000, 8'h00);
            // Send first transaction data
            send_axi_wdata_single(32'hDEAD0001, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();

            // Assert wb_err on first transaction
            assert_wb_err();

            // Verify cyc and stb are deasserted
            verify_wb_deasserted("error_back_to_back");

            // Accept the error response for first transaction
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h40) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: First transaction BID mismatch, expected 0x40, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b10) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: First transaction BRESP not SLVERR, got 2'b%0b", resp_resp);
            end

            // Now send second transaction - should complete normally
            send_axi_write(6'h41, 28'h0004100, 8'h00, 32'hDEAD0002, 4'hF);

            // Wait for Wishbone transaction to start
            wait_wb_start();
            complete_wb_normal();

            // Accept the normal response
            accept_axi_resp(resp_id, resp_resp);
            if (resp_id !== 6'h41) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: Second transaction BID mismatch, expected 0x41, got 0x%0h", resp_id);
            end
            if (resp_resp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] error_back_to_back: Second transaction BRESP not OKAY, got 2'b%0b", resp_resp);
            end

            $display("PASS: test_error_back_to_back");
        end
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        apply_reset();

        // Run all tests
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();
        test_multiple_errors();
        test_error_during_burst();
        test_error_back_to_back();

        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Simulation timeout");
    end

endmodule
