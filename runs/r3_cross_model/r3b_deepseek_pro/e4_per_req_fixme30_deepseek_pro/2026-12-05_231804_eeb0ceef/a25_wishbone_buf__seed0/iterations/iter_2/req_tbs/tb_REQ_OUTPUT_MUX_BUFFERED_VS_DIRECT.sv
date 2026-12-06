module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;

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

    // Task to initialize all inputs to known state
    task automatic init_inputs();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
    endtask

    // Task to drain the buffer completely by accepting until o_valid goes low
    // when no request is active. This ensures the buffer is empty.
    task automatic drain_buffer();
        // Deassert all request inputs
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        @(posedge i_clk);

        // While the DUT indicates a valid output (buffer non-empty),
        // assert i_accepted to pop entries from the buffer.
        while (o_valid) begin
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);
        end

        // Extra cycle to ensure stability
        @(posedge i_clk);
    endtask

    // Task to check output signals against expected values
    task automatic check_outputs(
        input string scenario,
        input logic                       exp_write,
        input logic [127:0]               exp_wdata,
        input logic [15:0]                exp_be,
        input logic [31:0]                exp_addr,
        input logic                       exp_valid
    );
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected %b, got %b",
                   scenario, exp_write, o_write);
        end
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata mismatch. Expected 0x%h, got 0x%h",
                   scenario, exp_wdata, o_wdata);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected 0x%h, got 0x%h",
                   scenario, exp_be, o_be);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected 0x%h, got 0x%h",
                   scenario, exp_addr, o_addr);
        end
        if (o_valid !== exp_valid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_valid mismatch. Expected %b, got %b",
                   scenario, exp_valid, o_valid);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        i_clk   = 1'b0;
        init_inputs();

        // Wait for reset-like stabilization
        repeat(5) @(posedge i_clk);

        // Ensure buffer is empty before starting tests
        drain_buffer();

        // ============================================================
        // Test 1: output_direct_write
        // When buffer is empty and a write request arrives,
        // outputs should directly reflect the input request.
        // ============================================================
        begin
            logic [31:0]  addr;
            logic [127:0] wdata;
            logic [15:0]  be;

            addr  = 32'hAABBCCDD;
            wdata = 128'hDEADBEEF_CAFEBABE_FEEDFACE_BEEF1234;
            be    = 16'h55AA;

            // Drive a write request
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr;
            i_wdata <= wdata;
            i_be    <= be;
            @(posedge i_clk);

            // At this point, buffer should be empty, so outputs should be direct
            check_outputs("output_direct_write", 1'b1, wdata, be, addr, 1'b1);

            // Accept the request to prevent buffering
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before next test
        drain_buffer();

        // ============================================================
        // Test 2: output_direct_read
        // When buffer is empty and a read request arrives,
        // o_write should be 0, o_be should be all ones (16'hFFFF),
        // and o_addr should reflect the input address.
        // ============================================================
        begin
            logic [31:0] addr;

            addr = 32'h12345678;

            // Drive a read request
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= addr;
            i_be    <= 16'h0; // Input be is don't care for reads, but drive known
            @(posedge i_clk);

            // Buffer empty, so outputs should be direct with o_be = 16'hFFFF
            check_outputs("output_direct_read", 1'b0, 128'h0, 16'hFFFF, addr, 1'b1);

            // Accept the request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before next test
        drain_buffer();

        // ============================================================
        // Test 3: output_from_buffer
        // Fill the buffer with two write requests, then verify
        // that outputs reflect the buffered request at the read pointer.
        // The read pointer points to the oldest entry. After buffering
        // the first entry, outputs should show that entry. After buffering
        // the second entry, outputs should still show the first entry
        // (read pointer unchanged). After accepting (popping) the first
        // entry, outputs should show the second entry.
        // ============================================================
        begin
            logic [31:0]  addr1, addr2;
            logic [127:0] wdata1, wdata2;
            logic [15:0]  be1, be2;

            addr1  = 32'h11111111;
            wdata1 = 128'hAAAAAAAABBBBBBBBCCCCCCCCDDDDDDDD;
            be1    = 16'h000F;

            addr2  = 32'h22222222;
            wdata2 = 128'hEEEEEEEEFFFFFFFF0000000011111111;
            be2    = 16'h00F0;

            // Issue first write request without acceptance to buffer it.
            // Keep i_req asserted for one cycle only.
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr1;
            i_wdata <= wdata1;
            i_be    <= be1;
            @(posedge i_clk);
            // Deassert request. The request should now be buffered.
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Buffer now has one entry. Outputs should reflect the first entry.
            check_outputs("output_from_buffer_entry1", 1'b1, wdata1, be1, addr1, 1'b1);

            // Issue second write request without acceptance to buffer it.
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr2;
            i_wdata <= wdata2;
            i_be    <= be2;
            @(posedge i_clk);
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Buffer now has two entries. Read pointer still points to the
            // oldest entry (first one). Outputs should still reflect entry1.
            check_outputs("output_from_buffer_still_entry1", 1'b1, wdata1, be1, addr1, 1'b1);

            // Accept the first buffered request (pop it). This advances the
            // read pointer to the second entry.
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);

            // Now the buffer should have one entry left (the second one).
            // Outputs should reflect the second buffered request.
            check_outputs("output_from_buffer_entry2", 1'b1, wdata2, be2, addr2, 1'b1);

            // Accept the second buffered request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before next test
        drain_buffer();

        // ============================================================
        // Test 4: output_direct_after_buffer_empty
        // Verify that after emptying the buffer, direct mode resumes correctly.
        // ============================================================
        begin
            logic [31:0]  addr3;
            logic [127:0] wdata3;
            logic [15:0]  be3;

            addr3  = 32'h33333333;
            wdata3 = 128'h55555555666666667777777788888888;
            be3    = 16'h0F00;

            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr3;
            i_wdata <= wdata3;
            i_be    <= be3;
            @(posedge i_clk);

            check_outputs("output_direct_after_buffer_empty", 1'b1, wdata3, be3, addr3, 1'b1);

            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before next test
        drain_buffer();

        // ============================================================
        // Test 5: output_from_buffer with read request after buffer fill
        // Ensure that when buffer is non-empty, a read request does not
        // affect the buffered outputs (outputs still from buffer).
        // ============================================================
        begin
            logic [31:0]  addr_w;
            logic [127:0] wdata_w;
            logic [15:0]  be_w;

            addr_w  = 32'h44444444;
            wdata_w = 128'h99999999AAAAAAAABBBBBBBBCCCCCCCC;
            be_w    = 16'hFF00;

            // Issue a write request without acceptance to fill buffer
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr_w;
            i_wdata <= wdata_w;
            i_be    <= be_w;
            @(posedge i_clk);
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Buffer now has one entry. Outputs should be from buffer.
            check_outputs("output_from_buffer_before_read", 1'b1, wdata_w, be_w, addr_w, 1'b1);

            // Now issue a read request. The buffer is non-empty, so outputs
            // should still reflect the buffered write request, not the read.
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= 32'h55555555;
            i_be    <= 16'h0;
            @(posedge i_clk);

            // Check that outputs still reflect the buffered write
            check_outputs("output_from_buffer_during_read_req", 1'b1, wdata_w, be_w, addr_w, 1'b1);

            // Clean up: accept the read request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Accept the buffered write
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before next test
        drain_buffer();

        // ============================================================
        // Test 6: Corner case - buffer transitions from empty to non-empty
        // and back, verifying output mux switching.
        // ============================================================
        begin
            logic [31:0]  addr;
            logic [127:0] wdata;
            logic [15:0]  be;

            // Start with direct write
            addr  = 32'hAAAA0000;
            wdata = 128'h1111222233334444;
            be    = 16'h0001;

            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr;
            i_wdata <= wdata;
            i_be    <= be;
            @(posedge i_clk);
            check_outputs("corner_direct_write", 1'b1, wdata, be, addr, 1'b1);
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Now buffer a write (no accept)
            addr  = 32'hBBBB0000;
            wdata = 128'h5555666677778888;
            be    = 16'h0002;

            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr;
            i_wdata <= wdata;
            i_be    <= be;
            @(posedge i_clk);
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Buffer non-empty, check outputs
            check_outputs("corner_buffered_write", 1'b1, wdata, be, addr, 1'b1);

            // Accept the buffered write
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            @(posedge i_clk);
        end

        // Drain buffer to ensure empty state before direct read test
        drain_buffer();

        // Buffer empty again, do a direct read
        begin
            logic [31:0] addr;

            addr = 32'hCCCC0000;
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= addr;
            i_be    <= 16'h0;
            @(posedge i_clk);
            check_outputs("corner_direct_read", 1'b0, 128'h0, 16'hFFFF, addr, 1'b1);
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        $finish;
    end

endmodule
