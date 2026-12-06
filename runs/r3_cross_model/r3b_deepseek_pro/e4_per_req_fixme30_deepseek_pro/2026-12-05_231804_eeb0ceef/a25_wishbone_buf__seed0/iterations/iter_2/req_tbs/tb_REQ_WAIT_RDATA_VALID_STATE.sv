module tb_REQ_WAIT_RDATA_VALID_STATE;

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

    // Task to apply reset sequence
    task automatic apply_reset();
        i_req         <= 0;
        i_write       <= 0;
        i_wdata       <= 128'h0;
        i_be          <= 16'h0;
        i_addr        <= 32'h0;
        i_accepted    <= 0;
        i_rdata       <= 128'h0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        @(posedge i_clk);
    endtask

    // Task to drive a read request
    task automatic drive_read_request(input [31:0] addr);
        i_req   <= 1;
        i_write <= 0;
        i_addr  <= addr;
        i_be    <= 16'hFFFF;
        i_wdata <= 128'h0;
    endtask

    // Task to drive a write request
    task automatic drive_write_request(input [31:0] addr, input [127:0] wdata, input [15:0] be);
        i_req   <= 1;
        i_write <= 1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
    endtask

    // Task to clear request inputs
    task automatic clear_request();
        i_req   <= 0;
        i_write <= 0;
        i_addr  <= 32'h0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Task to wait for o_ack to assert with timeout
    task automatic wait_for_ack(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (o_ack !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge i_clk);
            cnt = cnt + 1;
        end
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Timeout waiting for o_ack after %0d cycles", timeout_cycles);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        i_clk = 0;

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: wait_rdata_set
        // Description: Verify that the wait_rdata_valid flag is set when a valid read request
        // is accepted by the bus, indicating the module is waiting for read data to return.
        // The flag being set means the DUT is busy and will not accept new requests (o_valid low).
        // =============================================
        $display("Starting Test 1: wait_rdata_set");

        // Drive a read request
        drive_read_request(32'hA000_0000);
        @(posedge i_clk);

        // The DUT should present o_valid high for this read request
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_valid to be high after read request");
        end

        // Accept the request by asserting i_accepted
        i_accepted <= 1;
        @(posedge i_clk);

        // After acceptance, the DUT should set the internal wait_rdata_valid_r flag.
        // We infer this by checking that the DUT does not accept new requests:
        // o_valid should be low if a new request is made.
        // Clear request and accepted
        clear_request();
        i_accepted <= 0;

        // Now attempt to drive another request (a write) and verify it is not accepted
        // because the DUT is busy waiting for read data.
        drive_write_request(32'hB000_0000, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hFFFF);
        @(posedge i_clk);

        // o_valid should be low because the DUT is waiting for read data
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 1: Expected o_valid to be low while waiting for read data");
        end

        clear_request();
        $display("Test 1 PASSED: wait_rdata_set verified");

        // =============================================
        // Test 2: wait_rdata_clear
        // Description: Verify that the wait_rdata_valid flag is cleared when read data
        // becomes valid, allowing subsequent requests to proceed.
        // =============================================
        $display("Starting Test 2: wait_rdata_clear");

        // The DUT is still waiting for read data from Test 1.
        // Provide valid read data
        i_rdata       <= 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_rdata_valid <= 1;
        @(posedge i_clk);

        // After data valid, o_ack should be asserted
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_ack to be high when read data is valid");
        end

        // o_rdata should match i_rdata
        if (o_rdata !== i_rdata) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: o_rdata mismatch");
        end

        // Clear data valid
        i_rdata_valid <= 0;
        @(posedge i_clk);

        // Now the wait_rdata_valid flag should be cleared.
        // Attempt a new write request and verify it is accepted.
        drive_write_request(32'hC000_0000, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF);
        @(posedge i_clk);

        // o_valid should be high, indicating the new request is being processed
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 2: Expected o_valid to be high for new request after read data received");
        end

        // Accept the write request
        i_accepted <= 1;
        @(posedge i_clk);

        // Wait for o_ack to assert (write may be buffered, ack may be delayed)
        wait_for_ack(10);

        clear_request();
        i_accepted <= 0;
        @(posedge i_clk);

        $display("Test 2 PASSED: wait_rdata_clear verified");

        // =============================================
        // Test 3: Multiple sequential read requests
        // Verify that wait_rdata_valid flag is set and cleared correctly for each.
        // =============================================
        $display("Starting Test 3: Multiple sequential read requests");

        // First read
        drive_read_request(32'hD000_0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_valid high for first read");
        end
        i_accepted <= 1;
        @(posedge i_clk);
        clear_request();
        i_accepted <= 0;

        // Verify blocked while waiting
        drive_write_request(32'hE000_0000, 128'h0, 16'h0);
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_valid low while waiting for first read data");
        end
        clear_request();

        // Provide read data
        i_rdata       <= 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_ack after first read data");
        end
        i_rdata_valid <= 0;
        @(posedge i_clk);

        // Second read immediately after
        drive_read_request(32'hF000_0000);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_valid high for second read");
        end
        i_accepted <= 1;
        @(posedge i_clk);
        clear_request();
        i_accepted <= 0;

        // Verify blocked again
        drive_write_request(32'h0000_1000, 128'h0, 16'h0);
        @(posedge i_clk);
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_valid low while waiting for second read data");
        end
        clear_request();

        // Provide second read data
        i_rdata       <= 128'h2222_3333_4444_5555_6666_7777_8888_9999;
        i_rdata_valid <= 1;
        @(posedge i_clk);
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 3: Expected o_ack after second read data");
        end
        i_rdata_valid <= 0;
        @(posedge i_clk);

        $display("Test 3 PASSED: Multiple sequential read requests verified");

        // =============================================
        // Test 4: Read request with immediate data valid (same cycle acceptance and data)
        // =============================================
        $display("Starting Test 4: Read request with immediate data valid");

        drive_read_request(32'h0000_2000);
        i_rdata       <= 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        i_rdata_valid <= 1;
        @(posedge i_clk);

        // o_valid should be high
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 4: Expected o_valid high");
        end

        // Accept
        i_accepted <= 1;
        @(posedge i_clk);

        // o_ack should be asserted because data is valid
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 4: Expected o_ack high when data valid and accepted");
        end

        clear_request();
        i_accepted    <= 0;
        i_rdata_valid <= 0;
        @(posedge i_clk);

        // After this, the DUT should be free to accept new requests
        drive_write_request(32'h0000_3000, 128'h1, 16'h1);
        @(posedge i_clk);
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Test 4: Expected o_valid high for new request after immediate read data");
        end

        // Accept the write and wait for ack
        i_accepted <= 1;
        @(posedge i_clk);
        wait_for_ack(10);

        clear_request();
        i_accepted <= 0;
        @(posedge i_clk);

        $display("Test 4 PASSED: Read request with immediate data valid verified");

        // All tests passed
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        $finish;
    end

endmodule
