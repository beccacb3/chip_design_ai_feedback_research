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

// Clock generation
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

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

// Testbench local signals
logic [127:0] expected_wdata;
logic [15:0] expected_be;
logic [31:0] expected_addr;
logic expected_write;
logic [127:0] expected_rdata;
logic expected_ack;
logic expected_valid;

// Test control
int test_count;
int error_count;

// Task to apply reset (initialize all inputs)
task reset_dut();
    begin
        i_req = 0;
        i_write = 0;
        i_wdata = 128'h0;
        i_be = 16'h0;
        i_addr = 32'h0;
        i_accepted = 0;
        i_rdata = 128'h0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #2;
    end
endtask

// Task to apply a request and wait for DUT to register it
task apply_request(
    input logic req,
    input logic write,
    input logic [127:0] wdata,
    input logic [15:0] be,
    input logic [31:0] addr
);
    begin
        i_req = req;
        i_write = write;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        @(posedge i_clk);
        #2;
    end
endtask

// Task to apply bus acceptance and wait for DUT to register it
task apply_acceptance(input logic accepted);
    begin
        i_accepted = accepted;
        @(posedge i_clk);
        #2;
    end
endtask

// Task to apply read data and wait for DUT to register it
task apply_read_data(input logic [127:0] rdata, input logic valid);
    begin
        i_rdata = rdata;
        i_rdata_valid = valid;
        @(posedge i_clk);
        #2;
    end
endtask

// Task to check outputs
task check_outputs(
    input logic [127:0] exp_wdata,
    input logic [15:0] exp_be,
    input logic [31:0] exp_addr,
    input logic exp_write,
    input logic exp_ack,
    input logic exp_valid,
    input string test_name
);
    begin
        if (o_wdata !== exp_wdata) begin
            $fatal(1, "[%s] FAIL: o_wdata mismatch. Expected %h, got %h", test_name, exp_wdata, o_wdata);
        end
        if (o_be !== exp_be) begin
            $fatal(1, "[%s] FAIL: o_be mismatch. Expected %h, got %h", test_name, exp_be, o_be);
        end
        if (o_addr !== exp_addr) begin
            $fatal(1, "[%s] FAIL: o_addr mismatch. Expected %h, got %h", test_name, exp_addr, o_addr);
        end
        if (o_write !== exp_write) begin
            $fatal(1, "[%s] FAIL: o_write mismatch. Expected %h, got %h", test_name, exp_write, o_write);
        end
        if (o_ack !== exp_ack) begin
            $fatal(1, "[%s] FAIL: o_ack mismatch. Expected %h, got %h", test_name, exp_ack, o_ack);
        end
        if (o_valid !== exp_valid) begin
            $fatal(1, "[%s] FAIL: o_valid mismatch. Expected %h, got %h", test_name, exp_valid, o_valid);
        end
    end
endtask

// Task to check read data
task check_rdata(
    input logic [127:0] exp_rdata,
    input string test_name
);
    begin
        if (o_rdata !== exp_rdata) begin
            $fatal(1, "[%s] FAIL: o_rdata mismatch. Expected %h, got %h", test_name, exp_rdata, o_rdata);
        end
    end
endtask

// Test 1: [REQ_WRITE_REQUEST_BUFFERING] write_request_with_buffer_space
task test_write_request_with_buffer_space();
    begin
        $display("Test: write_request_with_buffer_space");
        reset_dut();
        
        // Apply write request with buffer empty
        apply_request(1, 1, 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hF0F0, 32'h0000_1000);
        
        // Wait one more cycle for ack to be asserted
        @(posedge i_clk);
        #2;
        
        // Check outputs - should be direct write with ack asserted
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hF0F0, 32'h0000_1000, 1, 1, 1, "write_request_with_buffer_space");
        
        // Accept the request
        apply_acceptance(1);
        
        // Check that ack is deasserted after acceptance
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hF0F0, 32'h0000_1000, 1, 0, 1, "write_request_with_buffer_space_after_accept");
    end
endtask

// Test 2: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_one_slot
task test_write_request_buffer_one_slot();
    begin
        $display("Test: write_request_buffer_one_slot");
        reset_dut();
        
        // First write request - direct
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_2000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        
        // Second write request - should be buffered
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_3000);
        
        // Check outputs - should show first request still
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_2000, 1, 0, 1, "write_request_buffer_one_slot");
        
        // Accept the first request
        apply_acceptance(1);
        
        // Now should show buffered request
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_3000, 1, 1, 1, "write_request_buffer_one_slot_after_pop");
    end
