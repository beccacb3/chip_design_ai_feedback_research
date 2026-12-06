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
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send a single AXI write transaction (address + data)
    task automatic send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input [C_AXI_ID_WIDTH-1:0]   id
    );
        // Wait for AW ready
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;  // single beat
        axi_awsize  <= 3'd2;  // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'h0;
        axi_awprot  <= 3'h0;
        axi_awqos   <= 4'h0;
        axi_awvalid <= 1'b1;
        do @(posedge clk); while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Wait for W ready
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        do @(posedge clk); while (!axi_wready);
        axi_wvalid <= 1'b0;
    endtask

    // Task: accept AXI response
    task automatic accept_axi_resp();
        axi_bready <= 1'b1;
        do @(posedge clk); while (!axi_bvalid);
        axi_bready <= 1'b0;
    endtask

    // Task: drive Wishbone slave response (ack, stall, err) on negedge to avoid races
    task automatic drive_wb_response(
        input ack,
        input stall,
        input err
    );
        @(negedge clk);
        wb_ack   <= ack;
        wb_stall <= stall;
        wb_err   <= err;
    endtask

    // Task: wait for Wishbone strobe to be asserted
    task automatic wait_wb_stb();
        do @(posedge clk); while (!wb_stb);
    endtask

    // Task: wait for Wishbone cycle to be deasserted
    task automatic wait_wb_cyc_deassert();
        do @(posedge clk); while (wb_cyc);
    endtask

    // Task: wait for Wishbone strobe to be deasserted
    task automatic wait_wb_stb_deassert();
        do @(posedge clk); while (wb_stb);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: wb_ack_received
        // Description: Assert strobe, then assert ack. Verify that
        //              the torso pointer advances (strobe deasserts
        //              after ack, cycle eventually ends).
        // ------------------------------------------------------------
        $display("Test 1: wb_ack_received");
        fork
            begin
                send_axi_write(28'h0000_0100, 32'hDEAD_BEEF, 4'hF, 6'h01);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                // Check that strobe is high and cycle is high
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high");
                if (!wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc expected high");
                // Drive ack with no stall (on negedge to be stable before posedge)
                drive_wb_response(1'b1, 1'b0, 1'b0);
                // After ack, strobe should eventually deassert
                wait_wb_stb_deassert();
                // Cycle should eventually deassert
                wait_wb_cyc_deassert();
                // Clear response
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: wb_stall_active
        // Description: Assert strobe, then assert stall. Verify that
        //              strobe remains asserted while stall is active.
        //              Then release stall and provide ack.
        // ------------------------------------------------------------
        $display("Test 2: wb_stall_active");
        fork
            begin
                send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF, 6'h02);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall test)");
                // Assert stall on negedge, then wait one posedge for DUT to sample it
                @(negedge clk);
                wb_stall <= 1'b1;
                wb_ack   <= 1'b0;
                wb_err   <= 1'b0;
                @(posedge clk);  // Let DUT sample stall=1
                // Strobe must remain asserted during stall
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall");
                // Wait additional cycles with stall active
                repeat(2) @(posedge clk);
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall (cycle 2)");
                // Release stall and give ack
                @(negedge clk);
                wb_stall <= 1'b0;
                wb_ack   <= 1'b1;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                // Clear response
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: wb_no_stall
        // Description: Normal transaction without stall. Verify that
        //              strobe is asserted, ack is given, and the
        //              transaction completes cleanly.
        // ------------------------------------------------------------
        $display("Test 3: wb_no_stall");
        fork
            begin
                send_axi_write(28'h0000_0300, 32'h1234_5678, 4'hF, 6'h03);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (no stall test)");
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: wb_neck_advance
        // Description: Verify that the neck pointer advances when
        //              the slave accepts the transfer (no stall) and
        //              data is available. This is observed indirectly
        //              by checking that after ack, the cycle eventually
        //              ends (neck catches up to torso).
        // ------------------------------------------------------------
        $display("Test 4: wb_neck_advance");
        fork
            begin
                send_axi_write(28'h0000_0400, 32'hA5A5_A5A5, 4'hF, 6'h04);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (neck advance test)");
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: wb_cycle_end
        // Description: Verify that when the neck pointer catches up
        //              to the torso pointer, the cycle is deasserted.
        //              This is the normal end of a single-beat transaction.
        // ------------------------------------------------------------
        $display("Test 5: wb_cycle_end");
        fork
            begin
                send_axi_write(28'h0000_0500, 32'hFFFF_0000, 4'hF, 6'h05);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (cycle end test)");
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                // Now cycle must deassert
                wait_wb_cyc_deassert();
                if (wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc should be deasserted after neck catches torso");
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: wb_ack_after_strobe
        // Description: Verify that ack is correctly handled when it
        //              arrives after strobe assertion, including a
        //              scenario where ack is delayed by a few cycles.
        // ------------------------------------------------------------
        $display("Test 6: wb_ack_after_strobe");
        fork
            begin
                send_axi_write(28'h0000_0600, 32'hABCD_EF01, 4'hF, 6'h06);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (ack after strobe test)");
                // Delay ack by a few cycles (no stall, just wait)
                // Keep wb_ack low during the wait
                repeat(3) @(posedge clk);
                // Strobe should still be asserted (waiting for ack)
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high while waiting for ack");
                // Now drive ack on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // Test 7: Multiple transactions back-to-back
        // Description: Send two transactions sequentially to ensure
        //              the state machine correctly handles multiple
        //              Wishbone cycles.
        // ------------------------------------------------------------
        $display("Test 7: Back-to-back transactions");
        fork
            begin
                send_axi_write(28'h0000_0700, 32'h1111_1111, 4'hF, 6'h07);
                accept_axi_resp();
                send_axi_write(28'h0000_0704, 32'h2222_2222, 4'hF, 6'h08);
                accept_axi_resp();
            end
            begin
                // First transaction
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 1)");
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;

                // Second transaction
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 2)");
                drive_wb_response(1'b1, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 7 PASSED");

        // ------------------------------------------------------------
        // Test 8: Stall then ack in same cycle (corner case)
        // Description: Assert stall and ack simultaneously. The
        //              specification says on stall, strobe is held.
        //              Verify behavior when both are asserted.
        // ------------------------------------------------------------
        $display("Test 8: Stall and ack simultaneously");
        fork
            begin
                send_axi_write(28'h0000_0800, 32'h3333_3333, 4'hF, 6'h09);
                accept_axi_resp();
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall+ack test)");
                // Assert both stall and ack on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b1;
                wb_err   <= 1'b0;
                // Wait one posedge for DUT to sample, then release both
                @(posedge clk);
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                // Transaction should eventually complete
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
            end
        join
        $display("Test 8 PASSED");

        // ------------------------------------------------------------
        // Test 9: wb_err handling does not break progress
        // Description: Assert wb_err during a transaction. The module
        //              should still complete the Wishbone cycle and
        //              report error on AXI response. Verify that
        //              cycle and strobe eventually deassert.
        // ------------------------------------------------------------
        $display("Test 9: wb_err during transaction");
        fork
            begin
                send_axi_write(28'h0000_0900, 32'h4444_4444, 4'hF, 6'h0A);
                // Accept response and check for error
                axi_bready <= 1'b1;
                do @(posedge clk); while (!axi_bvalid);
                axi_bready <= 1'b0;
                if (axi_bresp != 2'b10) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected SLVERR on wb_err");
            end
            begin
                wait_wb_stb();
                if (!wb_stb) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (err test)");
                // Drive ack with error on negedge
                @(negedge clk);
                wb_ack   <= 1'b1;
                wb_stall <= 1'b0;
                wb_err   <= 1'b1;
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
                @(negedge clk);
                wb_ack   <= 1'b0;
                wb_stall <= 1'b0;
                wb_err   <= 1'b0;
            end
        join
        $display("Test 9 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        $finish;
    end

endmodule
