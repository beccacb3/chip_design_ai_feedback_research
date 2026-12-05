`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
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
    
    // Test stimulus
    initial begin
        // Initialize inputs
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for initialization
        @(posedge i_clk);
        #1;
        
        // Test 1: output_direct_write - Empty buffer, write request
        test_direct_write();
        
        // Test 2: output_direct_read - Empty buffer, read request
        test_direct_read();
        
        // Test 3: output_from_buffer - Non-empty buffer, buffered write
        test_buffered_output();
        
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        $finish;
    end
    
    // Task: Wait for buffer to be empty
    task wait_buffer_empty();
        // Wait for o_valid to be low (no buffered request being output)
        // and wait a few cycles for any pending operations to complete
        repeat (5) @(posedge i_clk);
        #1;
    endtask
    
    // Task: Test direct write output when buffer is empty
    task test_direct_write();
        logic [127:0] test_wdata;
        logic [31:0] test_addr;
        logic [15:0] test_be;
        
        // Ensure buffer is empty
        wait_buffer_empty();
        
        // Apply write request
        @(posedge i_clk);
        #1;
        test_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        test_be = 16'hA5A5;
        test_addr = 32'h1234_5678;
        
        i_req = 1;
        i_write = 1;
        i_wdata = test_wdata;
        i_be = test_be;
        i_addr = test_addr;
        
        // Sample outputs after combinational logic settles
        #1;
        check_outputs(test_wdata, 1'b1, test_addr, test_be, "direct write");
        
        // Complete the transaction - accept the write
        @(posedge i_clk);
        #1;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to drain
        wait_buffer_empty();
    endtask
    
    // Task: Test direct read output when buffer is empty
    task test_direct_read();
        logic [31:0] test_addr;
        
        // Ensure buffer is empty
        wait_buffer_empty();
        
        // Apply read request
        @(posedge i_clk);
        #1;
        test_addr = 32'h8765_4321;
        
        i_req = 1;
        i_write = 0;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h0F0F;
        i_addr = test_addr;
        
        // Sample outputs after combinational logic settles
        #1;
        // For read requests with empty buffer, only o_be and o_write are specified
        check_read_outputs(test_addr, "direct read");
        
        // Complete the transaction
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to be empty
        wait_buffer_empty();
    endtask
    
    // Task: Test buffered output when buffer is non-empty
    task test_buffered_output();
        logic [127:0] buffered_wdata;
        logic [31:0] buffered_addr;
        logic [15:0] buffered_be;
        
        // First, fill the buffer with a write request
        @(posedge i_clk);
        #1;
        buffered_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        buffered_be = 16'h3C3C;
        buffered_addr = 32'hDEAD_BEEF;
        
        i_req = 1;
        i_write = 1;
        i_wdata = buffered_wdata;
        i_be = buffered_be;
        i_addr = buffered_addr;
        
        // Let the request be accepted and buffered
        @(posedge i_clk);
        #1;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to be non-empty (o_valid should be high)
        repeat (2) @(posedge i_clk);
        #1;
        
        // Verify buffer is non-empty by checking o_valid
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] buffered output: buffer not non-empty (o_valid=%b)", o_valid);
        end
        
        // Now apply a different direct request while buffer is non-empty
        i_req = 1;
        i_write = 0;
        i_wdata = 128'h9999_8888_7777_6666_5555_4444_3333_2222;
        i_be = 16'h00FF;
        i_addr = 32'h1234_ABCD;
        
        // Sample outputs - should reflect buffered request, not direct input
        #1;
        check_outputs(buffered_wdata, 1'b1, buffered_addr, buffered_be, "buffered output");
        
        // Clean up
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to drain
        wait_buffer_empty();
    endtask
    
    // Task: Check output values for write operations
    task check_outputs(
        input [127:0] expected_wdata,
        input logic expected_write,
        input [31:0] expected_addr,
        input [15:0] expected_be,
        input string test_name
    );
        if (o_wdata !== expected_wdata) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata mismatch. Expected %h, got %h", 
                   test_name, expected_wdata, o_wdata);
        end
        if (o_write !== expected_write) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected %b, got %b", 
                   test_name, expected_write, o_write);
        end
        if (o_addr !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected %h, got %h", 
                   test_name, expected_addr, o_addr);
        end
        if (o_be !== expected_be) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected %h, got %h", 
                   test_name, expected_be, o_be);
        end
    endtask
    
    // Task: Check output values for read operations (only specified fields)
    task check_read_outputs(
        input [31:0] expected_addr,
        input string test_name
    );
        // For direct read, o_write should be 0 and o_be should be all ones
        if (o_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected 0, got %b", 
                   test_name, o_write);
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected ffff, got %h", 
                   test_name, o_be);
        end
        // o_addr should reflect the read address
        if (o_addr !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected %h, got %h", 
                   test_name, expected_addr, o_addr);
        end
    endtask
    
endmodule
