module tb_REQ_WB_ERROR_HANDLING;

    // DUT Parameters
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
    task send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Wait for AW ready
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

    // Task: Complete a Wishbone transaction with error
    // Asserts wb_err while stb is active, then deasserts after cycle ends
    task wb_respond_with_error();
        // Wait for wb_stb to be asserted
        while (!wb_stb) @(posedge clk);
        // Assert error on the next cycle (or same cycle if already asserted)
        @(posedge clk);
        wb_err <= 1'b1;
        // Wait for wb_cyc and wb_stb to deassert (DUT should terminate)
        do @(posedge clk); while (wb_cyc || wb_stb);
        // Deassert error
        wb_err <= 1'b0;
    endtask

    // Task: Complete a Wishbone transaction normally (ack)
    task wb_respond_with_ack();
        while (!wb_stb) @(posedge clk);
        @(posedge clk);
        wb_ack <= 1'b1;
        do @(posedge clk); while (wb_cyc || wb_stb);
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for and check AXI response
    task check_axi_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        // Wait for bvalid
        while (!axi_bvalid) @(posedge clk);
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
        // Description: Assert wb_err while wb_cyc is active but wb_stb
        //              might be deasserted (e.g., during a stall).
        //              We create a stall condition, then assert error.
        // Expectation: DUT terminates cycle, records error, returns SLVERR.
        // ------------------------------------------------------------
        $display("Test: wb_err_during_cycle");
        // Start a transaction
        fork
            begin
                send_axi_write(6'd2, 28'h2000, 32'hCAFEBABE, 4'hF);
            end
            begin
                // Wait for stb
                while (!wb_stb) @(posedge clk);
                // Assert stall to hold the transaction
                wb_stall <= 1'b1;
                @(posedge clk);
                // Now assert error while stalled (cyc=1, stb=1, stall=1)
                wb_err <= 1'b1;
                // Wait for DUT to terminate
                do @(posedge clk); while (wb_cyc || wb_stb);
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
                // Wait a few cycles to ensure no wb_cyc
                repeat(10) @(posedge clk);
                if (wb_cyc) begin
                    $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc asserted while error state should be active");
                end
            end
        join
        // Now consume the first error response
        check_axi_response(6'd3, 2'b10);
        // After clearing error state, the second transaction should proceed
        // We need to complete it (with ack or error). Let's use ack.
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
        //              This is partially covered above, but we do a
        //              dedicated test: cause error, consume response,
        //              then send a new write and verify it completes OK.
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
