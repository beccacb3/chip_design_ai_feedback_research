module tb_REQ_VALID_OUTPUT_CONTROL;

    // DUT signals
    logic                       i_clk;
    logic                       i_req;
    logic                       i_write;
    logic       [127:0]         i_wdata;
    logic       [15:0]          i_be;
    logic       [31:0]          i_addr;
    logic       [127:0]         o_rdata;
    logic                       o_ack;
    logic                       o_valid;
    logic                       i_accepted;
    logic                       o_write;
    logic       [127:0]         o_wdata;
    logic       [15:0]          o_be;
    logic       [31:0]          o_addr;
    logic       [127:0]         i_rdata;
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

        // Apply reset-like state by waiting a few cycles with no activity
        repeat(5) @(posedge i_clk);

        // Run the three required scenarios
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();

        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

    // ------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------

    // Wait for N positive clock edges
    task automatic wait_clks(int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Drive a write request on the DUT inputs
    task automatic drive_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Drive a read request on the DUT inputs
    task automatic drive_read_request(
        input [31:0] addr
    );
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
    endtask

    // Clear request inputs
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
    endtask

    // Pulse i_accepted for one cycle (bus-side acceptance)
    task automatic accept_request();
        i_accepted <= 1;
        @(posedge i_clk);
        i_accepted <= 0;
    endtask

    // Provide read data with valid pulse and handle the resulting o_ack handshake.
    // After i_rdata_valid is asserted, the DUT will assert o_ack to signal
    // completion of the read. The testbench must respond by asserting i_accepted
    // to complete the handshake, allowing the DUT to exit the wait_rdata_valid_r state.
    task automatic provide_read_data_and_handshake(
        input [127:0] rdata
    );
        i_rdata       <= rdata;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        i_rdata       <= 128'h0;
        i_rdata_valid <= 0;

        // Wait for the DUT to assert o_ack for the completed read
        // and then handshake by asserting i_accepted.
        // We wait up to a few cycles to avoid infinite loops.
        begin
            integer wait_cnt;
            wait_cnt = 0;
            while (o_ack !== 1'b1 && wait_cnt < 10) begin
                @(posedge i_clk);
                wait_cnt = wait_cnt + 1;
            end
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] provide_read_data_and_handshake: o_ack not asserted after read data valid");
            end
            // Handshake: accept the acknowledgment
            i_accepted <= 1;
            @(posedge i_clk);
            i_accepted <= 0;
        end
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_with_buffered
    // Description: o_valid is asserted when there is a buffered
    //              request and the module is not waiting for read
    //              data to become valid.
    // ------------------------------------------------------------
    task automatic test_valid_with_buffered();
        $display("Running test_valid_with_buffered...");

        // Reset state: wait a few cycles with no activity
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Push a write request into the buffer.
        // Drive a write request and accept it so it gets buffered.
        drive_write_request(32'hA000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);
        // First accept: the request is accepted by the bus and stored in the buffer
        accept_request();
        // Clear the request input. The buffered request remains.
        clear_request();
        @(posedge i_clk);

        // Step 2: Now there is a buffered write request.
        // o_valid should be high because:
        // - There is a buffered request (wbuf_used_r > 0)
        // - Module is not waiting for read data
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid expected 1 after buffering write request, got %b", o_valid);
        end

        // Verify that the outputs reflect the buffered request
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_write expected 1, got %b", o_write);
        end
        if (o_addr !== 32'hA000_0000) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_addr mismatch");
        end
        if (o_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_wdata mismatch");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_be mismatch");
        end

        // Step 3: Pop the buffered request by accepting it on the bus side.
        // This second accept consumes the buffered request.
        accept_request();
        @(posedge i_clk);
        // After popping, buffer becomes empty, o_valid should go low.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid expected 0 after popping buffered request, got %b", o_valid);
        end

        $display("test_valid_with_buffered PASSED");
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_with_new_request
    // Description: o_valid is asserted when there is a new request
    //              (i_req=1) and the module is not waiting for read
    //              data to become valid.
    // ------------------------------------------------------------
    task automatic test_valid_with_new_request();
        $display("Running test_valid_with_new_request...");

        // Reset state
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Drive a new write request but do NOT accept it yet.
        // When buffer is empty and a new request arrives,
        // it is presented directly on the outputs (bypass buffer).
        drive_write_request(32'hB000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        @(posedg i_clk);

        // Check o_valid is high because there is a new request and not waiting for rdata.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1 with new request, got %b", o_valid);
        end

        // Check outputs reflect the new request
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_write expected 1");
        end
        if (o_addr !== 32'hB000_0000) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_addr mismatch");
        end
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_wdata mismatch");
        end
        if (o_be !== 16'h00FF) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_be mismatch");
        end

        // Step 2: Accept the request. This pushes it into the buffer.
        accept_request();
        // Clear the request input. The buffered request remains.
        clear_request();
        @(posedge i_clk);

        // After acceptance and request deassertion, the request is now buffered.
        // o_valid should remain high because there is a buffered request.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1 after request accepted and buffered, got %b", o_valid);
        end

        // Step 3: Pop the buffered request by accepting it on the bus side.
        accept_request();
        @(posedge i_clk);

        // Now buffer is empty, o_valid should go low.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 after popping buffered request, got %b", o_valid);
        end

        // Step 4: Test with a read request (new request, not waiting for rdata yet).
        drive_read_request(32'hC000_0000);
        @(posedge i_clk);

        // For a read request, o_valid should be high because it's a new request
        // and we are not yet waiting for rdata (busy_reading_r not set until accepted).
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 1 for new read request, got %b", o_valid);
        end

        // Accept the read request
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now the module is waiting for read data (busy_reading_r = 1).
        // o_valid should be suppressed (low) because we are waiting for rdata.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 while waiting for rdata, got %b", o_valid);
        end

        // Provide read data to complete the read transaction, including handshake
        provide_read_data_and_handshake(128'hABCD_EF01_2345_6789);
        @(posedg i_clk);

        // After read data valid and handshake, o_valid should go low (no pending request).
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid expected 0 after read completes, got %b", o_valid);
        end

        $display("test_valid_with_new_request PASSED");
    endtask

    // ------------------------------------------------------------
    // Scenario: valid_suppressed_waiting_rdata
    // Description: o_valid is suppressed (low) when the module is
    //              waiting for read data to become valid, even if
    //              there is a buffered request or a new request.
    // ------------------------------------------------------------
    task automatic test_valid_suppressed_waiting_rdata();
        $display("Running test_valid_suppressed_waiting_rdata...");

        // Reset state
        clear_request();
        i_accepted <= 0;
        wait_clks(3);

        // Step 1: Initiate a read request and accept it, so module enters
        //         wait_rdata_valid_r state.
        drive_read_request(32'hD000_0000);
        @(posedg i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now module is waiting for read data. o_valid must be 0.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata (no other request), got %b", o_valid);
        end

        // Step 2: While waiting for rdata, drive a new write request.
        //         o_valid should remain 0 because module is still waiting for rdata.
        drive_write_request(32'hE000_0000, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF);
        @(posedg i_clk);

        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata with new write request, got %b", o_valid);
        end

        // Step 3: Provide the read data to complete the read transaction, with handshake.
        provide_read_data_and_handshake(128'h2222_3333_4444_5555);
        @(posedge i_clk);

        // After read completes and handshake, the new write request should now be presented.
        // o_valid should become 1 because there is a pending new request.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 after read completes and new request pending, got %b", o_valid);
        end

        // Accept the write request (push into buffer) and then pop it
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Request is now buffered, o_valid should remain 1
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 with buffered request, got %b", o_valid);
        end

        // Pop the buffered request
        accept_request();
        @(posedg i_clk);

        // o_valid should go low
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 after write accepted and popped, got %b", o_valid);
        end

        // Step 4: Test suppression with a buffered request while waiting for rdata.
        // First, buffer a write request.
        drive_write_request(32'hF000_0000, 128'hDEAD_BEEF_CAFE_BABE, 16'h00FF);
        @(posedg i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now buffer has one entry. o_valid should be 1.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 with buffered request, got %b", o_valid);
        end

        // Drain the buffer first so we can issue a read.
        accept_request(); // pop the buffered write
        @(posedg i_clk);
        clear_request();
        @(posedge i_clk);

        // Now buffer empty. Drive read request.
        drive_read_request(32'h0000_1000);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now waiting for rdata. o_valid should be 0.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 while waiting for rdata (step 4), got %b", o_valid);
        end

        // While waiting, buffer a write request by driving and accepting it.
        drive_write_request(32'hF000_0000, 128'hCAFE_BABE_DEAD_BEEF, 16'hFFFF);
        @(posedge i_clk);
        accept_request();
        clear_request();
        @(posedge i_clk);

        // Now we have a buffered write request, but still waiting for rdata.
        // o_valid must remain 0.
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 with buffered request while waiting for rdata, got %b", o_valid);
        end

        // Provide read data with handshake
        provide_read_data_and_handshake(128'h1234_5678_9ABC_DEF0);
        @(posedge i_clk);

        // After read completes and handshake, o_valid should become 1 because buffered request exists.
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 1 after read completes with buffered request, got %b", o_valid);
        end

        // Clean up: pop the buffered request
        accept_request();
        @(posedge i_clk);
        clear_request();
        @(posedge i_clk);

        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid expected 0 after cleanup, got %b", o_valid);
        end

        $display("test_valid_suppressed_waiting_rdata PASSED");
    endtask

endmodule
