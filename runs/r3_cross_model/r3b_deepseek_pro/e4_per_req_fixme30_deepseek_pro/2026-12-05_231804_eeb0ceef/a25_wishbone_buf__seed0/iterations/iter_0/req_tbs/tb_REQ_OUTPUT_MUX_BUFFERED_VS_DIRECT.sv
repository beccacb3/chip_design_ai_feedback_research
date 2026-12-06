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

    // Task to reset the DUT (via legal operations)
    task automatic reset_dut();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        // Wait a few cycles to ensure any internal state settles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request and wait for acceptance
    task automatic drive_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        @(posedge i_clk);
        // Wait until the request is accepted (i_accepted goes high)
        while (!i_accepted) begin
            @(posedge i_clk);
        end
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to drive a read request and wait for acceptance
    task automatic drive_read_request(
        input [31:0] addr
    );
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0; // Not used for reads, but drive to known value
        @(posedge i_clk);
        while (!i_accepted) begin
            @(posedge i_clk);
        end
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to provide read data response
    task automatic provide_read_data(
        input [127:0] rdata
    );
        i_rdata <= rdata;
        i_rdata_valid <= 1'b1;
        @(posedge i_clk);
        i_rdata_valid <= 1'b0;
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
        // Initialize all inputs
        i_clk   = 1'b0;
        i_req   = 1'b0;
        i_write = 1'b0;
        i_wdata = 128'h0;
        i_be    = 16'h0;
        i_addr  = 32'h0;
        i_accepted = 1'b0;
        i_rdata = 128'h0;
        i_rdata_valid = 1'b0;

        // Reset the DUT
        reset_dut();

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

            // Accept the request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);
        end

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

        // ============================================================
        // Test 3: output_from_buffer
        // Fill the buffer with two write requests, then verify
        // that outputs reflect the buffered request at the read pointer.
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

            // First, we need to fill the buffer. To do that, we must
            // issue write requests without accepting them (i_accepted=0).
            // The DUT will buffer them.

            // Issue first write request (not accepted)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr1;
            i_wdata <= wdata1;
            i_be    <= be1;
            @(posedge i_clk);
            // Keep i_accepted low so it gets buffered
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Issue second write request (not accepted)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr2;
            i_wdata <= wdata2;
            i_be    <= be2;
            @(posedge i_clk);
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // Now the buffer should have two entries.
            // The outputs should reflect the first buffered request (addr1, wdata1, be1)
            // because the read pointer points to the oldest entry.
            check_outputs("output_from_buffer_entry1", 1'b1, wdata1, be1, addr1, 1'b1);

            // Accept the first buffered request (pop it)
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

            // Buffer should now be empty. Verify that a new direct request works.
            // This also serves as a check that after emptying the buffer,
            // direct mode resumes correctly.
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
        end

        // ============================================================
        // Test 4: output_from_buffer with read request after buffer fill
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

            // Clean up: accept the read request (it will be handled, but we don't care about data)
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

        // ============================================================
        // Test 5: Corner case - buffer transitions from empty to non-empty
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

            // Buffer empty again, do a direct read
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
