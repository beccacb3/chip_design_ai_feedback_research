`timescale 1ns/1ps

module tb_REQ_WRITE_REQUEST_BUFFERING;
    // DUT signals
    logic i_clk = 0;
    logic i_req = 0;
    logic i_write = 0;
    logic [127:0] i_wdata = 0;
    logic [15:0] i_be = 0;
    logic [31:0] i_addr = 0;
    logic [127:0] o_rdata;
    logic o_ack;
    logic o_valid;
    logic i_accepted = 0;
    logic o_write;
    logic [127:0] o_wdata;
    logic [15:0] o_be;
    logic [31:0] o_addr;
    logic [127:0] i_rdata = 0;
    logic i_rdata_valid = 0;

    // DUT instantiation
    a25_wishbone_buf dut (
        .i_clk(i_clk),
        .i_req(i_req),
        .i_write(i_write),
        .i_wdata(i_wdata),
        .i_be(i_be),
        .i_addr(i_addr),
        .o_rdata(o_rdata),
        .o_ack(o_ack),
        .o_valid(o_valid),
        .i_accepted(i_accepted),
        .o_write(o_write),
        .o_wdata(o_wdata),
        .o_be(o_be),
        .o_addr(o_addr),
        .i_rdata(i_rdata),
        .i_rdata_valid(i_rdata_valid)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task to apply a request and hold it until accepted
    task apply_request(input logic write, input logic [127:0] wdata, 
                       input logic [15:0] be, input logic [31:0] addr);
        begin
            i_req = 1;
            i_write = write;
            i_wdata = wdata;
            i_be = be;
            i_addr = addr;
            // Wait for the request to be accepted (o_ack or i_accepted)
            @(posedge i_clk);
            #1;
            // Keep request asserted until accepted
            while (!o_ack && !i_accepted) begin
                @(posedge i_clk);
                #1;
            end
            i_req = 0;
            i_write = 0;
            i_wdata = 0;
            i_be = 0;
            i_addr = 0;
        end
    endtask

    // Task to assert i_accepted for one clock cycle
    task accept_transaction();
        begin
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_accepted = 0;
        end
    endtask

    // Task to check output fields
    task check_outputs(input logic [127:0] exp_wdata, input logic [15:0] exp_be,
                       input logic [31:0] exp_addr, input logic exp_write);
        begin
            if (o_wdata !== exp_wdata) 
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch");
            if (o_be !== exp_be) 
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch");
            if (o_addr !== exp_addr) 
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch");
            if (o_write !== exp_write) 
                $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write mismatch");
        end
    endtask

    // Test control
    initial begin
        // Test 1: write_request_with_buffer_space
        $display("Test: write_request_with_buffer_space");
        apply_request(1, 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 
                      16'hFFFF, 32'h0000_1000);
        // Assert i_accepted to complete the transaction
        accept_transaction();
        // Check acknowledgment and outputs
        if (o_ack !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not asserted for write request with buffer space");
        if (o_valid !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for write request with buffer space");
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 
                      16'hFFFF, 32'h0000_1000, 1'b1);
        // Drain the transaction
        accept_transaction();

        // Test 2: write_request_buffer_one_slot
        $display("Test: write_request_buffer_one_slot");
        // First request - should be accepted directly
        apply_request(1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 
                      16'h00FF, 32'h0000_2000);
        accept_transaction();
        if (o_ack !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write not acknowledged");
        accept_transaction(); // Drain

        // Second request - should be buffered (no ack yet)
        apply_request(1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 
                      16'hFF00, 32'h0000_3000);
        if (o_ack !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should not be acknowledged (buffered)");
        if (o_valid !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for buffered write");
        check_outputs(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 
                      16'hFF00, 32'h0000_3000, 1'b1);
        // Drain the buffered write
        accept_transaction();
        accept_transaction();

        // Test 3: write_request_buffer_full
        $display("Test: write_request_buffer_full");
        // Fill buffer with two requests
        apply_request(1, 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 
                      16'h0F0F, 32'h0000_4000);
        accept_transaction();
        if (o_ack !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write to fill buffer not acknowledged");
        accept_transaction(); // Drain

        apply_request(1, 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 
                      16'hF0F0, 32'h0000_5000);
        if (o_ack !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered");
        accept_transaction(); // Drain first buffered

        // Third request - buffer should be full
        apply_request(1, 128'h0101_0202_0303_0404_0505_0606_0707_0808, 
                      16'h00FF, 32'h0000_6000);
        if (o_ack !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third write should not be acknowledged (buffer full)");
        if (o_valid !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid should be 0 when buffer is full");
        // Drain all buffered writes
        accept_transaction();
        accept_transaction();
        accept_transaction();

        // Test 4: buffered_read_request
        $display("Test: buffered_read_request");
        // Send a read request
        apply_request(0, 128'h0, 16'h0, 32'h0000_7000);
        accept_transaction();
        if (o_ack !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not acknowledged");
        if (o_write !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write should be 0 for read");
        if (o_addr !== 32'h0000_7000) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read address mismatch");
        // Complete the read
        i_rdata_valid = 1;
        i_rdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
        i_rdata = 0;
        accept_transaction();

        // Test 5: buffered_write_request
        $display("Test: buffered_write_request");
        // Send a write request that will be buffered
        apply_request(1, 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 
                      16'hFFFF, 32'h0000_8000);
        accept_transaction();
        if (o_ack !== 1'b1) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged");
        accept_transaction(); // Drain

        // Send another write that will be buffered
        apply_request(1, 128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0, 
                      16'h0F0F, 32'h0000_9000);
        if (o_ack !== 1'b0) 
            $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered");
        // Drain and verify buffered data
        accept_transaction();
        check_outputs(128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0, 
                      16'h0F0F, 32'h0000_9000, 1'b1);
        accept_transaction();

        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        $finish;
    end

endmodule
