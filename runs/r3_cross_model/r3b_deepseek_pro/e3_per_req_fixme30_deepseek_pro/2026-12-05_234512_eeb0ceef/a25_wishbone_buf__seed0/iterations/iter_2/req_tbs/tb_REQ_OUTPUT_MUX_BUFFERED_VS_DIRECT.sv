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

    // Task to drain the buffer completely through legal handshakes
    task automatic drain_buffer();
        // Keep accepting while the DUT indicates a valid output
        while (o_valid) begin
            @(negedge i_clk);
            i_accepted <= 1'b1;
            @(negedge i_clk);
            i_accepted <= 1'b0;
        end
    endtask

    // Task to reset the DUT to a known empty state
    task automatic reset_dut();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        // Wait a few cycles for internal state to settle
        repeat(5) @(posedge i_clk);
        // Drain any remaining buffered entries
        drain_buffer();
        // Ensure all inputs are deasserted after draining
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(posedge i_clk);
    endtask

    // Task to push a write request without accepting it (fill buffer)
    task automatic push_write_request(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, indicating request is visible
        while (!o_valid) @(negedge i_clk);
        // Deassert request, but do NOT assert i_accepted
        i_req   <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to accept the current output (pop from buffer)
    task automatic accept_output();
        @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to drive a write request and accept it immediately (direct path)
    task automatic drive_and_accept_write(
        input [31:0]  addr,
        input [127:0] wdata,
        input [15:0]  be
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, then accept
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to drive a read request and accept it immediately
    task automatic drive_and_accept_read(
        input [31:0] addr
    );
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
        // Wait for o_valid to be asserted, then accept
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_accepted <= 1'b0;
        @(negedge i_clk);
    endtask

    // Checker for output_from_buffer scenario
    task automatic check_output_from_buffer();
        logic [31:0]  addr1, addr2;
        logic [127:0] wdata1, wdata2;
        logic [15:0]  be1, be2;

        $display("Test: output_from_buffer");
        reset_dut();

        // First write request - push without accepting
        addr1  = 32'hA000_0000;
        wdata1 = 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0;
        be1    = 16'h00FF;
        push_write_request(addr1, wdata1, be1);

        // Second write request - push without accepting (should be buffered)
        addr2  = 32'hB000_0000;
        wdata2 = 128'hF00D_FACE_FEED_F00D_0F0F_0F0F_0F0F_0F0F;
        be2    = 16'hFF00;
        push_write_request(addr2, wdata2, be2);

        // Now the buffer should have two entries.
        // The read pointer should point to the first request (addr1).
        @(negedge i_clk);
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_write expected 1, got %b", o_write);
        end
        if (o_addr !== addr1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_addr expected 0x%h, got 0x%h", addr1, o_addr);
        end
        if (o_wdata !== wdata1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_wdata expected 0x%h, got 0x%h", wdata1, o_wdata);
        end
        if (o_be !== be1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_be expected 0x%h, got 0x%h", be1, o_be);
        end

        // Pop the first request by asserting i_accepted
        accept_output();

        // Now the second request should be at the output
        @(negedge i_clk);
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_write expected 1, got %b", o_write);
        end
        if (o_addr !== addr2) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_addr expected 0x%h, got 0x%h", addr2, o_addr);
        end
        if (o_wdata !== wdata2) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_wdata expected 0x%h, got 0x%h", wdata2, o_wdata);
        end
        if (o_be !== be2) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: after pop, o_be expected 0x%h, got 0x%h", be2, o_be);
        end

        // Pop the second request to drain the buffer
        accept_output();

        $display("  output_from_buffer PASSED");
    endtask

    // Checker for output_direct_write scenario
    task automatic check_output_direct_write();
        logic [31:0]  addr;
        logic [127:0] wdata;
        logic [15:0]  be;

        $display("Test: output_direct_write");
        reset_dut();

        // Drive a single write request (buffer should be empty)
        addr  = 32'hC000_0000;
        wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        be    = 16'h1234;
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b1;
        i_addr  <= addr;
        i_wdata <= wdata;
        i_be    <= be;
        i_accepted <= 1'b0;
        @(negedge i_clk);

        // At this point, buffer is empty, outputs should directly reflect inputs
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_write expected 1, got %b", o_write);
        end
        if (o_addr !== addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_addr expected 0x%h, got 0x%h", addr, o_addr);
        end
        if (o_wdata !== wdata) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_wdata expected 0x%h, got 0x%h", wdata, o_wdata);
        end
        if (o_be !== be) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_be expected 0x%h, got 0x%h", be, o_be);
        end

        // Accept the request
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);

        // Drain any remaining buffered entries to ensure clean state for next test
        drain_buffer();

        $display("  output_direct_write PASSED");
    endtask

    // Checker for output_direct_read scenario
    task automatic check_output_direct_read();
        logic [31:0] addr;

        $display("Test: output_direct_read");
        reset_dut();

        // Drive a single read request (buffer should be empty)
        addr = 32'hD000_0000;
        @(negedge i_clk);
        i_req   <= 1'b1;
        i_write <= 1'b0;
        i_addr  <= addr;
        i_be    <= 16'h0;
        i_accepted <= 1'b0;
        @(negedge i_clk);

        // At this point, buffer is empty, outputs should directly reflect inputs
        // For read requests, o_write should be 0, o_addr should be addr, o_be should be all ones
        if (o_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_write expected 0, got %b", o_write);
        end
        if (o_addr !== addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_addr expected 0x%h, got 0x%h", addr, o_addr);
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_be expected 0xFFFF, got 0x%h", o_be);
        end

        // Accept the request
        while (!o_valid) @(negedge i_clk);
        i_accepted <= 1'b1;
        @(negedge i_clk);
        i_accepted <= 1'b0;
        i_req <= 1'b0;
        i_write <= 1'b0;
        @(negedge i_clk);

        $display("  output_direct_read PASSED");
    endtask

    // Main test sequence
    initial begin
        i_clk = 1'b0;
        i_req = 1'b0;
        i_write = 1'b0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 1'b0;
        i_rdata = 128'h0;
        i_rdata_valid = 1'b0;

        // Wait for reset-like state
        repeat(5) @(posedge i_clk);

        // Run all tests
        check_output_from_buffer();
        check_output_direct_write();
        check_output_direct_read();

        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        $finish;
    end

endmodule
