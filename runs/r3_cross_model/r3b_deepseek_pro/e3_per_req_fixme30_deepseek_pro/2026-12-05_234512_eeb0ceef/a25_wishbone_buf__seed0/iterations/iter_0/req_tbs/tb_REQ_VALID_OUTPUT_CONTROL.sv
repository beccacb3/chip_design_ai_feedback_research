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

    // Helper task to drive a write request and wait for acceptance
    task drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        @(negedge i_clk);
        i_req   = 1;
        i_write = 1;
        i_addr  = addr;
        i_wdata = wdata;
        i_be    = be;
        @(posedge i_clk);
        // Wait for o_valid to be asserted and i_accepted to be driven
        // The testbench will control i_accepted externally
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

    // =====================================================================
    // Test: valid_with_buffered
    // Description: o_valid is asserted when there is a buffered request
    // and the module is not waiting for read data.
    // =====================================================================
    task test_valid_with_buffered();
        $display("Running test_valid_with_buffered...");

        // Buffer a write request (push into buffer without accepting)
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE, 16'hFFFF);
        // At this point, o_valid should be asserted because there is a new request
        // Wait one cycle for outputs to settle
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when new write request present");
        end

        // Now accept the request (pop from buffer side)
        accept_request();
        // After acceptance, the request might be buffered if not immediately processed?
        // Actually, the spec says: buffer write requests when bus not ready.
        // If we accept, the request is removed from output, but if we had another request pending?
        // Let's create a second request while first is still in buffer.
        // First, clear request
        clear_request();
        @(posedge i_clk);

        // Now we have one buffered write (since we accepted it, it might have been popped)
        // Let's check: after acceptance, o_valid should go low if no other request
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not deasserted after acceptance and no new request");
        end

        // Now push two write requests without accepting to fill buffer
        // First write
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted for first buffered write");
        end
        // Do not accept yet, just clear request
        clear_request();
        @(posedge i_clk);
        // o_valid should remain high because the request is buffered
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted for buffered request after request deasserted");
        end

        // Second write (should be buffered as well, buffer depth 2)
        drive_write_request(32'hC000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFF00);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when second write request present and buffer has space");
        end
        clear_request();
        @(posedge i_clk);
        // o_valid should still be high because buffer has entries
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted when buffer has entries and no new request");
        end

        // Now accept one request, buffer should still have one entry
        accept_request();
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid not asserted after one pop, buffer still has entry");
        end

        // Accept second request, buffer should become empty
        accept_request();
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

        // Case 1: New write request, buffer empty
        drive_write_request(32'h1000_0000, 128'h1, 16'h1);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted for new write request");
        end
        // Accept and clear
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Case 2: New read request, buffer empty
        drive_read_request(32'h2000_0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted for new read request");
        end
        // Accept the read request
        accept_request();
        // After acceptance, o_valid should go low because we are waiting for rdata_valid
        @(posedge i_clk);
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
        accept_request();
        clear_request();
        @(posedge i_clk);
        // Still one buffered, o_valid should be high
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid not asserted after accepting one, buffer still has entry");
        end
        accept_request();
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

        // First, initiate a read request and accept it to enter wait_rdata_valid state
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

        // While waiting, try to assert a new write request
        drive_write_request(32'h6000_0000, 128'hBEEF, 16'hFFFF);
        @(posedge i_clk);
        // o_valid should remain low because we are still waiting for rdata_valid
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid asserted while waiting for rdata_valid with new write request");
        end
        // Clear the write request (it should be buffered? Actually, spec says buffer write requests.
        // But o_valid should still be low because waiting for rdata)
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

        // Accept the buffered write
        accept_request();
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid not deasserted after accepting buffered write");
        end

        // Second scenario: buffer has entries, then start a read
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

        // Clean up: accept the buffered write
        accept_request();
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
