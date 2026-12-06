module tb_REQ_BUFFER_POP_FORWARDING;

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

    // Expected buffer model
    logic [127:0] expected_wdata [0:1];
    logic [15:0]  expected_be    [0:1];
    logic [31:0]  expected_addr  [0:1];
    logic         expected_write [0:1];
    logic [1:0]   expected_used;
    logic         expected_rp;
    logic         expected_wp;

    // Timeout counter for wait loops
    integer timeout;

    // Task to reset DUT and testbench state
    task automatic reset_all;
        i_clk   = 0;
        i_req   = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be    = 16'h0;
        i_addr  = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;

        expected_used = 2'b00;
        expected_rp   = 1'b0;
        expected_wp   = 1'b0;
        expected_wdata[0] = 128'h0;
        expected_wdata[1] = 128'h0;
        expected_be[0]    = 16'h0;
        expected_be[1]    = 16'h0;
        expected_addr[0]  = 32'h0;
        expected_addr[1]  = 32'h0;
        expected_write[0] = 1'b0;
        expected_write[1] = 1'b0;

        // Apply reset sequence: drive inputs low for several cycles
        repeat(5) @(posedge i_clk);
    endtask

    // Task to check DUT outputs against expected buffer state
    task automatic check_outputs;
        if (expected_used == 2'b00) begin
            // Buffer empty: o_valid should be 0
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer empty but o_valid is %b, expected 0", o_valid);
            end
        end else begin
            // Buffer non-empty: o_valid should be 1
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Buffer non-empty but o_valid is %b, expected 1", o_valid);
            end
            // Check output data matches expected buffer entry at read pointer
            if (o_wdata !== expected_wdata[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch: got %h, expected %h",
                       o_wdata, expected_wdata[expected_rp]);
            end
            if (o_be !== expected_be[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch: got %h, expected %h",
                       o_be, expected_be[expected_rp]);
            end
            if (o_addr !== expected_addr[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch: got %h, expected %h",
                       o_addr, expected_addr[expected_rp]);
            end
            if (o_write !== expected_write[expected_rp]) begin
                $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write mismatch: got %b, expected %b",
                       o_write, expected_write[expected_rp]);
            end
        end
    endtask

    // Task to drive a write request and wait for it to be accepted/buffered
    // Returns when o_ack is asserted or after a timeout
    task automatic drive_write_request(
        input [127:0] wdata,
        input [15:0]  be,
        input [31:0]  addr
    );
        // Drive the write request
        i_req   <= 1;
        i_write <= 1;
        i_wdata <= wdata;
        i_be    <= be;
        i_addr  <= addr;
        i_accepted <= 0;
        i_rdata_valid <= 0;

        // Wait for o_ack with timeout
        timeout = 0;
        while (!o_ack && timeout < 100) begin
            @(posedge i_clk);
            timeout = timeout + 1;
        end

        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Timeout waiting for o_ack during write request");
        end

        // Update expected buffer model
        expected_wdata[expected_wp] = wdata;
        expected_be[expected_wp]    = be;
        expected_addr[expected_wp]  = addr;
        expected_write[expected_wp] = 1'b1;
        expected_wp   = ~expected_wp;
        expected_used = expected_used + 2'b01;

        // Deassert request
        i_req   <= 0;
        i_write <= 0;
        @(posedge i_clk);
    endtask

    // Task to pop a buffered request by asserting i_accepted
    task automatic pop_buffered_request;
        // Pre-condition: buffer non-empty, o_valid high
        if (expected_used == 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Attempted pop on empty buffer");
        end

        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid not high before pop, got %b", o_valid);
        end

        // Assert i_accepted to pop the current buffered request
        i_accepted <= 1;
        @(posedge i_clk);

        // Update expected state: pop the entry
        expected_rp   = ~expected_rp;
        expected_used = expected_used - 2'b01;

        // Deassert i_accepted
        i_accepted <= 0;
        @(posedge i_clk);

        // Verify outputs after pop
        check_outputs;
    endtask

    // Test: pop_buffered_request
    task automatic test_pop_buffered_request;
        $display("Running test_pop_buffered_request...");

        // Buffer one write request
        drive_write_request(128'hAAAA_BBBB_CCCC_DDDD_1111_2222_3333_4444,
                            16'hFF,
                            32'h1000_0000);

        // Verify buffer state: used=1, valid output
        if (expected_used !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After first write, expected_used=%b, expected 01", expected_used);
        end
        check_outputs;

        // Pop the buffered request
        pop_buffered_request;

        // Verify buffer is now empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After pop, expected_used=%b, expected 0", expected_used);
        end
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After pop, o_valid should be 0, got %b", o_valid);
        end

        $display("test_pop_buffered_request PASSED");
    endtask

    // Test: pop_with_multiple_buffered
    task automatic test_pop_with_multiple_buffered;
        $display("Running test_pop_with_multiple_buffered...");

        // Buffer two write requests
        drive_write_request(128'hDEAD_BEEF_CAFE_BABE_0000_0000_0000_0001,
                            16'hAA,
                            32'h2000_0000);

        drive_write_request(128'hFEED_FACE_DEAD_C0DE_0000_0000_0000_0002,
                            16'h55,
                            32'h3000_0000);

        // Verify buffer full: used=2
        if (expected_used !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After two writes, expected_used=%b, expected 2", expected_used);
        end
        check_outputs;

        // Pop first request
        pop_buffered_request;

        // Verify used=1, output now shows second request
        if (expected_used !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After first pop, expected_used=%b, expected 1", expected_used);
        end
        check_outputs;

        // Pop second request
        pop_buffered_request;

        // Verify buffer empty
        if (expected_used !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After second pop, expected_used=%b, expected 0", expected_used);
        end
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] After second pop, o_valid should be 0, got %b", o_valid);
        end

        $display("test_pop_with_multiple_buffered PASSED");
    endtask

    // Main test sequence
    initial begin
        reset_all;

        test_pop_buffered_request;
        test_pop_with_multiple_buffered;

        $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
        $finish;
    end

endmodule