endtask

// Test 3: [REQ_WRITE_REQUEST_BUFFERING] write_request_buffer_full
task test_write_request_buffer_full();
    begin
        $display("Test: write_request_buffer_full");
        reset_dut();
        
        // Fill buffer with two requests
        apply_request(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h0000_4000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h0000_5000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'h3333_3333_3333_3333_3333_3333_3333_3333, 16'hFFFF, 32'h0000_6000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        
        // Now buffer should be full (2 entries)
        // Try to push another request
        apply_request(1, 1, 128'h4444_4444_4444_4444_4444_4444_4444_4444, 16'hFFFF, 32'h0000_7000);
        
        // Check that the request is not accepted (ack should be 0)
        check_outputs(128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h0000_4000, 1, 0, 1, "write_request_buffer_full");
        
        // Pop one entry
        apply_acceptance(1);
        
        // Now should show second buffered request
        check_outputs(128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h0000_5000, 1, 0, 1, "write_request_buffer_full_after_pop");
    end
endtask

// Test 4: [REQ_WRITE_REQUEST_BUFFERING] buffered_read_request
task test_buffered_read_request();
    begin
        $display("Test: buffered_read_request");
        reset_dut();
        
        // Write request to fill buffer
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_8000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        
        // Read request - should be buffered
        apply_request(1, 0, 128'h0, 16'h0, 32'h0000_9000);
        
        // Check outputs - should show write request
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_8000, 1, 0, 1, "buffered_read_request");
        
        // Pop write request
        apply_acceptance(1);
        
        // Now should show read request
        check_outputs(128'h0, 16'hFFFF, 32'h0000_9000, 0, 0, 1, "buffered_read_request_after_pop");
    end
endtask

// Test 5: [REQ_WRITE_REQUEST_BUFFERING] buffered_write_request
task test_buffered_write_request();
    begin
        $display("Test: buffered_write_request");
        reset_dut();
        
        // Write request to fill buffer
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_A000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        
        // Another write request - should be buffered
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_B000);
        
        // Check outputs - should show first write
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_A000, 1, 0, 1, "buffered_write_request");
        
        // Pop first write
        apply_acceptance(1);
        
        // Now should show buffered write
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_B000, 1, 1, 1, "buffered_write_request_after_pop");
    end
endtask

// Test 6: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request
task test_pop_buffered_request();
    begin
        $display("Test: pop_buffered_request");
        reset_dut();
        
        // Fill buffer with one request
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0000_C000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_D000);
        
        // Pop the first request
        apply_acceptance(1);
        
        // Check that buffered request is now output
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0000_D000, 1, 1, 1, "pop_buffered_request");
    end
endtask

