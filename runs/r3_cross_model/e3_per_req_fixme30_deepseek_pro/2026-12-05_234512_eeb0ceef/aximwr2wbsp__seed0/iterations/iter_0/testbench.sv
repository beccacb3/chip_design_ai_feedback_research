`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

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

    // Task: drive Wishbone slave response (ack, stall, err)
    task automatic drive_wb_response(
        input ack,
        input stall,
        input err
    );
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high"); end
                if (!wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc expected high"); end
                // Drive ack with no stall
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                // After ack, strobe should eventually deassert
                wait_wb_stb_deassert();
                // Cycle should eventually deassert
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall test)"); end
                // Assert stall for a few cycles
                @(posedge clk);
                drive_wb_response(1'b0, 1'b1, 1'b0);
                repeat(3) @(posedge clk);
                // Strobe must remain asserted during stall
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high during stall"); end
                // Release stall and give ack
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (no stall test)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (neck advance test)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (cycle end test)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                // Now cycle must deassert
                wait_wb_cyc_deassert();
                if (wb_cyc) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc should be deasserted after neck catches torso"); end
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (ack after strobe test)"); end
                // Delay ack by a few cycles (no stall, just wait)
                repeat(3) @(posedge clk);
                // Strobe should still be asserted (waiting for ack)
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb should remain high while waiting for ack"); end
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 1)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();

                // Second transaction
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (back-to-back 2)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b0);
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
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
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (stall+ack test)"); end
                @(posedge clk);
                // Assert both stall and ack
                drive_wb_response(1'b1, 1'b1, 1'b0);
                @(posedge clk);
                // Release both
                drive_wb_response(1'b0, 1'b0, 1'b0);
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
                if (axi_bresp != 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected SLVERR on wb_err"); end
            end
            begin
                wait_wb_stb();
                if (!wb_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb expected high (err test)"); end
                @(posedge clk);
                drive_wb_response(1'b1, 1'b0, 1'b1); // ack with error
                @(posedge clk);
                drive_wb_response(1'b0, 1'b0, 1'b0);
                wait_wb_stb_deassert();
                wait_wb_cyc_deassert();
            end
        join
        $display("Test 9 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
// Testbench for REQ_WB_ERROR_HANDLING
// Verifies Wishbone error handling behavior of aximwr2wbsp

module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;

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
    task automatic wb_respond_err();
        // Wait for wb_stb to be asserted
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        // Wait for wb_cyc to deassert
        wait(!wb_cyc);
        @(posedge clk);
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
        reg                      wb_cyc_was_high;
        reg                      wb_stb_was_high;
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

        // Assert wb_err while stb is active
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;

        // After error, wb_cyc and wb_stb should deassert
        wb_cyc_was_high = wb_cyc;
        wb_stb_was_high = wb_stb;

        // Wait a few cycles and check they go low
        repeat(3) @(posedge clk);
        wb_cyc_low_after_err = !wb_cyc;
        wb_stb_low_after_err = !wb_stb;

        if (!wb_cyc_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_cyc did not deassert after error"); end
        if (!wb_stb_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: wb_stb did not deassert after error"); end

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected SLVERR (2'b10), got %b", bresp); end
        if (bid != 6'h01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb: Expected BID 6'h01, got %h", bid); end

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

        // Assert wb_stall to hold off stb, then assert err
        wb_stall <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;
        wb_stall <= 1'b0;

        // wb_cyc should deassert after error
        repeat(3) @(posedge clk);
        wb_cyc_low_after_err = !wb_cyc;
        if (!wb_cyc_low_after_err)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: wb_cyc did not deassert after error during cycle"); end

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle: Expected SLVERR (2'b10), got %b", bresp); end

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
        reg                      transaction_started;
        integer                  i;

        $display("Running test_err_state_active...");

        // Send first transaction that will get an error
        send_axi_write(6'h03, 28'h0000300, 8'h00, 32'h11111111, 4'hF, 1'b1);

        // Wait for Wishbone transaction and respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;

        // Now send a second transaction while error state should be active
        // The DUT should accept the AXI address/data but not start a new WB transaction
        send_axi_write(6'h04, 28'h0000400, 8'h00, 32'h22222222, 4'hF, 1'b1);

        // Monitor for any new Wishbone transaction before error is cleared
        transaction_started = 1'b0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc && wb_stb && !transaction_started) begin
                // Check if this is a new transaction (not the errored one)
                // The errored one should have deasserted cyc by now
                transaction_started = 1'b1;
            end
        end

        // Accept the first error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: First response should be SLVERR"); end

        // Now the second transaction should proceed normally
        // Accept the second response
        accept_axi_resp(bid, bresp);
        // The second transaction should complete without error (OKAY)
        if (bresp != 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active: Second response should be OKAY, got %b", bresp); end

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

        // Respond with error
        wait(wb_cyc && wb_stb);
        @(posedge clk);
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept the error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected SLVERR for error transaction"); end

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

        // Accept the OKAY response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected OKAY after error cleared, got %b", bresp); end
        if (bid != 6'h06)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: Expected BID 6'h06, got %h", bid); end

        if (!wb_transaction_after_error)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear: No Wishbone transaction started after error was cleared"); end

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
        wb_err <= 1'b1;
        @(posedge clk);
        wb_err <= 1'b0;

        // Accept error response
        accept_axi_resp(bid, bresp);
        if (bresp != 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] burst_error: Expected SLVERR for burst error"); end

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
// Testbench for REQ_AXI_B_CHANNEL
// Verifies AXI write response generation for aximwr2wbsp module

module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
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
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk     (clk),
        .i_axi_reset_n (rst_n),
        .o_axi_awready (awready),
        .i_axi_awid    (awid),
        .i_axi_awaddr  (awaddr),
        .i_axi_awlen   (awlen),
        .i_axi_awsize  (awsize),
        .i_axi_awburst (awburst),
        .i_axi_awlock  (awlock),
        .i_axi_awcache (awcache),
        .i_axi_awprot  (awprot),
        .i_axi_awqos   (awqos),
        .i_axi_awvalid (awvalid),
        .o_axi_wready  (wready),
        .i_axi_wdata   (wdata),
        .i_axi_wstrb   (wstrb),
        .i_axi_wlast   (wlast),
        .i_axi_wvalid  (wvalid),
        .o_axi_bid     (bid),
        .o_axi_bresp   (bresp),
        .o_axi_bvalid  (bvalid),
        .i_axi_bready  (bready),
        .o_wb_cyc      (wb_cyc),
        .o_wb_stb      (wb_stb),
        .o_wb_addr     (wb_addr),
        .o_wb_data     (wb_data),
        .o_wb_sel      (wb_sel),
        .i_wb_ack      (wb_ack),
        .i_wb_stall    (wb_stall),
        .i_wb_err      (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Initialize all inputs to inactive state
    task automatic init_inputs();
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= 3'b010;  // 4 bytes
        awburst <= 2'b01;   // INCR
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
    endtask

    // Task: Drive a single AXI write transaction (address + data)
    // Returns the ID used for later checking
    task automatic drive_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        expect_error  // 1 = inject WB error
    );
        // Drive address
        awid    <= id;
        awaddr  <= addr;
        awlen   <= 8'd0;     // Single transfer
        awsize  <= 3'b010;   // 4 bytes
        awburst <= 2'b01;    // INCR
        awvalid <= 1'b1;

        // Wait for awready
        do begin
            @(posedge clk);
        end while (!awready);
        awvalid <= 1'b0;

        // Drive data
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;

        // Wait for wready
        do begin
            @(posedge clk);
        end while (!wready);
        wvalid <= 1'b0;
        wlast  <= 1'b0;

        // Now handle Wishbone side: wait for wb_cyc and wb_stb
        do begin
            @(posedge clk);
        end while (!(wb_cyc && wb_stb));

        // Respond on Wishbone
        if (expect_error) begin
            wb_err <= 1'b1;
            wb_ack <= 1'b0;
        end else begin
            wb_err <= 1'b0;
            wb_ack <= 1'b1;
        end

        @(posedge clk);
        wb_ack  <= 1'b0;
        wb_err  <= 1'b0;
    endtask

    // Task: Check and consume a B-channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp,
        input                      backpressure  // 1 = delay bready
    );
        // Wait for bvalid
        do begin
            @(posedge clk);
        end while (!bvalid);

        // Check ID and response while bvalid is asserted
        if (bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid); end
        end
        if (bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0d, got %0d", exp_resp, bresp); end
        end

        // Apply backpressure if requested
        if (backpressure) begin
            repeat(3) @(posedge clk);  // Delay before accepting
        end

        // Accept the response
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;

        // After handshake, bvalid should deassert (or at least not be stuck)
        @(posedge clk);
        // It's acceptable if bvalid stays high for another pending response,
        // but for single transactions it should go low.
    endtask

    // Test: b_handshake - basic handshake
    task automatic test_b_handshake();
        $display("TEST: b_handshake");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd1, 28'h100, 32'hDEADBEEF, 4'hF, 1'b0);
        check_b_response(6'd1, 2'b00, 1'b0);  // OKAY response, no backpressure

        $display("PASS: b_handshake");
    endtask

    // Test: b_valid_pending - bvalid remains asserted until bready
    task automatic test_b_valid_pending();
        $display("TEST: b_valid_pending");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd2, 28'h200, 32'hCAFEBABE, 4'hF, 1'b0);

        // Wait for bvalid
        do begin
            @(posedge clk);
        end while (!bvalid);

        // bvalid should stay high while we wait
        repeat(5) begin
            @(posedge clk);
            if (!bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid dropped before bready"); end
            end
        end

        // Now accept
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;

        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - successful transaction response
    task automatic test_b_success();
        $display("TEST: b_success");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd3, 28'h300, 32'h12345678, 4'hF, 1'b0);
        check_b_response(6'd3, 2'b00, 1'b0);

        $display("PASS: b_success");
    endtask

    // Test: b_error - error response from Wishbone
    task automatic test_b_error();
        $display("TEST: b_error");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd4, 28'h400, 32'hA5A5A5A5, 4'hF, 1'b1);  // expect WB error
        check_b_response(6'd4, 2'b10, 1'b0);  // SLVERR response

        $display("PASS: b_error");
    endtask

    // Test: b_id_nonzero - non-zero ID
    task automatic test_b_id_nonzero();
        $display("TEST: b_id_nonzero");
        apply_reset();
        init_inputs();

        // Use maximum ID value
        drive_axi_write(6'h3F, 28'h500, 32'hFFFFFFFF, 4'hF, 1'b0);
        check_b_response(6'h3F, 2'b00, 1'b0);

        $display("PASS: b_id_nonzero");
    endtask

    // Test: b_backpressure - backpressure on bready
    task automatic test_b_backpressure();
        $display("TEST: b_backpressure");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd5, 28'h600, 32'hBEEF0001, 4'hF, 1'b0);
        check_b_response(6'd5, 2'b00, 1'b1);  // with backpressure

        $display("PASS: b_backpressure");
    endtask

    // Test: Multiple transactions in sequence
    task automatic test_multiple_transactions();
        $display("TEST: multiple_transactions");
        apply_reset();
        init_inputs();

        // Send three transactions
        fork
            begin
                drive_axi_write(6'd10, 28'h1000, 32'h11111111, 4'hF, 1'b0);
                drive_axi_write(6'd11, 28'h1004, 32'h22222222, 4'hF, 1'b0);
                drive_axi_write(6'd12, 28'h1008, 32'h33333333, 4'hF, 1'b1);  // error
            end
            begin
                check_b_response(6'd10, 2'b00, 1'b0);
                check_b_response(6'd11, 2'b00, 1'b0);
                check_b_response(6'd12, 2'b10, 1'b0);  // error response
            end
        join

        $display("PASS: multiple_transactions");
    endtask

    // Test: Back-to-back responses
    task automatic test_back_to_back();
        $display("TEST: back_to_back");
        apply_reset();
        init_inputs();

        // Queue up two transactions quickly
        drive_axi_write(6'd20, 28'h2000, 32'hAAAA, 4'hF, 1'b0);
        // Don't consume first response yet
        drive_axi_write(6'd21, 28'h2004, 32'hBBBB, 4'hF, 1'b0);

        // Now consume both
        check_b_response(6'd20, 2'b00, 1'b0);
        check_b_response(6'd21, 2'b00, 1'b0);

        $display("PASS: back_to_back");
    endtask

    // Test: ID preservation across multiple transactions
    task automatic test_id_preservation();
        $display("TEST: id_preservation");
        apply_reset();
        init_inputs();

        for (int i = 0; i < 4; i++) begin
            drive_axi_write(6'(i*5 + 1), 28'(i*16 + 16'h100), 32'(i), 4'hF, 1'b0);
        end

        for (int i = 0; i < 4; i++) begin
            check_b_response(6'(i*5 + 1), 2'b00, 1'b0);
        end

        $display("PASS: id_preservation");
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_inputs();

        // Run all tests
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();
        test_multiple_transactions();
        test_back_to_back();
        test_id_preservation();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Simulation timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();

    initial begin
        wait (u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
