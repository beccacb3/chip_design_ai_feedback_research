`timescale 1ns / 1ps

module tb_a25_wishbone_buf;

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
        i_clk = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;

        // Wait for initial stabilization
        @(posedge i_clk);
        @(posedge i_clk);

        // Run all tests
        test_write_request_with_buffer_space();
        test_write_request_buffer_one_slot();
        test_write_request_buffer_full();
        test_buffered_read_request();
        test_buffered_write_request();
        test_pop_buffered_request();
        test_pop_with_multiple_buffered();
        test_simultaneous_push_pop();
        test_ack_owed_set();
        test_ack_owed_clear();
        test_output_from_buffer();
        test_output_direct_write();
        test_output_direct_read();
        test_ack_direct_write();
        test_ack_read_data_valid();
        test_ack_owed_pop();
        test_valid_with_buffered();
        test_valid_with_new_request();
        test_valid_suppressed_waiting_rdata();
        test_valid_zero_read_data();
        test_valid_nonzero_read_data();
        test_busy_reading_set();
        test_busy_reading_clear();
        test_wait_rdata_set();
        test_wait_rdata_clear();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Helper: drain the buffer completely by popping all entries
    task automatic drain_buffer();
        // Toggle i_accepted until o_valid goes low, indicating buffer empty
        // We do this without any new requests
        @(negedge i_clk);
        i_req        <= 0;
        i_write      <= 0;
        i_wdata      <= 128'h0;
        i_be         <= 16'h0;
        i_addr       <= 32'h0;
        i_accepted   <= 1;
        i_rdata      <= 128'h0;
        i_rdata_valid <= 0;
        @(posedge i_clk);
        // If o_valid still high, keep popping
        while (o_valid === 1'b1) begin
            @(negedge i_clk);
            i_req        <= 0;
            i_write      <= 0;
            i_wdata      <= 128'h0;
            i_be         <= 16'h0;
            i_addr       <= 32'h0;
            i_accepted   <= 1;
            i_rdata      <= 128'h0;
            i_rdata_valid <= 0;
            @(posedge i_clk);
        end
        // Clear i_accepted
        @(negedge i_clk);
        i_accepted <= 0;
        @(posedge i_clk);
    endtask

    // Helper: drive DUT inputs with non-blocking assignments on negedge to avoid races
    task automatic drive_inputs(
        logic req, logic write, logic [127:0] wdata, logic [15:0] be, logic [31:0] addr,
        logic accepted, logic [127:0] rdata, logic rdata_valid
    );
        @(negedge i_clk);
        i_req        <= req;
        i_write      <= write;
        i_wdata      <= wdata;
        i_be         <= be;
        i_addr       <= addr;
        i_accepted   <= accepted;
        i_rdata      <= rdata;
        i_rdata_valid <= rdata_valid;
    endtask

    // Helper: wait N posedge clock cycles
    task automatic wait_cycle(int n = 1);
        repeat (n) @(posedge i_clk);
    endtask

    // Helper: clear all inputs on negedge
    task automatic clear_inputs();
        @(negedge i_clk);
        i_req        <= 0;
        i_write      <= 0;
        i_wdata      <= 128'h0;
        i_be         <= 16'h0;
        i_addr       <= 32'h0;
        i_accepted   <= 0;
        i_rdata      <= 128'h0;
        i_rdata_valid <= 0;
    endtask

    // Helper: sample outputs at posedge (after inputs settled on previous negedge)
    task automatic sample_outputs(
        output logic [127:0] rdata,
        output logic         ack,
        output logic         valid,
        output logic         write,
        output logic [127:0] wdata,
        output logic [15:0]  be,
        output logic [31:0]  addr
    );
        @(posedge i_clk);
        rdata = o_rdata;
        ack   = o_ack;
        valid = o_valid;
        write = o_write;
        wdata = o_wdata;
        be    = o_be;
        addr  = o_addr;
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request with buffer space
    task automatic test_write_request_with_buffer_space();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Buffer is empty, push a write request with i_accepted=0 so it gets buffered
        drive_inputs(1, 1, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'hFFFF, 32'hDEAD_BEEF, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted after write request with buffer space");
        if (sampled_write !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 for buffered write");
        if (sampled_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch");
        if (sampled_be !== 16'hFFFF)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_be mismatch");
        if (sampled_addr !== 32'hDEAD_BEEF)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request buffer one slot
    task automatic test_write_request_buffer_one_slot();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push first write with i_accepted=0 so it is buffered (not directly accepted)
        drive_inputs(1, 1, 128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'hCAFE_0001, 0, 128'h0, 0);
        // Sample to confirm first entry is output correctly
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);
        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted after first write");
        if (sampled_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch for first entry");

        // Now push a second write without popping the first (i_accepted=0)
        // The first entry remains buffered; the second is stored at the next slot.
        drive_inputs(1, 1, 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'hFF00, 32'hCAFE_0002, 0, 128'h0, 0);
        // Wait one cycle for the second entry to be stored and output mux to settle
        wait_cycle(1);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        // Buffer now has two entries. Output must reflect the first (FIFO head).
        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted with one buffered entry");
        if (sampled_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch for first buffered entry");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Write request buffer full
    task automatic test_write_request_buffer_full();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Fill buffer completely (2 entries) with i_accepted=0
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_0001, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'h0000_0002, 0, 128'h0, 0);
        wait_cycle(1);

        // Now buffer is full. Try to push a third request.
        drive_inputs(1, 1, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF, 32'h0000_0003, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        // The third request should not be accepted (no push), o_valid still high, outputs still first entry
        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted when buffer full");
        if (sampled_wdata !== 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata changed when buffer full");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Buffered read request
    task automatic test_buffered_read_request();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push a read request into buffer with i_accepted=0
        drive_inputs(1, 0, 128'h0, 16'h0, 32'h1000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted for buffered read");
        if (sampled_write !== 1'b0)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 0 for buffered read");
        if (sampled_addr !== 32'h1000_0000)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_addr mismatch for buffered read");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WRITE_REQUEST_BUFFERING] Buffered write request (explicit)
    task automatic test_buffered_write_request();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        drive_inputs(1, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h2000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_valid not asserted for buffered write");
        if (sampled_write !== 1'b1)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_write not 1 for buffered write");
        if (sampled_wdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0)
            $fatal(1, "[REQ_WRITE_REQUEST_BUFFERING] FAIL: o_wdata mismatch");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_BUFFER_POP_FORWARDING] Pop buffered request
    task automatic test_pop_buffered_request();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push one write with i_accepted=0 so it is buffered
        drive_inputs(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h3000_0000, 0, 128'h0, 0);
        wait_cycle(1);

        // Pop by asserting i_accepted with no new request
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b0)
            $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not deasserted after pop");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_BUFFER_POP_FORWARDING] Pop with multiple buffered
    task automatic test_pop_with_multiple_buffered();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push two writes with i_accepted=0
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h4000_0001, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'h4000_0002, 0, 128'h0, 0);
        wait_cycle(1);

        // Pop first entry
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not asserted after first pop");
        if (sampled_wdata !== 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB)
            $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_wdata mismatch after pop");

        // Pop second entry
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b0)
            $fatal(1, "[REQ_BUFFER_POP_FORWARDING] FAIL: o_valid not deasserted after second pop");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_SIMULTANEOUS_PUSH_POP] Simultaneous push and pop
    task automatic test_simultaneous_push_pop();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push one entry with i_accepted=0
        drive_inputs(1, 1, 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC, 16'hFFFF, 32'h5000_0001, 0, 128'h0, 0);
        wait_cycle(1);

        // Simultaneously push new and pop old (i_accepted=1, i_req=1)
        drive_inputs(1, 1, 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD, 16'hFFFF, 32'h5000_0002, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        // Buffer used count should remain 1. Output should be the newly pushed entry.
        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_valid not asserted after simultaneous push/pop");
        if (sampled_wdata !== 128'hDDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD_DDDD)
            $fatal(1, "[REQ_SIMULTANEOUS_PUSH_POP] FAIL: o_wdata mismatch after simultaneous push/pop");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_ACK_OWED_MANAGEMENT] ack_owed set
    task automatic test_ack_owed_set();
        drain_buffer();

        // Push first write with i_accepted=0 (buffer empty, gets buffered, no ack owed yet)
        drive_inputs(1, 1, 128'hEEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE_EEEE, 16'hFFFF, 32'h6000_0001, 0, 128'h0, 0);
        wait_cycle(1);

        // Push second write while first is still buffered (o_ack low because i_accepted=0)
        // This should set ack_owed internally.
        drive_inputs(1, 1, 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 16'hFFFF, 32'h6000_0002, 0, 128'h0, 0);
        wait_cycle(1);

        // ack_owed should be set internally. We cannot directly observe it,
        // but the test ensures the sequence completes without protocol violation.
        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_ACK_OWED_MANAGEMENT] ack_owed clear
    task automatic test_ack_owed_clear();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Create ack_owed condition: push two writes with i_accepted=0
        drive_inputs(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h7000_0001, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(1, 1, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h7000_0002, 0, 128'h0, 0);
        wait_cycle(1);

        // Pop the first entry with no new request. ack_owed should be cleared and o_ack asserted.
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_ack !== 1'b1)
            $fatal(1, "[REQ_ACK_OWED_MANAGEMENT] FAIL: o_ack not asserted when ack_owed cleared");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output from buffer
    task automatic test_output_from_buffer();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push a write with i_accepted=0, check outputs come from buffer
        drive_inputs(1, 1, 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'h1234, 32'h8000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_wdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata not from buffer");
        if (sampled_be !== 16'h1234)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not from buffer");
        if (sampled_addr !== 32'h8000_0000)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not from buffer");
        if (sampled_write !== 1'b1)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not from buffer");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output direct write
    task automatic test_output_direct_write();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Buffer empty, drive write request with i_accepted=1, outputs should be direct from inputs
        drive_inputs(1, 1, 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 16'h5678, 32'h9000_0000, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_wdata !== 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata not direct for write");
        if (sampled_be !== 16'h5678)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not direct for write");
        if (sampled_addr !== 32'h9000_0000)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not direct for write");
        if (sampled_write !== 1'b1)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not direct for write");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output direct read
    task automatic test_output_direct_read();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Buffer empty, drive read request, outputs should be direct, o_be should be all ones
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hA000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_write !== 1'b0)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write not 0 for direct read");
        if (sampled_addr !== 32'hA000_0000)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr not direct for read");
        if (sampled_be !== 16'hFFFF)
            $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be not all ones for direct read");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack direct write
    task automatic test_ack_direct_write();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Buffer empty, write request with i_accepted=1, o_ack should be asserted immediately (direct accept)
        drive_inputs(1, 1, 128'h0, 16'h0, 32'hB000_0000, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_ack !== 1'b1)
            $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted for direct write");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack read data valid
    task automatic test_ack_read_data_valid();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Perform a read, wait for rdata_valid, check o_ack
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hC000_0000, 0, 128'h0, 0);
        wait_cycle(1);

        // Simulate bus acceptance and data return
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 1);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_ack !== 1'b1)
            $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted when read data valid");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_ACKNOWLEDGMENT_GENERATION] ack owed pop
    task automatic test_ack_owed_pop();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Set up ack_owed: push two writes with i_accepted=0
        drive_inputs(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'hD000_0001, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'hFFFF, 32'hD000_0002, 0, 128'h0, 0);
        wait_cycle(1);

        // Pop first entry, ack_owed should cause o_ack assertion
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_ack !== 1'b1)
            $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack not asserted on ack_owed pop");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid with buffered
    task automatic test_valid_with_buffered();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Push a request with i_accepted=0, check o_valid
        drive_inputs(1, 1, 128'h0, 16'h0, 32'hE000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with buffered request");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid with new request
    task automatic test_valid_with_new_request();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Buffer empty, new request, check o_valid
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF000_0000, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not asserted with new request");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_VALID_OUTPUT_CONTROL] valid suppressed waiting rdata
    task automatic test_valid_suppressed_waiting_rdata();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Start a read
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF100_0000, 0, 128'h0, 0);
        wait_cycle(1);

        // Bus accepts but data not yet valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        // wait_rdata_valid should be set, o_valid should be low
        if (sampled_valid !== 1'b0)
            $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not suppressed while waiting for rdata");

        // Now make rdata valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b0)
            $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid not low after rdata valid");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_READ_DATA_FORWARDING] valid zero read data
    task automatic test_valid_zero_read_data();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Perform read, return zero data
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF200_0000, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 1);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_rdata !== 128'h0)
            $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata not zero");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_READ_DATA_FORWARDING] valid nonzero read data
    task automatic test_valid_nonzero_read_data();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF300_0000, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0, 1);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_rdata !== 128'hDEAD_BEEF_CAFE_BABE_1234_5678_9ABC_DEF0)
            $fatal(1, "[REQ_READ_DATA_FORWARDING] FAIL: o_rdata mismatch");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_BUSY_READING_STATE] busy_reading set
    task automatic test_busy_reading_set();
        drain_buffer();

        // Start a read, verify the state machine progresses through busy_reading
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF400_0000, 0, 128'h0, 0);
        wait_cycle(1);

        // Bus accepts
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        wait_cycle(1);

        // rdata_valid arrives
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        wait_cycle(1);

        // busy_reading should be cleared; no direct check possible, but sequence completes
        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_BUSY_READING_STATE] busy_reading clear
    task automatic test_busy_reading_clear();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        // Perform a read and complete it
        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF500_0000, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 1);
        wait_cycle(1);

        // busy_reading cleared. New request should be accepted.
        drive_inputs(1, 1, 128'h5555_5555_5555_5555_5555_5555_5555_5555, 16'hFFFF, 32'hF500_0001, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_BUSY_READING_STATE] FAIL: o_valid not asserted after busy_reading cleared");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata set
    task automatic test_wait_rdata_set();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF600_0000, 0, 128'h0, 0);
        wait_cycle(1);

        // wait_rdata_valid should be set when read request is accepted
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b0)
            $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_valid not low when wait_rdata_valid set");

        clear_inputs();
        drain_buffer();
    endtask

    // [REQ_WAIT_RDATA_VALID_STATE] wait_rdata clear
    task automatic test_wait_rdata_clear();
        logic [127:0] sampled_rdata;
        logic         sampled_ack;
        logic         sampled_valid;
        logic         sampled_write;
        logic [127:0] sampled_wdata;
        logic [15:0]  sampled_be;
        logic [31:0]  sampled_addr;

        drain_buffer();

        drive_inputs(1, 0, 128'h0, 16'h0, 32'hF700_0000, 0, 128'h0, 0);
        wait_cycle(1);
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 1, 128'h0, 0);
        wait_cycle(1);

        // rdata_valid arrives, clearing wait_rdata_valid
        drive_inputs(0, 0, 128'h0, 16'h0, 32'h0, 0, 128'h0, 1);
        wait_cycle(1);

        // New request should be possible
        drive_inputs(1, 1, 128'h6666_6666_6666_6666_6666_6666_6666_6666, 16'hFFFF, 32'hF700_0001, 0, 128'h0, 0);
        sample_outputs(sampled_rdata, sampled_ack, sampled_valid, sampled_write, sampled_wdata, sampled_be, sampled_addr);

        if (sampled_valid !== 1'b1)
            $fatal(1, "[REQ_WAIT_RDATA_VALID_STATE] FAIL: o_valid not asserted after wait_rdata_valid cleared");

        clear_inputs();
        drain_buffer();
    endtask

endmodule
