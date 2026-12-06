module tb_REQ_VALID_OUTPUT_CONTROL;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic [127:0]               i_wdata;
    logic [15:0]                i_be;
    logic [31:0]                i_addr;
    logic [127:0]               o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic [127:0]               o_wdata;
    logic [15:0]                o_be;
    logic [31:0]                o_addr;
    logic [127:0]               i_rdata;
    logic                       i_rdata_valid;

    // DUT instantiation
    a25_wishbone_buf dut (
        .i_clk          (i_clk),
        .i_req          (i_req),
        .i_write        (i_write),
        .i_wdata        (i_wdata),
        .i_be           (i_be),
        .i_addr         (i_addr),
        .o_rdata        (o_rdata),
        .o_ack          (o_ack),
        .o_valid        (o_valid),
        .i_accepted     (i_accepted),
        .o_write        (o_write),
        .o_wdata        (o_wdata),
        .o_be           (o_be),
        .o_addr         (o_addr),
        .i_rdata        (i_rdata),
        .i_rdata_valid  (i_rdata_valid)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test control
    initial begin
        // Initialize all inputs
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;

        // Apply reset-like state: drive a few cycles with no requests
        repeat(5) @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 1: valid_with_buffered
        // Description: o_valid is asserted when there is a buffered request
        // and the module is not waiting for read data.
        // Approach: Push a write request into the buffer (i_req=1, i_write=1)
        // while i_accepted=0 so it gets buffered. Then deassert i_req.
        // The buffered request should cause o_valid to assert.
        // ------------------------------------------------------------
        $display("Test 1: valid_with_buffered");
        // Drive a write request that will be buffered (i_accepted=0)
        @(posedge i_clk);
        i_req   <= 1;
        i_write <= 1;
        i_wdata <= 128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444;
        i_be    <= 16'hFFFF;
        i_addr  <= 32'hDEAD_BEEF;
        i_accepted <= 0;

        @(posedge i_clk);
        // After one cycle, the request should be buffered (push occurs)
        // Deassert i_req
        i_req   <= 0;
        i_write <= 0;

        @(posedge i_clk);
        // Now o_valid should be high because there is a buffered request
        // and we are not waiting for read data.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid expected 1, got %b", o_valid);
        end

        // Clean up: accept the buffered request to empty buffer
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        @(posedge i_clk);
        // Buffer should now be empty, o_valid should go low
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered cleanup: o_valid expected 0 after pop, got %b", o_valid);
        end

        // ------------------------------------------------------------
        // Test 2: valid_with_new_request
        // Description: o_valid is asserted when there is a new request
        // (i_req=1) and the module is not waiting for read data.
        // Approach: Drive a new write request with i_accepted=0.
        // The request should appear on outputs and o_valid should be high.
        // ------------------------------------------------------------
        $display("Test 2: valid_with_new_request");
        @(posedge i_clk);
        i_req   <= 1;
        i_write <= 1;
        i_wdata <= 128'h5555_6666_7777_8888_9999_AAAA_BBBB_CCCC;
        i_be    <= 16'h00FF;
        i_addr  <= 32'hCAFE_BABE;
        i_accepted <= 0;

        @(posedge i_clk);
        // o_valid should be high because there is a new request and not waiting for rdata
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1, got %b", o_valid);
        end

        // Clean up: accept the request
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        i_req <= 0;
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Test 3: valid_suppressed_waiting_rdata
        // Description: o_valid is suppressed (0) when the module is waiting
        // for read data to become valid, even if there is a buffered request
        // or a new request.
        // Approach: Initiate a read request (i_write=0) and get it accepted.
        // This sets busy_reading_r / wait_rdata_valid_r.
        // While waiting for i_rdata_valid, drive a new write request.
        // o_valid should remain low because we are waiting for read data.
        // ------------------------------------------------------------
        $display("Test 3: valid_suppressed_waiting_rdata");
        // First, ensure buffer is empty
        @(posedge i_clk);
        i_req   <= 1;
        i_write <= 0;  // Read request
        i_addr  <= 32'h1000_0000;
        i_accepted <= 1; // Accept immediately

        @(posedge i_clk);
        // Read request accepted, now waiting for rdata_valid
        i_req   <= 0;
        i_accepted <= 0;

        @(posedge i_clk);
        // Now drive a new write request while still waiting for read data
        i_req   <= 1;
        i_write <= 1;
        i_wdata <= 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        i_be    <= 16'hFFFF;
        i_addr  <= 32'h2000_0000;
        i_accepted <= 0;

        @(posedge i_clk);
        // o_valid should be 0 because we are waiting for read data
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata, got %b", o_valid);
        end

        // Now complete the read by asserting i_rdata_valid
        i_rdata <= 128'hABCD_EF01_2345_6789;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata_valid <= 0;
        i_req <= 0;

        @(posedge i_clk);
        // After read completes, the buffered write request should now cause o_valid to assert
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata after read complete: o_valid expected 1, got %b", o_valid);
        end

        // Clean up: accept the buffered write
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
        @(posedge i_clk);

        // ------------------------------------------------------------
        // Additional corner: valid suppressed when buffer empty and no new request
        // ------------------------------------------------------------
        $display("Test 4: valid_low_when_idle");
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_low_when_idle: o_valid expected 0 when idle, got %b", o_valid);
        end

        // All tests passed
        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
