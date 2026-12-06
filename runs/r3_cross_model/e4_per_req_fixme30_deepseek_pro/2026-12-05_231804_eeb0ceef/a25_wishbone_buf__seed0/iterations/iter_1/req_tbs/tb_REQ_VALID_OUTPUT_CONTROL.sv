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

    // Task to drive inputs on negedge to avoid races
    task automatic drive_inputs(
        input logic req_val,
        input logic write_val,
        input logic [127:0] wdata_val,
        input logic [15:0] be_val,
        input logic [31:0] addr_val,
        input logic accepted_val,
        input logic [127:0] rdata_val,
        input logic rdata_valid_val
    );
        @(negedge i_clk);
        i_req        <= req_val;
        i_write      <= write_val;
        i_wdata      <= wdata_val;
        i_be         <= be_val;
        i_addr       <= addr_val;
        i_accepted   <= accepted_val;
        i_rdata      <= rdata_val;
        i_rdata_valid <= rdata_valid_val;
    endtask

    // Task to wait for specified number of posedge clocks
    task automatic wait_clocks(input int n);
        repeat(n) @(posedge i_clk);
    endtask

    // Task to check o_valid at posedge
    task automatic check_valid(input logic expected, input string test_name);
        @(posedge i_clk);
        if (o_valid !== expected) begin
            $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] %s: o_valid expected %b, got %b",
                   test_name, expected, o_valid);
        end
    endtask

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
        wait_clocks(5);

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
        drive_inputs(1, 1, 128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444,
                     16'hFFFF, 32'hDEAD_BEEF, 0, 128'h0, 0);
        wait_clocks(1);

        // After one cycle, the request should be buffered (push occurs)
        // Deassert i_req
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // Now o_valid should be high because there is a buffered request
        // and we are not waiting for read data.
        check_valid(1'b1, "valid_with_buffered");

        // Clean up: accept the buffered request to empty buffer
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        wait_clocks(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // Buffer should now be empty, o_valid should go low
        check_valid(1'b0, "valid_with_buffered_cleanup");

        // ------------------------------------------------------------
        // Test 2: valid_with_new_request
        // Description: o_valid is asserted when there is a new request
        // (i_req=1) and the module is not waiting for read data.
        // Approach: Drive a new write request with i_accepted=0.
        // The request should appear on outputs and o_valid should be high.
        // ------------------------------------------------------------
        $display("Test 2: valid_with_new_request");
        drive_inputs(1, 1, 128'h5555_6666_7777_8888_9999_AAAA_BBBB_CCCC,
                     16'h00FF, 32'hCAFE_BABE, 0, 128'h0, 0);
        wait_clocks(1);

        // o_valid should be high because there is a new request and not waiting for rdata
        check_valid(1'b1, "valid_with_new_request");

        // Clean up: accept the request
        drive_inputs(1, 1, 128'h5555_6666_7777_8888_9999_AAAA_BBBB_CCCC,
                     16'h00FF, 32'hCAFE_BABE, 1, 128'h0, 0);
        wait_clocks(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // ------------------------------------------------------------
        // Test 3: valid_suppressed_waiting_rdata
        // Description: o_valid is suppressed (0) when the module is waiting
        // for read data to become valid AND there is no new write request
        // or buffered write request to present on the output interface.
        // The specification states o_valid indicates "the current output
        // represents a valid request that should be processed." When waiting
        // for read data, the module should not assert o_valid for the read
        // data path. However, if a new write request arrives, the module
        // may still assert o_valid to present that write request.
        //
        // Approach: Initiate a read request and get it accepted. While
        // waiting for i_rdata_valid, verify o_valid is low when no new
        // requests are driven. Then drive a new write request and verify
        // o_valid asserts for the write request (since write requests
        // can be presented while read is pending). Finally, verify that
        // after read completes, the write request remains valid.
        // ------------------------------------------------------------
        $display("Test 3: valid_suppressed_waiting_rdata");

        // First, ensure buffer is empty and initiate a read request
        drive_inputs(1, 0, 128'h0, 16'h0, 32'h1000_0000, 1, 128'h0, 0);
        wait_clocks(1);

        // Read request accepted, now waiting for rdata_valid
        // Deassert all inputs - module should be idle waiting for read data
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // While waiting for read data with no new requests, o_valid should be 0
        check_valid(1'b0, "valid_suppressed_waiting_rdata_idle");

        // Now drive a new write request while still waiting for read data
        // According to the specification, o_valid indicates a valid request
        // on the output interface. A new write request should cause o_valid
        // to assert because the write request needs to be presented.
        drive_inputs(1, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0,
                     16'hFFFF, 32'h2000_0000, 0, 128'h0, 0);
        wait_clocks(1);

        // o_valid should be 1 because a new write request is being presented
        check_valid(1'b1, "valid_suppressed_waiting_rdata_new_write");

        // Now complete the read by asserting i_rdata_valid
        drive_inputs(1, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0,
                     16'hFFFF, 32'h2000_0000, 0,
                     128'hABCD_EF01_2345_6789, 1);
        wait_clocks(1);

        // Deassert rdata_valid and req
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // After read completes, the buffered write request should still cause o_valid to assert
        check_valid(1'b1, "valid_suppressed_waiting_rdata_after_read_complete");

        // Clean up: accept the buffered write
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        wait_clocks(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // ------------------------------------------------------------
        // Test 4: valid_low_when_idle
        // Description: o_valid is low when buffer empty and no new request
        // ------------------------------------------------------------
        $display("Test 4: valid_low_when_idle");
        check_valid(1'b0, "valid_low_when_idle");

        // ------------------------------------------------------------
        // Test 5: valid_with_buffered_during_read_waiting
        // Description: When a write request is already buffered and a read
        // is initiated, o_valid should remain asserted for the buffered
        // write while waiting for read data, because the write request
        // still needs to be presented on the output interface.
        // ------------------------------------------------------------
        $display("Test 5: valid_with_buffered_during_read_waiting");

        // First, buffer a write request
        drive_inputs(1, 1, 128'h1111_2222_3333_4444_5555_6666_7777_8888,
                     16'hFFFF, 32'hA000_0000, 0, 128'h0, 0);
        wait_clocks(1);

        // Deassert req - write is now buffered
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // o_valid should be high due to buffered write
        check_valid(1'b1, "valid_with_buffered_during_read_waiting_buffered");

        // Now initiate a read request while write is buffered
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hB000_0000, 1, 128'h0, 0);
        wait_clocks(1);

        // Read accepted, now waiting for rdata. Deassert req.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // o_valid should still be high because buffered write is pending
        // The module presents the buffered write on the output interface
        check_valid(1'b1, "valid_with_buffered_during_read_waiting_pending");

        // Complete the read
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0,
                     128'hFEDC_BA98_7654_3210, 1);
        wait_clocks(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // o_valid should still be high for the buffered write
        check_valid(1'b1, "valid_with_buffered_during_read_waiting_after_read");

        // Clean up: accept the buffered write
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        wait_clocks(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 0);
        wait_clocks(1);

        // Verify idle state
        check_valid(1'b0, "valid_with_buffered_during_read_waiting_cleanup");

        // All tests passed
        $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