// Test 7: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered
task test_pop_with_multiple_buffered();
    begin
        $display("Test: pop_with_multiple_buffered");
        reset_dut();
        
        // Fill buffer with two requests
        apply_request(1, 1, 128'h1111_1111_1111_1111_1111_1111_1111_1111, 16'hFFFF, 32'h0000_E000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h0000_F000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'h3333_3333_3333_3333_3333_3333_3333_3333, 16'hFFFF, 32'h0001_0000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        
        // Pop first request
        apply_acceptance(1);
        check_outputs(128'h2222_2222_2222_2222_2222_2222_2222_2222, 16'hFFFF, 32'h0000_F000, 1, 0, 1, "pop_with_multiple_buffered_1");
        
        // Pop second request
        apply_acceptance(1);
        check_outputs(128'h3333_3333_3333_3333_3333_3333_3333_3333, 16'hFFFF, 32'h0001_0000, 1, 1, 1, "pop_with_multiple_buffered_2");
    end
endtask

// Test 8: [REQ_SIMULTANEOUS_PUSH_POP] simultaneous_push_pop
task test_simultaneous_push_pop();
    begin
        $display("Test: simultaneous_push_pop");
        reset_dut();
        
        // Fill buffer with one request
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_1000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_2000);
        
        // Simultaneous push and pop: accept current and push new
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hCCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC_CCCC;
        i_be = 16'hF0F0;
        i_addr = 32'h0001_3000;
        i_accepted = 1;
        @(posedge i_clk);
        #2;
        
        // Check that buffer still has one entry (the new one)
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_2000, 1, 0, 1, "simultaneous_push_pop");
    end
endtask

// Test 9: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set
task test_ack_owed_set();
    begin
        $display("Test: ack_owed_set");
        reset_dut();
        
        // Write request that gets buffered (not immediately acked)
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_4000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_5000);
        
        // Check that ack is not asserted for buffered request
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_4000, 1, 0, 1, "ack_owed_set");
    end
endtask

// Test 10: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear
task test_ack_owed_clear();
    begin
        $display("Test: ack_owed_clear");
        reset_dut();
        
        // Write request that gets buffered
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_6000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_7000);
        
        // Pop the first request and check ack is asserted
        apply_acceptance(1);
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_7000, 1, 1, 1, "ack_owed_clear");
    end
endtask

// Test 11: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_from_buffer
task test_output_from_buffer();
    begin
        $display("Test: output_from_buffer");
        reset_dut();
        
        // Fill buffer with a request
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_8000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_9000);
        
        // Check that output comes from buffer
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_8000, 1, 0, 1, "output_from_buffer");
    end
endtask

// Test 12: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_write
task test_output_direct_write();
    begin
        $display("Test: output_direct_write");
        reset_dut();
        
        // Direct write request
        apply_request(1, 1, 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hF0F0, 32'h0001_A000);
        
        // Wait one more cycle for ack
        @(posedge i_clk);
        #2;
        
        // Check direct output
        check_outputs(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF, 16'hF0F0, 32'h0001_A000, 1, 1, 1, "output_direct_write");
    end
endtask

// Test 13: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] output_direct_read
task test_output_direct_read();
    begin
        $display("Test: output_direct_read");
        reset_dut();
        
        // Direct read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0001_B000);
        
        // Check direct output with be = all ones
        check_outputs(128'h0, 16'hFFFF, 32'h0001_B000, 0, 0, 1, "output_direct_read");
    end
endtask

// Test 14: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write
task test_ack_direct_write();
    begin
        $display("Test: ack_direct_write");
        reset_dut();
        
        // Direct write request
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_C000);
        
        // Wait one more cycle for ack
        @(posedge i_clk);
        #2;
        
        // Check ack is asserted
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_C000, 1, 1, 1, "ack_direct_write");
    end
endtask

// Test 15: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid
task test_ack_read_data_valid();
    begin
        $display("Test: ack_read_data_valid");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0001_D000);
        
        // Accept the read request
        apply_acceptance(1);
        
        // Provide read data
        apply_read_data(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 1);
        
        // Check ack is asserted and data is forwarded
        check_outputs(128'h0, 16'hFFFF, 32'h0001_D000, 0, 1, 0, "ack_read_data_valid");
        check_rdata(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, "ack_read_data_valid");
    end
endtask

// Test 16: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop
task test_ack_owed_pop();
    begin
        $display("Test: ack_owed_pop");
        reset_dut();
        
        // Fill buffer
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0001_E000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_F000);
        
        // Pop and check ack
        apply_acceptance(1);
        check_outputs(128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0001_F000, 1, 1, 1, "ack_owed_pop");
    end
endtask

