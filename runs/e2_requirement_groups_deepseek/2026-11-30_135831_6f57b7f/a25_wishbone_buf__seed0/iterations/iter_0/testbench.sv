`timescale 1ns/1ps

module tb_a25_wishbone_buf;

// DUT signals
logic i_clk;
logic i_req;
logic i_write;
logic [127:0] i_wdata;
logic [15:0] i_be;
logic [31:0] i_addr;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata;
logic i_rdata_valid;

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
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

// Testbench tasks
task reset_dut();
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    @(posedge i_clk);
    #1;
endtask

task apply_write_req(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(posedge i_clk);
    #1;
    i_req = 0;
endtask

task apply_read_req(input [31:0] addr);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(posedge i_clk);
    #1;
    i_req = 0;
endtask

task assert_equal(input [127:0] actual, input [127:0] expected, input string msg);
    if (actual !== expected) begin
        $fatal(1, "FAIL: %s. Expected %h, got %h", msg, expected, actual);
    end
endtask

task assert_bit(input logic actual, input logic expected, input string msg);
    if (actual !== expected) begin
        $fatal(1, "FAIL: %s. Expected %b, got %b", msg, expected, actual);
    end
endtask

// Test cases
initial begin
    // Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
    reset_dut();
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1111_2222, 16'hFFFF, 32'h0000_1000);
    // Buffer should have 1 entry, output should be valid
    assert_bit(o_valid, 1, "[REQ_WRITE_REQUEST_BUFFERING] valid after write request");
    assert_bit(o_write, 1, "[REQ_WRITE_REQUEST_BUFFERING] write flag");
    assert_equal(o_wdata, 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1111_2222, "[REQ_WRITE_REQUEST_BUFFERING] write data");
    assert_equal(o_be, 16'hFFFF, "[REQ_WRITE_REQUEST_BUFFERING] byte enable");
    assert_equal(o_addr, 32'h0000_1000, "[REQ_WRITE_REQUEST_BUFFERING] address");
    
    // Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
    // Accept the first request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Now buffer should be empty
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_2000);
    assert_bit(o_valid, 1, "[REQ_WRITE_REQUEST_BUFFERING] valid after second write");
    assert_equal(o_wdata, 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, "[REQ_WRITE_REQUEST_BUFFERING] second write data");
    
    // Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
    // Fill buffer with 2 entries
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF, 32'h0000_3000);
    apply_write_req(128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000, 16'hFFFF, 32'h0000_4000);
    // Buffer should be full, new request should not be accepted
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_5000;
    @(posedge i_clk);
    #1;
    // Check that the new request was not buffered (output should still be first buffered)
    assert_equal(o_wdata, 128'h1111_2222_3333_4444_5555_6666_7777_8888, "[REQ_WRITE_REQUEST_BUFFERING] buffer full - output unchanged");
    i_req = 0;
    
    // Test 4: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
    // Accept one write to make space
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Now buffer has 1 entry, add a read request
    apply_read_req(32'h0000_6000);
    // Read request should be buffered
    assert_bit(o_valid, 1, "[REQ_WRITE_REQUEST_BUFFERING] valid with buffered read");
    assert_bit(o_write, 0, "[REQ_WRITE_REQUEST_BUFFERING] read flag");
    assert_equal(o_addr, 32'h0000_6000, "[REQ_WRITE_REQUEST_BUFFERING] read address");
    
    // Test 5: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
    // Accept current read to pop it
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Now buffer should have the write request
    assert_bit(o_write, 1, "[REQ_WRITE_REQUEST_BUFFERING] buffered write flag");
    assert_equal(o_wdata, 128'h1111_2222_3333_4444_5555_6666_7777_8888, "[REQ_WRITE_REQUEST_BUFFERING] buffered write data");
    
    // Test 6: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Buffer should be empty now
    assert_bit(o_valid, 0, "[REQ_BUFFER_POP_FORWARDING] buffer empty after pop");
    
    // Test 7: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
    // Fill buffer with 2 writes
    apply_write_req(128'hAAAA_0000_1111_2222_3333_4444_5555_6666, 16'hFFFF, 32'h0000_7000);
    apply_write_req(128'hBBBB_7777_8888_9999_AAAA_BBBB_CCCC_DDDD, 16'hFFFF, 32'h0000_8000);
    // Pop first
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Should now show second buffered request
    assert_equal(o_wdata, 128'hBBBB_7777_8888_9999_AAAA_BBBB_CCCC_DDDD, "[REQ_BUFFER_POP_FORWARDING] second buffered request");
    assert_equal(o_addr, 32'h0000_8000, "[REQ_BUFFER_POP_FORWARDING] second address");
    
    // Test 8: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
    // Pop current and push new simultaneously
    i_accepted = 1;
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCCCC_1111_2222_3333_4444_5555_6666_7777;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_9000;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    i_req = 0;
    // Buffer should have 1 entry (the new one)
    assert_equal(o_wdata, 128'hCCCC_1111_2222_3333_4444_5555_6666_7777, "[REQ_SIMULTANEOUS_PUSH_POP] new request after simultaneous");
    
    // Test 9: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
    // Push a write without accepting (no ack)
    apply_write_req(128'hDDDD_0000_1111_2222_3333_4444_5555_6666, 16'hFFFF, 32'h0000_A000);
    // o_ack should be 0 since we didn't accept
    assert_bit(o_ack, 0, "[REQ_ACK_OWED_MANAGEMENT] no ack when not accepted");
    
    // Test 10: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
    // Accept the request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // o_ack should be 1 now
    assert_bit(o_ack, 1, "[REQ_ACK_OWED_MANAGEMENT] ack after acceptance");
    
    // Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
    // Buffer has 1 entry, check outputs
    assert_equal(o_wdata, 128'hDDDD_0000_1111_2222_3333_4444_5555_6666, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] buffered output");
    assert_equal(o_addr, 32'h0000_A000, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] buffered address");
    
    // Test 12: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
    // Empty buffer, direct write
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    apply_write_req(128'hEEEE_1111_2222_3333_4444_5555_6666_7777, 16'h0F0F, 32'h0000_B000);
    assert_equal(o_wdata, 128'hEEEE_1111_2222_3333_4444_5555_6666_7777, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] direct write data");
    assert_equal(o_be, 16'h0F0F, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] direct write byte enable");
    
    // Test 13: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
    // Accept current write
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    apply_read_req(32'h0000_C000);
    assert_bit(o_write, 0, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] direct read flag");
    assert_equal(o_be, 16'hFFFF, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] direct read byte enable all ones");
    
    // Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
    // Accept the read request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Now do a direct write and check ack
    apply_write_req(128'hFFFF_0000_1111_2222_3333_4444_5555_6666, 16'hFFFF, 32'h0000_D000);
    assert_bit(o_ack, 1, "[REQ_ACKNOWLEDGMENT_GENERATION] ack for direct write");
    
    // Test 15: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
    // Accept the write
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Do a read and provide data
    apply_read_req(32'h0000_E000);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    i_rdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    assert_bit(o_ack, 1, "[REQ_ACKNOWLEDGMENT_GENERATION] ack for read data valid");
    
    // Test 16: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
    // Push a write without accepting
    apply_write_req(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'hFFFF, 32'h0000_F000);
    // Now accept it
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    assert_bit(o_ack, 1, "[REQ_ACKNOWLEDGMENT_GENERATION] ack after pop");
    
    // Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
    // Buffer has 1 entry
    assert_bit(o_valid, 1, "[REQ_VALID_OUTPUT_CONTROL] valid with buffered");
    
    // Test 18: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
    // Accept current
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // New request
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFFFF, 32'h0000_1111);
    assert_bit(o_valid, 1, "[REQ_VALID_OUTPUT_CONTROL] valid with new request");
    
    // Test 19: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
    // Accept current write
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Start a read
    apply_read_req(32'h0000_2222);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // While waiting for rdata, valid should be 0
    assert_bit(o_valid, 0, "[REQ_VALID_OUTPUT_CONTROL] valid suppressed while waiting rdata");
    
    // Test 20: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
    i_rdata = 128'h0;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    assert_equal(o_rdata, 128'h0, "[REQ_READ_DATA_FORWARDING] zero read data");
    
    // Test 21: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
    apply_read_req(32'h0000_3333);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    i_rdata = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    assert_equal(o_rdata, 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, "[REQ_READ_DATA_FORWARDING] nonzero read data");
    
    // Test 22: [REQ_BUSY_READING_STATE] busy_reading_set
    apply_read_req(32'h0000_4444);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Should be busy reading
    assert_bit(o_valid, 0, "[REQ_BUSY_READING_STATE] busy reading - valid low");
    
    // Test 23: [REQ_BUSY_READING_STATE] busy_reading_clear
    i_rdata = 128'h1234;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    assert_bit(o_valid, 1, "[REQ_BUSY_READING_STATE] busy reading cleared");
    
    // Test 24: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
    apply_read_req(32'h0000_5555);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Should be waiting for rdata
    assert_bit(o_valid, 0, "[REQ_WAIT_RDATA_VALID_STATE] waiting for rdata");
    
    // Test 25: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
    i_rdata = 128'hABCD;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    assert_bit(o_valid, 1, "[REQ_WAIT_RDATA_VALID_STATE] wait rdata cleared");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
