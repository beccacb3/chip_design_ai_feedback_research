module tb_REQ_WB_ERROR_HANDLING;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4
    localparam TIMEOUT_CYCLES = 1000;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI Write Address Channel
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

    // AXI Write Data Channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone Interface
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
    // Returns when both address and data have been accepted
    task send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        integer timeout;
        // Wait for AW ready with timeout
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;     // Single beat
        axi_awsize  <= 3'd2;     // 4 bytes
        axi_awburst <= 2'd1;     // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;
        timeout = 0;
        while (!axi_awready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_awready");
            end
        end
        axi_awvalid <= 1'b0;

        // Wait for W ready with timeout
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        timeout = 0;
        while (!axi_wready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_wready");
            end
        end
        axi_wvalid <= 1'b0;
    endtask

    // Task: Wait for wb_stb to be asserted, with timeout
    task wait_wb_stb();
        integer timeout;
        timeout = 0;
        while (!wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_stb assertion");
            end
        end
    endtask

    // Task: Wait for wb_cyc and wb_stb to both deassert, with timeout
    task wait_wb_idle();
        integer timeout;
        timeout = 0;
        while (wb_cyc || wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_cyc/wb_stb deassertion");
            end
        end
    endtask

    // Task: Complete a Wishbone transaction with error
    // Asserts wb_err in the same cycle as wb_stb is first seen,
    // then waits for DUT to terminate the cycle.
    task wb_respond_with_error();
        wait_wb_stb();
        // Assert error immediately in the same cycle we see stb
        // Drive on negedge to avoid race with DUT sampling at posedge
        @(negedge clk);
        wb_err <= 1'b1;
        @(negedge clk); // hold for one full cycle
        // Wait for DUT to terminate
        wait_wb_idle();
        // Deassert error after cycle ends
        wb_err <= 1'b0;
    endtask

    // Task: Complete a Wishbone transaction normally (ack)
    // Asserts wb_ack in the same cycle as wb_stb is first seen,
    // then waits for DUT to complete the cycle.
    task wb_respond_with_ack();
        wait_wb_stb();
        // Assert ack immediately in the same cycle we see stb
        @(negedge clk);
        wb_ack <= 1'b1;
        @(negedge clk); // hold for one full cycle
        // Wait for DUT to terminate
        wait_wb_idle();
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for and check AXI response
    task check_axi_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        integer timeout;
        // Wait for bvalid with timeout
        timeout = 0;
        while (!axi_bvalid) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_bvalid");
            end
        end
        // Check ID and response
        if (axi_bid !== exp_id) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch. Expected %0d, got %0d", exp_id, axi_bid);
        end
        if (axi_bresp !== exp_resp) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response BRESP mismatch. Expected %0d, got %0d", exp_resp, axi_bresp);
        end
        // Accept response
        axi_bready <= 1'b1;
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // Task: Wait for a specified number of cycles and check wb_cyc is NOT asserted
    task check_no_wb_cyc_for_cycles(input integer num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc asserted when it should be inactive (error state)");
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: wb_err_during_stb
        // Description: Assert wb_err while wb_stb is active.
        // Expectation: DUT terminates wb_cyc and wb_stb, records error,
        //              and returns error response (SLVERR = 2'b10).
        // ------------------------------------------------------------
        $display("Test: wb_err_during_stb");
        fork
            begin
                send_axi_write(6'd1, 28'h1000, 32'hDEADBEEF, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Check that error response is returned
        check_axi_response(6'd1, 2'b10);
        $display("PASS: wb_err_during_stb");

        // ------------------------------------------------------------
        // Scenario 2: wb_err_during_cycle
        // Description: Assert wb_err while wb_cyc is active but during
        //              a stall condition (wb_stb may remain asserted).
        //              We create a stall, then assert error.
        // Expectation: DUT terminates cycle, records error, returns SLVERR.
        // ------------------------------------------------------------
        $display("Test: wb_err_during_cycle");
        fork
            begin
                send_axi_write(6'd2, 28'h2000, 32'hCAFEBABE, 4'hF);
            end
            begin
                // Wait for stb
                wait_wb_stb();
                // Assert stall to hold the transaction
                @(negedge clk);
                wb_stall <= 1'b1;
                @(negedge clk); // one full cycle with stall
                // Now assert error while stalled (cyc=1, stb=1, stall=1)
                wb_err <= 1'b1;
                @(negedge clk); // hold error for one full cycle
                // Wait for DUT to terminate
                wait_wb_idle();
                wb_err   <= 1'b0;
                wb_stall <= 1'b0;
            end
        join
        check_axi_response(6'd2, 2'b10);
        $display("PASS: wb_err_during_cycle");

        // ------------------------------------------------------------
        // Scenario 3: err_state_active
        // Description: After an error, the DUT enters error state.
        //              While in error state, it must not start a new
        //              Wishbone transaction. We send a new AXI write
        //              and verify that wb_cyc is not asserted until
        //              the error state is cleared (by draining the
        //              error response).
        // ------------------------------------------------------------
        $display("Test: err_state_active");
        // First, cause an error
        fork
            begin
                send_axi_write(6'd3, 28'h3000, 32'h11111111, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Do NOT consume the response yet. Send another write.
        // The DUT should accept the AXI address/data (if FIFO not full)
        // but must NOT assert wb_cyc because error state is active.
        fork
            begin
                // Send second write while error response is pending
                send_axi_write(6'd4, 28'h4000, 32'h22222222, 4'hF);
            end
            begin
                // Monitor wb_cyc: it should NOT assert until error is cleared
                check_no_wb_cyc_for_cycles(20);
            end
        join
        // Now consume the first error response
        check_axi_response(6'd3, 2'b10);
        // After clearing error state, the second transaction should proceed
        // Complete it with ack
        fork
            begin
                wb_respond_with_ack();
            end
            begin
                check_axi_response(6'd4, 2'b00); // OKAY
            end
        join
        $display("PASS: err_state_active");

        // ------------------------------------------------------------
        // Scenario 4: err_state_clear
        // Description: Verify that after the error response is consumed
        //              (bready), the error state is cleared and new
        //              Wishbone transactions can proceed normally.
        // ------------------------------------------------------------
        $display("Test: err_state_clear");
        // Cause error
        fork
            begin
                send_axi_write(6'd5, 28'h5000, 32'h33333333, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Consume error response
        check_axi_response(6'd5, 2'b10);
        // Now send a new write and verify it completes normally
        fork
            begin
                send_axi_write(6'd6, 28'h6000, 32'h44444444, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd6, 2'b00);
        $display("PASS: err_state_clear");

        // ------------------------------------------------------------
        // Additional corner: Multiple errors in succession
        // ------------------------------------------------------------
        $display("Test: multiple_errors");
        // Error 1
        fork
            begin
                send_axi_write(6'd7, 28'h7000, 32'h55555555, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd7, 2'b10);
        // Error 2 immediately after
        fork
            begin
                send_axi_write(6'd8, 28'h8000, 32'h66666666, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd8, 2'b10);
        // Normal after errors
        fork
            begin
                send_axi_write(6'd9, 28'h9000, 32'h77777777, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd9, 2'b00);
        $display("PASS: multiple_errors");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end

endmodule