// Test 17: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered
task test_valid_with_buffered();
    begin
        $display("Test: valid_with_buffered");
        reset_dut();
        
        // Fill buffer
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0002_0000);
        @(posedge i_clk);
        #2;
        apply_acceptance(1);
        apply_request(1, 1, 128'hBBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB_BBBB, 16'h0F0F, 32'h0002_1000);
        
        // Check valid is asserted
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0002_0000, 1, 0, 1, "valid_with_buffered");
    end
endtask

// Test 18: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request
task test_valid_with_new_request();
    begin
        $display("Test: valid_with_new_request");
        reset_dut();
        
        // New request
        apply_request(1, 1, 128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0002_2000);
        
        // Check valid is asserted
        check_outputs(128'hAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 16'hFFFF, 32'h0002_2000, 1, 1, 1, "valid_with_new_request");
    end
endtask

// Test 19: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata
task test_valid_suppressed_waiting_rdata();
    begin
        $display("Test: valid_suppressed_waiting_rdata");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_3000);
        
        // Accept the read
        apply_acceptance(1);
        
        // Check valid is suppressed while waiting for rdata
        check_outputs(128'h0, 16'hFFFF, 32'h0002_3000, 0, 0, 0, "valid_suppressed_waiting_rdata");
    end
endtask

// Test 20: [REQ_READ_DATA_FORWARDING] valid_zero_read_data
task test_valid_zero_read_data();
    begin
        $display("Test: valid_zero_read_data");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_4000);
        apply_acceptance(1);
        
        // Provide zero read data
        apply_read_data(128'h0, 1);
        
        // Check data forwarding
        check_rdata(128'h0, "valid_zero_read_data");
    end
endtask

// Test 21: [REQ_READ_DATA_FORWARDING] valid_nonzero_read_data
task test_valid_nonzero_read_data();
    begin
        $display("Test: valid_nonzero_read_data");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_5000);
        apply_acceptance(1);
        
        // Provide nonzero read data
        apply_read_data(128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, 1);
        
        // Check data forwarding
        check_rdata(128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210, "valid_nonzero_read_data");
    end
endtask

// Test 22: [REQ_BUSY_READING_STATE] busy_reading_set
task test_busy_reading_set();
    begin
        $display("Test: busy_reading_set");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_6000);
        
        // Check that valid is asserted (busy reading not yet set)
        check_outputs(128'h0, 16'hFFFF, 32'h0002_6000, 0, 0, 1, "busy_reading_set");
        
        // Accept the read
        apply_acceptance(1);
        
        // Now busy reading should be set, valid suppressed
        check_outputs(128'h0, 16'hFFFF, 32'h0002_6000, 0, 0, 0, "busy_reading_set_after_accept");
    end
endtask

// Test 23: [REQ_BUSY_READING_STATE] busy_reading_clear
task test_busy_reading_clear();
    begin
        $display("Test: busy_reading_clear");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_7000);
        apply_acceptance(1);
        
        // Provide read data
        apply_read_data(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 1);
        
        // Check that busy reading is cleared
        check_outputs(128'h0, 16'hFFFF, 32'h0002_7000, 0, 1, 0, "busy_reading_clear");
    end
endtask

// Test 24: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_set
task test_wait_rdata_set();
    begin
        $display("Test: wait_rdata_set");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_8000);
        
        // Accept the read
        apply_acceptance(1);
        
        // Check that wait_rdata is set (valid suppressed)
        check_outputs(128'h0, 16'hFFFF, 32'h0002_8000, 0, 0, 0, "wait_rdata_set");
    end
endtask

// Test 25: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_clear
task test_wait_rdata_clear();
    begin
        $display("Test: wait_rdata_clear");
        reset_dut();
        
        // Read request
        apply_request(1, 0, 128'h0, 16'h0, 32'h0002_9000);
        apply_acceptance(1);
        
        // Provide read data
        apply_read_data(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 1);
        
        // Check that wait_rdata is cleared
        check_outputs(128'h0, 16'hFFFF, 32'h0002_9000, 0, 1, 0, "wait_rdata_clear");
    end
endtask

// Main test sequence
initial begin
    test_count = 0;
    error_count = 0;
    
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
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
