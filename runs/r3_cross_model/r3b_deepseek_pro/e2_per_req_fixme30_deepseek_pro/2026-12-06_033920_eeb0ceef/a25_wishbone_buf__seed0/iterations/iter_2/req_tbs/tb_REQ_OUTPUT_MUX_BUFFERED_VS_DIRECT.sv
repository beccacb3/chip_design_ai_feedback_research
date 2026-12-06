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

    // Task to reset the DUT by cycling with no requests and draining buffer
    task automatic reset_dut();
        i_req   <= 1'b0;
        i_write <= 1'b0;
        i_wdata <= 128'h0;
        i_be    <= 16'h0;
        i_addr  <= 32'h0;
        i_accepted <= 1'b0;
        i_rdata <= 128'h0;
        i_rdata_valid <= 1'b0;
        // Drain any buffered entries by accepting until o_valid is low
        repeat(10) begin
            @(posedge i_clk);
            if (o_valid) begin
                i_accepted <= 1'b1;
                @(posedge i_clk);
                i_accepted <= 1'b0;
            end
        end
        // Wait a few more cycles to ensure internal state clears
        repeat(5) @(posedge i_clk);
    endtask

    // Task to drive a write request and wait for acceptance (push into buffer)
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
        i_accepted <= 1'b0;
        @(posedge i_clk);
        // Wait until accepted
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
        i_be    <= 16'h0; // Not used for reads
        i_accepted <= 1'b0;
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
        i_rdata <= 128'h0;
    endtask

    // Task to accept a pending output request (pop from buffer)
    task automatic accept_output();
        i_accepted <= 1'b1;
        @(posedge i_clk);
        i_accepted <= 1'b0;
    endtask

    // Helper to check output signals against expected values
    task automatic check_outputs(
        input string scenario,
        input logic                       exp_valid,
        input logic                       exp_write,
        input logic [31:0]                exp_addr,
        input logic [127:0]               exp_wdata,
        input logic [15:0]                exp_be
    );
        if (o_valid !== exp_valid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_valid expected %b, got %b",
                   scenario, exp_valid, o_valid);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write expected %b, got %b",
                   scenario, exp_write, o_write);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr expected 0x%h, got 0x%h",
                   scenario, exp_addr, o_addr);
        end
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata expected 0x%h, got 0x%h",
                   scenario, exp_wdata, o_wdata);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be expected 0x%h, got 0x%h",
                   scenario, exp_be, o_be);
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

        // Reset
        reset_dut();

        // =============================================
        // SCENARIO 1: output_direct_write
        // Buffer empty, direct write request.
        // After acceptance, the write is buffered, so o_valid stays high
        // and outputs reflect the buffered write until popped.
        // =============================================
        $display("Running SCENARIO 1: output_direct_write");
        begin
            logic [31:0]  addr;
            logic [127:0] wdata;
            logic [15:0]  be;
            addr  = 32'hA000_0000;
            wdata = 128'hDEAD_BEEF_CAFE_BABE_FACE_FEED_BEEF_CAFE;
            be    = 16'hABCD;

            // Drive write request
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr;
            i_wdata <= wdata;
            i_be    <= be;
            @(posedge i_clk);

            // Check outputs directly reflect input (buffer empty, direct path)
            check_outputs("output_direct_write_before_accept", 1'b1, 1'b1, addr, wdata, be);

            // Accept the request (this pushes the write into the buffer)
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // After acceptance, the buffer now has one entry.
            // o_valid should remain high, outputs from buffer.
            check_outputs("output_direct_write_after_accept", 1'b1, 1'b1, addr, wdata, be);

            // Pop the buffer entry
            accept_output();
            @(posedge i_clk);

            // Buffer should be empty now, o_valid should be 0
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write: o_valid expected 0 after popping buffer, got %b", o_valid);
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 2: output_direct_read
        // Buffer empty, direct read request.
        // For reads, o_be should be all ones (16'hFFFF) when buffer empty.
        // After acceptance, read is handled directly; o_valid deasserts
        // because reads are not buffered (they set busy_reading_r).
        // =============================================
        $display("Running SCENARIO 2: output_direct_read");
        begin
            logic [31:0] addr;
            addr = 32'hB000_0000;

            // Drive read request
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= addr;
            @(posedge i_clk);

            // Check outputs: o_write=0, o_addr=addr, o_be=16'hFFFF
            // o_wdata is don't care for reads, but we check be specifically
            check_outputs("output_direct_read_before_accept", 1'b1, 1'b0, addr, 128'h0, 16'hFFFF);

            // Accept the request
            i_accepted <= 1'b1;
            @(posedge i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedge i_clk);

            // After acceptance, the module is busy reading.
            // o_valid should deassert because read is not buffered.
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_valid expected 0 after acceptance, got %b", o_valid);
            end

            // Provide read data to complete the read transaction
            provide_read_data(128'hF00D_F00D_F00D_F00D_F00D_F00D_F00D_F00D);
            @(posedge i_clk);

            // After read data valid, o_valid should still be 0 (buffer empty)
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read: o_valid expected 0 after read data, got %b", o_valid);
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 3: output_from_buffer
        // Fill buffer with two writes, then pop and check outputs
        // The DUT uses a round-robin buffer. When the second write is accepted,
        // the write pointer advances. The output mux selects from the read pointer.
        // We must explicitly control when the buffer is popped (via i_accepted to output)
        // to verify the mux selects the correct buffered entry.
        // =============================================
        $display("Running SCENARIO 3: output_from_buffer");
        begin
            logic [31:0]  addr1, addr2;
            logic [127:0] wdata1, wdata2;
            logic [15:0]  be1, be2;

            addr1  = 32'hC000_0000;
            wdata1 = 128'h1111_1111_2222_2222_3333_3333_4444_4444;
            be1    = 16'h5555;

            addr2  = 32'hD000_0000;
            wdata2 = 128'hAAAA_AAAA_BBBB_BBBB_CCCC_CCCC_DDDD_DDDD;
            be2    = 16'h9999;

            // First write: should be accepted immediately (buffer empty)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr1;
            i_wdata <= wdata1;
            i_be    <= be1;
            @(posedg i_clk);
            // Accept (push into buffer)
            i_accepted <= 1'b1;
            @(posedg i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedg i_clk);

            // Buffer now has one entry. Outputs should reflect addr1/wdata1/be1.
            check_outputs("output_from_buffer_entry0", 1'b1, 1'b1, addr1, wdata1, be1);

            // Second write: should be buffered (buffer now has 1 entry, capacity 2)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= addr2;
            i_wdata <= wdata2;
            i_be    <= be2;
            @(posedg i_clk);
            // Accept (push into buffer)
            i_accepted <= 1'b1;
            @(posedg i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedg i_clk);

            // Buffer now has two entries.
            // The output should reflect the first buffered entry (addr1, wdata1, be1)
            // because the read pointer still points to entry 0.
            check_outputs("output_from_buffer_still_entry0", 1'b1, 1'b1, addr1, wdata1, be1);

            // Pop the first entry
            accept_output();
            @(posedg i_clk);

            // Now buffer should have one entry (the second one).
            // Outputs should reflect addr2, wdata2, be2
            check_outputs("output_from_buffer_entry1", 1'b1, 1'b1, addr2, wdata2, be2);

            // Pop the second entry
            accept_output();
            @(posedg i_clk);

            // Buffer should be empty now, o_valid should be 0
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer: o_valid expected 0 after emptying buffer, got %b", o_valid);
            end
        end

        reset_dut();

        // =============================================
        // SCENARIO 4: Mixed read/write to verify buffer vs direct mux
        // Write, then read while buffer non-empty, check outputs still from buffer
        // =============================================
        $display("Running SCENARIO 4: Mixed read/write with buffer non-empty");
        begin
            logic [31:0]  waddr;
            logic [127:0] wdata;
            logic [15:0]  wbe;
            logic [31:0]  raddr;

            waddr = 32'hE000_0000;
            wdata = 128'hF0F0_F0F0_0F0F_0F0F_F0F0_F0F0_0F0F_0F0F;
            wbe   = 16'h3C3C;
            raddr = 32'hF000_0000;

            // Write request (will be buffered)
            i_req   <= 1'b1;
            i_write <= 1'b1;
            i_addr  <= waddr;
            i_wdata <= wdata;
            i_be    <= wbe;
            @(posedg i_clk);
            i_accepted <= 1'b1;
            @(posedg i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedg i_clk);

            // Now buffer has one entry. Outputs should be from buffer.
            check_outputs("mixed_buffer_nonempty", 1'b1, 1'b1, waddr, wdata, wbe);

            // Now issue a read request while buffer is non-empty.
            // The output mux should still select from buffer, not the read request.
            i_req   <= 1'b1;
            i_write <= 1'b0;
            i_addr  <= raddr;
            @(posedg i_clk);
            // Check outputs still from buffer
            check_outputs("mixed_read_during_buffer_nonempty", 1'b1, 1'b1, waddr, wdata, wbe);

            // Accept the read request.
            // The read is handled directly, but output mux should remain on buffer
            // because buffer is still non-empty.
            i_accepted <= 1'b1;
            @(posedg i_clk);
            i_accepted <= 1'b0;
            i_req   <= 1'b0;
            i_write <= 1'b0;
            @(posedg i_clk);

            // Still buffer non-empty, outputs should still be from buffer
            check_outputs("mixed_after_read_accept", 1'b1, 1'b1, waddr, wdata, wbe);

            // Provide read data to complete the read
            provide_read_data(128'hCAFE_CAFE_CAFE_CAFE_CAFE_CAFE_CAFE_CAFE);
            @(posedg i_clk);

            // Buffer still non-empty, outputs still from buffer
            check_outputs("mixed_after_read_data", 1'b1, 1'b1, waddr, wdata, wbe);

            // Now pop the buffer entry
            accept_output();
            @(posedg i_clk);

            // Buffer empty now
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] mixed: o_valid expected 0 after buffer empty, got %b", o_valid);
            end
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        $finish;
    end

endmodule
