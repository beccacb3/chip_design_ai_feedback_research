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

    // Task to apply reset-like state by initializing all inputs
    task init();
        i_clk        = 0;
        i_req        = 0;
        i_write      = 0;
        i_wdata      = 128'h0;
        i_be         = 16'h0;
        i_addr       = 32'h0;
        i_accepted   = 0;
        i_rdata      = 128'h0;
        i_rdata_valid = 0;
        // Wait a few cycles to clear any internal state
        repeat(5) @(posedge i_clk);
    endtask

    // Helper task to drive a write request
    task drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_addr  = addr;
        i_wdata = wdata;
        i_be    = be;
        @(posedge i_clk);
    endtask

    // Helper task to drive a read request
    task drive_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req   = 1;
        i_write = 0;
        i_addr  = addr;
        @(posedge i_clk);
    endtask

    // Helper task to clear request
    task clear_request();
        @(negedge i_clk);
        i_req   = 0;
        i_write = 0;
        @(posedge i_clk);
    endtask

    // Helper task to accept a request on the bus side
    task accept_request();
        @(negedge i_clk);
        i_accepted = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_accepted = 0;
        @(posedge i_clk);
    endtask

    // Helper task to provide read data valid
    task provide_read_data(input [127:0] rdata);
        @(negedge i_clk);
        i_rdata       = rdata;
        i_rdata_valid = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rdata_valid = 0;
        @(posedge i_clk);
    endtask

    // Helper task to wait for o_ack and then allow deassertion
    task wait_acknowledge();
        int timeout;
        timeout = 0;
        // Wait for o_ack to be asserted
        while (o_ack !== 1'b1 && timeout < 20) begin
            @(posedge i_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] wait_acknowledge: timeout waiting for o_ack");
        end
        // After o_ack, wait one more cycle for o_valid to potentially deassert
        @(posedge i_clk);
    endtask

    // Helper task to drain all buffered write requests by accepting until o_valid deasserts
    task drain_buffer();
        int timeout;
        timeout = 0;
        while (o_valid === 1'b1 && timeout < 20) begin
            // If o_valid is high, accept the current request
            accept_request();
            // Wait for acknowledgment to complete
            wait_acknowledge();
            @(posedge i_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] drain_buffer: timeout waiting for buffer to empty");
        end
    endtask

    // =====================================================================
    // Test: valid_with_buffered
    // Description: o_valid is asserted when there is a buffered request
    // and the module is not waiting for read data.
    // =====================================================================
    task test_valid_with_buffered();
        $display("Running test_valid_with_buffered...");

        // Ensure buffer is empty at start
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not deasserted at start");
        end

        // Push first write request into buffer (do not accept yet)
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE, 16'hFFFF);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when new write request present");
        end

        // Clear request; the request should now be buffered, o_valid remains high
        clear_request();
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted for buffered request after request deasserted");
        end

        // Push second write request (buffer depth is 2)
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when second write request present");
        end

        // Clear request; both entries are now buffered, o_valid remains high
        clear_request();
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when buffer has two entries and no new request");
        end

        // Accept first buffered request; one entry remains
        accept_request();
        wait_acknowledge();
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted after one pop, buffer still has entry");
        end

        // Accept second buffered request; buffer should become empty
        accept_request();
        wait_acknowledge();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not deasserted after buffer becomes empty");
        end

        $display("test_valid_with_buffered PASSED");
    endtask

    // =====================================================================
    // Test: valid_with_new_request
    // Description: o_valid is asserted when there is a new request (i_req=1)
    // and the module is not waiting for read data.
    // =====================================================================
    task test_valid_with_new_request();
        $display("Running test_valid_with_new_request...");

        // Ensure buffer is empty
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not deasserted at start");
        end

        // Case 1: New write request, buffer empty
        drive_write_request(32'h1000_0000, 128'h1, 16'h1);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted for new write request");
        end
        // Accept and wait for acknowledgment handshake to complete
        accept_request();
        wait_acknowledge();
        clear_request();
        @(posedge i_clk);
        // After acceptance, acknowledgment, and no buffered entries, o_valid should deassert
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not deasserted after write accepted and acknowledged");
        end

        // Case 2: New read request, buffer empty
        drive_read_request(32'h2000_0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted for new read request");
        end
        // Accept the read request
        accept_request();
        @(posedge i_clk);
        // After acceptance, o_valid should go low because we are waiting for rdata_valid
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not deasserted after read request accepted (waiting for rdata)");
        end
        // Provide read data
        provide_read_data(128'hABCD);
        clear_request();
        @(posedge i_clk);
        // After read data valid, o_valid should remain low if no new request
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid asserted after read data valid with no new request");
        end

        // Case 3: New request while buffer has entries
        // First, buffer a write
        drive_write_request(32'h3000_0000, 128'h5555, 16'hFFFF);
        @(posedge i_clk);
        clear_request();
        @(posedge i_clk);
        // Now buffer has one entry, o_valid should be high
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted when buffer has entry");
        end
        // Now drive a new write request
        drive_write_request(32'h4000_0000, 128'hAAAA, 16'h0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted when new request and buffer has entry");
        end
        // Accept one request and wait for acknowledgment
        accept_request();
        wait_acknowledge();
        clear_request();
        @(posedge i_clk);
        // Still one buffered, o_valid should be high
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted after accepting one, buffer still has entry");
        end
        // Accept the remaining buffered request and wait for acknowledgment
        accept_request();
        wait_acknowledge();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not deasserted after buffer empty");
        end

        $display("test_valid_with_new_request PASSED");
    endtask

    // =====================================================================
    // Test: valid_suppressed_waiting_rdata
    // Description: o_valid is deasserted when the module is waiting for read
    // data to become valid (i_rdata_valid), even if there is a buffered
    // request or a new request.
    // =====================================================================
    task test_valid_suppressed_waiting_rdata();
        $display("Running test_valid_suppressed_waiting_rdata...");

        // Ensure buffer is empty
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not deasserted at start");
        end

        // Scenario 1: Initiate a read request, accept it, then try to buffer a write while waiting for rdata
        drive_read_request(32'h5000_0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not asserted for initial read request");
        end
        accept_request();
        @(posedge i_clk);
        // Now we are waiting for rdata_valid, o_valid should be low
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not deasserted while waiting for rdata_valid");
        end

        // While waiting, assert a new write request
        drive_write_request(32'h6000_0000, 128'hBEEF, 16'hFFFF);
        @(posedge i_clk);
        // o_valid should remain low because we are still waiting for rdata_valid
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid asserted while waiting for rdata_valid with new write request");
        end
        // Clear the write request (it should be buffered internally)
        clear_request();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid asserted while waiting for rdata_valid after write request cleared");
        end

        // Now provide read data
        provide_read_data(128'hCAFE);
        @(posedge i_clk);
        // After read data valid, the buffered write request should now cause o_valid to assert
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not asserted after rdata_valid and buffered write present");
        end

        // Accept the buffered write and wait for acknowledgment
        accept_request();
        wait_acknowledge();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not deasserted after accepting buffered write");
        end

        // Scenario 2: Buffer has entries, then start a read
        // Buffer a write first
        drive_write_request(32'h7000_0000, 128'hDEAD, 16'h00FF);
        @(posedge i_clk);
        clear_request();
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not asserted for buffered write before read");
        end

        // Now start a read request
        drive_read_request(32'h8000_0000);
        @(posedge i_clk);
        // o_valid should still be high because read request is new and we are not yet waiting for rdata
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not asserted for new read request with buffered write");
        end
        // Accept the read request
        accept_request();
        @(posedge i_clk);
        // Now we are waiting for rdata_valid, o_valid should be low even though buffer has write
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid asserted while waiting for rdata_valid with buffered write present");
        end

        // Provide read data
        provide_read_data(128'hF00D);
        @(posedge i_clk);
        // After read data valid, o_valid should assert because buffered write is present
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not asserted after rdata_valid with buffered write");
        end

        // Clean up: accept the buffered write and wait for acknowledgment
        accept_request();
        wait_acknowledge();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not deasserted after final acceptance");
        end

        $display("test_valid_suppressed_waiting_rdata PASSED");
    endtask

    // Main test sequence
    initial begin
        init();

        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();

        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
