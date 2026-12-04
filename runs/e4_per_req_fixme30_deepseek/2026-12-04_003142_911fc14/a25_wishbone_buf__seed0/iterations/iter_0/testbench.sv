`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_REQUEST_BUFFERING =====
module tb_REQ_WRITE_REQUEST_BUFFERING;
    reg __req_done = 1'b0;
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

    // Test control
    initial begin
        // Initialize inputs
        @(posedge i_clk);
        #1;
        
        // Test 1: write_request_with_buffer_space
        $display("Test: write_request_with_buffer_space");
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_1000;
        @(posedge i_clk);
        #1;
        // Check that request is buffered (o_valid should be 1, o_ack should be 1 for direct acceptance)
        if (o_valid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for write request with buffer space"); end
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_ack not asserted for write request with buffer space"); end
        if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write not correct for write request"); end
        if (o_wdata !== i_wdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_wdata mismatch"); end
        if (o_be !== i_be) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_be mismatch"); end
        if (o_addr !== i_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_addr mismatch"); end
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 2: write_request_buffer_one_slot
        $display("Test: write_request_buffer_one_slot");
        // First request - should be accepted directly
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h00FF;
        i_addr = 32'h0000_2000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write not acknowledged"); end
        
        // Second request - should be buffered (no ack yet)
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'hFF00;
        i_addr = 32'h0000_3000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should not be acknowledged (buffered)"); end
        if (o_valid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid not asserted for buffered write"); end
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 3: write_request_buffer_full
        $display("Test: write_request_buffer_full");
        // Fill buffer with two requests
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_4000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First write to fill buffer not acknowledged"); end
        
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
        i_be = 16'hF0F0;
        i_addr = 32'h0000_5000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered"); end
        
        // Third request - buffer should be full
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h0101_0202_0303_0404_0505_0606_0707_0808;
        i_be = 16'h00FF;
        i_addr = 32'h0000_6000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Third write should not be acknowledged (buffer full)"); end
        if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_valid should be 0 when buffer is full"); end
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 4: buffered_read_request
        $display("Test: buffered_read_request");
        // First, drain the write buffer by accepting requests
        // Accept first buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Accept second buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Now test read request buffering
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_7000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read request not acknowledged"); end
        if (o_write !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] o_write should be 0 for read"); end
        if (o_addr !== i_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read address mismatch"); end
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Test 5: buffered_write_request
        $display("Test: buffered_write_request");
        // Send a write request that will be buffered
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_8000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged"); end
        
        // Send another write that will be buffered
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_9000;
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write should be buffered"); end
        
        // Clear request
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        @(posedge i_clk);
        #1;
        
        // Drain buffer and verify buffered data
        // Accept first buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        // Check first buffered write data
        if (o_wdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write data mismatch"); end
        if (o_addr !== 32'h0000_8000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write address mismatch"); end
        if (o_be !== 16'hFFFF) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] First buffered write byte enable mismatch"); end
        
        // Accept second buffered write
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        // Check second buffered write data
        if (o_wdata !== 128'h1357_9BDF_2468_ACE0_1357_9BDF_2468_ACE0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write data mismatch"); end
        if (o_addr !== 32'h0000_9000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write address mismatch"); end
        if (o_be !== 16'h0F0F) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second buffered write byte enable mismatch"); end
        
        // Final drain
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BUFFER_POP_FORWARDING =====
module tb_REQ_BUFFER_POP_FORWARDING;
    reg __req_done = 1'b0;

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

// Test control
int test_num = 0;

// Task to apply a write request
task apply_write_req(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
endtask

// Task to apply a read request
task apply_read_req(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
endtask

// Task to accept current output
task accept_output();
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
endtask

// Task to provide read data
task provide_read_data(input [127:0] rdata);
    @(negedge i_clk);
    i_rdata = rdata;
    i_rdata_valid = 1;
    @(negedge i_clk);
    i_rdata_valid = 0;
endtask

// Task to wait for ack
task wait_for_ack();
    int timeout = 0;
    while (!o_ack && timeout < 20) begin
        @(posedge i_clk);
        timeout++;
    end
    if (!o_ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Timeout waiting for ack"); end
endtask

// Test 1: pop_buffered_request
// Push one write request, then accept it and verify pop behavior
task test_pop_buffered_request();
    $display("Running test: pop_buffered_request");
    
    // Push first write request
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000);
    
    // Wait for output to be valid
    wait (o_valid);
    
    // Verify output matches buffered request
    if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_write not set for buffered write"); end
    if (o_wdata !== 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_wdata mismatch"); end
    if (o_be !== 16'hFFFF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_be mismatch"); end
    if (o_addr !== 32'h0000_1000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_addr mismatch"); end
    
    // Accept the output
    accept_output();
    
    // After acceptance, output should no longer be valid (buffer empty)
    @(negedge i_clk);
    if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after pop"); end
    
    // Check ack is generated
    wait_for_ack();
    
    $display("Test pop_buffered_request passed");
endtask

// Test 2: pop_with_multiple_buffered
// Push two write requests, then accept them in order and verify FIFO behavior
task test_pop_with_multiple_buffered();
    $display("Running test: pop_with_multiple_buffered");
    
    // Push first write request
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h00FF, 32'h0000_2000);
    
    // Push second write request
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'hFF00, 32'h0000_3000);
    
    // Wait for first output to be valid
    wait (o_valid);
    
    // Verify first output
    if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First o_write not set"); end
    if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First o_wdata mismatch"); end
    if (o_be !== 16'h00FF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First o_be mismatch"); end
    if (o_addr !== 32'h0000_2000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] First o_addr mismatch"); end
    
    // Accept first output
    accept_output();
    
    // Wait for second output to be valid
    wait (o_valid);
    
    // Verify second output
    if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_write not set"); end
    if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_wdata mismatch"); end
    if (o_be !== 16'hFF00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_be mismatch"); end
    if (o_addr !== 32'h0000_3000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_addr mismatch"); end
    
    // Accept second output
    accept_output();
    
    // After accepting second, buffer should be empty
    @(negedge i_clk);
    if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after second pop"); end
    
    // Check ack is generated
    wait_for_ack();
    
    $display("Test pop_with_multiple_buffered passed");
endtask

// Test 3: pop with read request interleaved
// Push write, then read, then accept write and verify read is forwarded
task test_pop_with_read_interleaved();
    $display("Running test: pop_with_read_interleaved");
    
    // Push write request
    apply_write_req(128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789, 16'h0F0F, 32'h0000_4000);
    
    // Push read request
    apply_read_req(32'h0000_5000);
    
    // Wait for write output to be valid
    wait (o_valid);
    
    // Verify write output
    if (o_write !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Write o_write not set"); end
    if (o_wdata !== 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Write o_wdata mismatch"); end
    if (o_be !== 16'h0F0F) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Write o_be mismatch"); end
    if (o_addr !== 32'h0000_4000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Write o_addr mismatch"); end
    
    // Accept write output
    accept_output();
    
    // Wait for read output to be valid
    wait (o_valid);
    
    // Verify read output
    if (o_write !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Read o_write not cleared"); end
    if (o_addr !== 32'h0000_5000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Read o_addr mismatch"); end
    
    // Provide read data
    provide_read_data(128'hFEED_FACE_CAFE_BABE_DEAD_BEEF_0123_4567);
    
    // Check read data output
    @(negedge i_clk);
    if (o_rdata !== 128'hFEED_FACE_CAFE_BABE_DEAD_BEEF_0123_4567) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_rdata mismatch"); end
    
    // Check ack
    wait_for_ack();
    
    $display("Test pop_with_read_interleaved passed");
endtask

// Test 4: pop with back-to-back accepts
// Push two writes, accept both without waiting
task test_pop_back_to_back();
    $display("Running test: pop_back_to_back");
    
    // Push first write
    apply_write_req(128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0, 16'hAAAA, 32'h0000_6000);
    
    // Push second write
    apply_write_req(128'h0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F_0F0F, 16'h5555, 32'h0000_7000);
    
    // Accept first output
    wait (o_valid);
    accept_output();
    
    // Accept second output immediately
    wait (o_valid);
    accept_output();
    
    // Verify buffer empty
    @(negedge i_clk);
    if (o_valid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] o_valid still high after back-to-back pops"); end
    
    // Check ack
    wait_for_ack();
    
    $display("Test pop_back_to_back passed");
endtask

// Test 5: pop with buffer full and new request
// Push two writes, accept one, then push another
task test_pop_with_new_request();
    $display("Running test: pop_with_new_request");
    
    // Push first write
    apply_write_req(128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h1111, 32'h0000_8000);
    
    // Push second write
    apply_write_req(128'h5555_5555_6666_6666_7777_7777_8888_8888, 16'h2222, 32'h0000_9000);
    
    // Accept first output
    wait (o_valid);
    accept_output();
    
    // Push third write
    apply_write_req(128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC, 16'h3333, 32'h0000_A000);
    
    // Wait for second output
    wait (o_valid);
    
    // Verify second output
    if (o_wdata !== 128'h5555_5555_6666_6666_7777_7777_8888_8888) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_wdata mismatch"); end
    if (o_addr !== 32'h0000_9000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Second o_addr mismatch"); end
    
    // Accept second output
    accept_output();
    
    // Wait for third output
    wait (o_valid);
    
    // Verify third output
    if (o_wdata !== 128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Third o_wdata mismatch"); end
    if (o_addr !== 32'h0000_A000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Third o_addr mismatch"); end
    
    // Accept third output
    accept_output();
    
    // Check ack
    wait_for_ack();
    
    $display("Test pop_with_new_request passed");
endtask

// Main test sequence
initial begin
    // Initialize signals
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    
    // Wait for reset
    @(negedge i_clk);
    @(negedge i_clk);
    
    // Run tests
    test_pop_buffered_request();
    test_pop_with_multiple_buffered();
    test_pop_with_read_interleaved();
    test_pop_back_to_back();
    test_pop_with_new_request();
    
    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Testbench timeout"); end
end

endmodule

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
    reg __req_done = 1'b0;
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

    // Test control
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

        // Wait for reset/initialization
        @(posedge i_clk);
        #1;

        // Test 1: Simultaneous push and pop
        // Step 1: Fill buffer with first write request
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_1000;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // Wait for first request to be accepted
        wait(o_ack == 1);
        @(posedge i_clk);
        #1;
        
        // Step 2: Add second write request to fill buffer
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h0F0F;
        i_addr = 32'h0000_2000;
        @(posedge i_clk);
        #1;
        i_req = 0;
        
        // Wait for second request to be accepted
        wait(o_ack == 1);
        @(posedge i_clk);
        #1;
        
        // Step 3: Now buffer should be full (2 entries)
        // Issue a new write request (push) while accepting the first buffered request (pop)
        // This should happen simultaneously
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'h00FF;
        i_addr = 32'h0000_3000;
        i_accepted = 1; // Accept the first buffered request
        
        // Sample at next clock edge
        @(posedge i_clk);
        #1;
        
        // Check that the buffer still has 2 entries (push and pop cancel out)
        // We can verify this by checking that the next request can be accepted
        // and that the output reflects the second buffered request
        if (o_addr !== 32'h0000_2000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output address mismatch after simultaneous push/pop. Expected 0x00002000, got 0x%08h", o_addr); end
        end
        
        if (o_wdata !== 128'h1111_2222_3333_4444_5555_6666_7777_8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output data mismatch after simultaneous push/pop"); end
        end
        
        if (o_be !== 16'h0F0F) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output byte enable mismatch after simultaneous push/pop"); end
        end
        
        if (o_write !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Output write signal mismatch after simultaneous push/pop"); end
        end
        
        // Step 4: Verify that the new request was buffered by checking it appears after the second one
        // Deassert accepted to stop popping
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Now accept the second buffered request
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // The third request should now be at the output
        if (o_addr !== 32'h0000_3000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request not properly buffered. Expected 0x00003000, got 0x%08h", o_addr); end
        end
        
        if (o_wdata !== 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request data not properly buffered"); end
        end
        
        if (o_be !== 16'h00FF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Third request byte enable not properly buffered"); end
        end
        
        // Step 5: Verify buffer is now empty after accepting the third request
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Try to issue a new request - should be accepted immediately
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
        i_be = 16'hFFFF;
        i_addr = 32'h0000_4000;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer not empty after processing all requests"); end
        end
        
        i_req = 0;
        i_accepted = 0;
        
        // Wait a few cycles to ensure all operations settle
        repeat (3) @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Monitor for unexpected ack behavior
    always @(posedge i_clk) begin
        if (o_ack && !i_req && !i_accepted) begin
            // This is fine - ack can be for a buffered request
        end
    end

endmodule

// ===== Requirement Group: REQ_ACK_OWED_MANAGEMENT =====
module tb_REQ_ACK_OWED_MANAGEMENT;
    reg __req_done = 1'b0;

// DUT instantiation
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

// Test control
int test_id = 0;

// Task to apply a write request
task apply_write_req(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(posedge i_clk);
    #1;
    i_req = 0;
    i_write = 0;
endtask

// Task to apply a read request
task apply_read_req(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(posedge i_clk);
    #1;
    i_req = 0;
    i_write = 0;
endtask

// Task to wait for ack
task wait_for_ack();
    wait(o_ack == 1);
    @(negedge i_clk);
    #1;
endtask

// Task to check ack_owed behavior
task check_ack_owed_set();
    // Scenario: Write request pushed while o_ack is low
    // This should set ack_owed_r internally
    // We verify by checking that o_ack is not asserted immediately
    // and that a subsequent ack is generated when buffer is processed
    
    // Ensure o_ack is low initially
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low at start of ack_owed_set test"); end
    end
    
    // Apply write request
    apply_write_req(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1234_5678, 16'hFFFF, 32'h0000_1000);
    
    // After request, o_ack should be low (write is buffered, not immediately acked)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write (ack_owed set)"); end
    end
    
    // Now process the buffer - set i_accepted to allow pop
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Wait for ack to be asserted (ack_owed should be cleared)
    wait_for_ack();
    
    // After ack, verify o_ack goes low again
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should return low after ack_owed cleared"); end
    end
endtask

task check_ack_owed_clear();
    // Scenario: ack_owed is set, then cleared when o_ack is asserted with no new request
    // This is essentially the same as the end of ack_owed_set test
    // We'll verify the clear behavior more explicitly
    
    // First, set up a write that will be buffered
    apply_write_req(128'h1111_2222_3333_4444_5555_6666_7777_8888, 16'h00FF, 32'h0000_2000);
    
    // Verify o_ack is low (ack_owed set)
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after buffering write in ack_owed_clear test"); end
    end
    
    // Process the buffer
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Wait for ack to be asserted
    wait_for_ack();
    
    // At this point, ack_owed should be cleared
    // Verify o_ack goes low after the ack cycle
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after ack_owed cleared"); end
    end
    
    // Now verify that a new write without processing doesn't immediately ack
    // This confirms ack_owed is properly managed
    apply_write_req(128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111, 16'h0F0F, 32'h0000_3000);
    
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low for second buffered write"); end
    end
    
    // Process second write
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    wait_for_ack();
    
    @(negedge i_clk);
    #1;
    if (o_ack !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] o_ack should be low after second ack_owed cleared"); end
    end
endtask

// Main test sequence
initial begin
    // Reset state
    @(negedge i_clk);
    #1;
    
    // Test 1: ack_owed_set
    test_id = 1;
    check_ack_owed_set();
    
    // Test 2: ack_owed_clear
    test_id = 2;
    check_ack_owed_clear();
    
    // All tests passed
    $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #100000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT =====
module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
    reg __req_done = 1'b0;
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
        
        // Wait for reset/initialization
        @(posedge i_clk);
        #1;
        
        // Test 1: output_direct_write - Empty buffer, write request
        test_direct_write();
        
        // Test 2: output_direct_read - Empty buffer, read request
        test_direct_read();
        
        // Test 3: output_from_buffer - Non-empty buffer, buffered write
        test_buffered_output();
        
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Test direct write output when buffer is empty
    task test_direct_write();
        // Apply write request
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
        i_be = 16'hA5A5;
        i_addr = 32'h1234_5678;
        
        // Sample outputs after combinational logic settles
        #1;
        check_outputs(i_wdata, i_write, i_addr, i_be, "direct write");
        
        // Complete the transaction
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to be empty
        repeat (2) @(posedge i_clk);
        #1;
    endtask
    
    // Task: Test direct read output when buffer is empty
    task test_direct_read();
        // Apply read request
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 0;
        i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
        i_be = 16'h0F0F;
        i_addr = 32'h8765_4321;
        
        // Sample outputs after combinational logic settles
        #1;
        // For read requests with empty buffer, o_be should be all ones
        check_outputs(i_wdata, i_write, i_addr, 16'hFFFF, "direct read");
        
        // Complete the transaction
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to be empty
        repeat (2) @(posedge i_clk);
        #1;
    endtask
    
    // Task: Test buffered output when buffer is non-empty
    task test_buffered_output();
        logic [127:0] buffered_wdata;
        logic [31:0] buffered_addr;
        logic [15:0] buffered_be;
        
        // First, fill the buffer with a write request
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
        i_be = 16'h3C3C;
        i_addr = 32'hDEAD_BEEF;
        
        // Store expected buffered values
        buffered_wdata = i_wdata;
        buffered_addr = i_addr;
        buffered_be = i_be;
        
        // Let the request be accepted
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        
        // Wait for buffer to be non-empty
        repeat (2) @(posedge i_clk);
        #1;
        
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
        repeat (3) @(posedge i_clk);
        #1;
    endtask
    
    // Task: Check output values
    task check_outputs(
        input [127:0] expected_wdata,
        input logic expected_write,
        input [31:0] expected_addr,
        input [15:0] expected_be,
        input string test_name
    );
        if (o_wdata !== expected_wdata) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata mismatch. Expected %h, got %h", 
                   test_name, expected_wdata, o_wdata); end
        end
        if (o_write !== expected_write) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected %b, got %b", 
                   test_name, expected_write, o_write); end
        end
        if (o_addr !== expected_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected %h, got %h", 
                   test_name, expected_addr, o_addr); end
        end
        if (o_be !== expected_be) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected %h, got %h", 
                   test_name, expected_be, o_be); end
        end
    endtask
    
endmodule

// ===== Requirement Group: REQ_VALID_OUTPUT_CONTROL =====
module tb_REQ_VALID_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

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

// Testbench control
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
    
    // Wait for reset/initialization
    @(posedge i_clk);
    #1;
    
    // Test 1: valid_with_buffered
    // Push a write request into buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_1000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with buffered request
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with buffered request"); end
    end
    
    // Test 2: valid_with_new_request
    // New request while buffer has space
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    i_be = 16'h0F0F;
    i_addr = 32'h0000_2000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with new request
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with new request"); end
    end
    
    // Test 3: valid_suppressed_waiting_rdata
    // Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_3000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high for read request
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted for read request"); end
    end
    
    // Accept the read request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Now we should be waiting for read data
    // Check o_valid is suppressed while waiting for rdata
    if (o_valid !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data"); end
    end
    
    // Provide read data
    i_rdata = 128'hABCD_EF01_2345_6789_ABCD_EF01_2345_6789;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read data valid, o_valid should be high again (if there are buffered requests)
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid"); end
    end
    
    // Test 4: valid_suppressed_waiting_rdata with buffered writes
    // Fill buffer with writes
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_4000;
    @(posedge i_clk);
    #1;
    
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h2222_3333_4444_5555_6666_7777_8888_9999;
    i_be = 16'hFFFF;
    i_addr = 32'h0000_5000;
    @(posedge i_clk);
    #1;
    
    // Now issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_6000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, o_valid should be suppressed
    if (o_valid !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with buffered writes"); end
    end
    
    // Complete the read
    i_rdata = 128'h0000_0000_0000_0000_0000_0000_0000_0000;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be high due to buffered writes
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid with buffered writes"); end
    end
    
    // Test 5: valid_suppressed_waiting_rdata with no buffered requests
    // Wait for all buffered writes to be processed
    // Process the two buffered writes
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // Now issue a read request with no buffered writes
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_7000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, o_valid should be suppressed
    if (o_valid !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with no buffered requests"); end
    end
    
    // Complete the read
    i_rdata = 128'h1234_5678_9ABC_DEF0_1234_5678_9ABC_DEF0;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be low (no pending requests)
    if (o_valid !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not low after all requests completed"); end
    end
    
    // Test 6: valid_with_new_request after buffer empty
    // Issue a new write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hFEDC_BA98_7654_3210_FEDC_BA98_7654_3210;
    i_be = 16'hAAAA;
    i_addr = 32'h0000_8000;
    @(posedge i_clk);
    #1;
    
    // Check o_valid is high with new request
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not asserted with new request after buffer empty"); end
    end
    
    // Test 7: valid_suppressed_waiting_rdata with new request during wait
    // Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_9000;
    @(posedge i_clk);
    #1;
    
    // Accept the read
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    
    // While waiting for read data, issue a new write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h0101_0202_0303_0404_0505_0606_0707_0808;
    i_be = 16'h00FF;
    i_addr = 32'h0000_A000;
    @(posedge i_clk);
    #1;
    
    // o_valid should still be suppressed while waiting for read data
    if (o_valid !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not suppressed while waiting for read data with new write request"); end
    end
    
    // Complete the read
    i_rdata = 128'hFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    
    // After read completes, o_valid should be high due to buffered write
    if (o_valid !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] o_valid not re-asserted after read data valid with new write request"); end
    end
    
    // Clean up
    i_req = 0;
    i_write = 0;
    
    // Wait a few cycles to ensure no unexpected behavior
    repeat (5) @(posedge i_clk);
    #1;
    
    $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;

// DUT signals
logic i_clk = 0;
logic i_req = 0;
logic i_write = 0;
logic [127:0] i_wdata = '0;
logic [15:0] i_be = '0;
logic [31:0] i_addr = '0;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted = 0;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata = '0;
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

// Test task: perform a read operation and check data forwarding
task do_read(input [127:0] expected_data, input string test_name);
    begin
        // Initialize for read
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h0000_1000;
        i_wdata = '0;
        i_be = '0;
        
        // Wait for request to be accepted
        @(posedge i_clk);
        #1;
        if (!o_valid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_valid not asserted for read request", test_name); end
        end
        
        // Accept the request
        @(negedge i_clk);
        i_accepted = 1;
        
        // Wait for ack
        @(posedge i_clk);
        #1;
        if (!o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not asserted after acceptance", test_name); end
        end
        
        // Deassert request and acceptance
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
        
        // Provide read data
        @(negedge i_clk);
        i_rdata = expected_data;
        i_rdata_valid = 1;
        
        // Check data forwarding
        @(posedge i_clk);
        #1;
        if (o_rdata !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_rdata mismatch. Expected %h, got %h", 
                   test_name, expected_data, o_rdata); end
        end
        
        // Clear read data valid
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = '0;
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] %s - o_ack not deasserted after read completion", test_name); end
        end
    end
endtask

// Main test sequence
initial begin
    // Wait for reset/initialization
    repeat (2) @(posedge i_clk);
    
    // Test 1: Valid zero read data
    do_read(128'h0000_0000_0000_0000_0000_0000_0000_0000, "valid_zero_read_data");
    
    // Test 2: Valid non-zero read data
    do_read(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, "valid_nonzero_read_data");
    
    // All tests passed
    $display("PASS: [REQ_READ_DATA_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
end

// Timeout watchdog
initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Test timeout"); end
end

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
    reg __req_done = 1'b0;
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

    // Test control
    int test_count = 0;

    // Task to apply a read request
    task apply_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 1;
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        @(negedge i_clk);
        i_rdata = data;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = 0;
    endtask

    // Task to check busy_reading_set scenario
    task check_busy_reading_set();
        $display("Checking busy_reading_set scenario...");
        
        // Apply read request
        apply_read_request(32'h0000_1000);
        
        // Check that o_valid is high and o_write is low (read request output)
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after read request"); end
        end
        if (o_write !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low for read request"); end
        end
        if (o_addr !== 32'h0000_1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch after read request"); end
        end
        
        // Verify the read request is accepted
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high for read request"); end
        end
        
        test_count++;
        $display("  busy_reading_set check passed");
    endtask

    // Task to check busy_reading_clear scenario
    task check_busy_reading_clear();
        $display("Checking busy_reading_clear scenario...");
        
        // Provide read data to complete the transaction
        provide_read_data(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF);
        
        // Check that o_rdata is correct
        @(posedge i_clk);
        #1;
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read data valid"); end
        end
        
        // Check that o_ack is high for read completion
        if (o_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read data valid"); end
        end
        
        // After read data valid, the busy_reading flag should be cleared
        // This means the module should be ready for new requests
        // Check that o_valid is low (no pending read)
        if (o_valid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion"); end
        end
        
        test_count++;
        $display("  busy_reading_clear check passed");
    endtask

    // Task to verify module is ready for new transactions
    task check_ready_for_new_transaction();
        $display("Checking module ready for new transaction...");
        
        // Apply a new read request to verify module is ready
        apply_read_request(32'h0000_2000);
        
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Module not ready for new read after busy_reading cleared"); end
        end
        if (o_addr !== 32'h0000_2000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] New read address mismatch"); end
        end
        
        // Complete this read
        provide_read_data(128'h0000_0000_0000_0000_0000_0000_0000_0000);
        
        test_count++;
        $display("  ready_for_new_transaction check passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (3) @(posedge i_clk);
        
        // Run test scenarios
        check_busy_reading_set();
        check_busy_reading_clear();
        check_ready_for_new_transaction();
        
        // All tests passed
        $display("PASS: [REQ_BUSY_READING_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WAIT_RDATA_VALID_STATE =====
module tb_REQ_WAIT_RDATA_VALID_STATE;
    reg __req_done = 1'b0;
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

    // Test control
    initial begin
        // Initialize inputs
        @(posedge i_clk);
        #1;
        
        // Test 1: wait_rdata_set - Read request accepted, wait for data
        $display("Test: wait_rdata_set");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h1000;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        // Check that o_valid is set and o_ack is not yet asserted
        if (o_valid !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set after read request accepted"); end
        if (o_ack !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack should not be set while waiting for read data"); end
        
        // Deassert request and accepted
        i_req = 0;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Verify still waiting for read data
        if (o_valid !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid cleared prematurely while waiting for read data"); end
        if (o_ack !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted before read data valid"); end
        
        // Test 2: wait_rdata_clear - Read data becomes valid
        $display("Test: wait_rdata_clear");
        i_rdata = 128'hDEADBEEF;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is asserted and o_valid is cleared
        if (o_ack !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted when read data valid"); end
        if (o_valid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read data valid"); end
        if (o_rdata !== 128'hDEADBEEF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect"); end
        
        // Deassert read data valid
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Verify state cleared
        if (o_ack !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not cleared after read completion"); end
        if (o_valid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not cleared after read completion"); end
        
        // Test 3: Back-to-back read requests
        $display("Test: back-to-back reads");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h2000;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        if (o_valid !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set for second read"); end
        
        // Complete first read
        i_rdata = 128'hCAFEBABE;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for second read completion"); end
        if (o_rdata !== 128'hCAFEBABE) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for second read"); end
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Test 4: Read request not accepted (i_accepted low)
        $display("Test: read not accepted");
        i_req = 1;
        i_write = 0;
        i_addr = 32'h3000;
        i_accepted = 0;
        @(posedge i_clk);
        #1;
        
        // Should not set wait state if not accepted
        if (o_valid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set when read not accepted"); end
        
        // Now accept the read
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        
        if (o_valid !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid not set when read accepted"); end
        
        // Complete the read
        i_rdata = 128'h12345678;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        
        if (o_ack !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack not asserted for delayed read"); end
        if (o_rdata !== 128'h12345678) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_rdata incorrect for delayed read"); end
        
        // Cleanup
        i_req = 0;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        // Test 5: Read data valid without request
        $display("Test: read data valid without request");
        i_rdata_valid = 1;
        i_rdata = 128'hFFFFFFFF;
        @(posedge i_clk);
        #1;
        
        // Should not affect state
        if (o_ack !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_ack asserted without read request"); end
        if (o_valid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid set without read request"); end
        
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        
        $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Monitor for unexpected behavior
    always @(posedge i_clk) begin
        // Add any additional monitoring if needed
    end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_WRITE_REQUEST_BUFFERING u_REQ_WRITE_REQUEST_BUFFERING();
    tb_REQ_BUFFER_POP_FORWARDING u_REQ_BUFFER_POP_FORWARDING();
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_ACK_OWED_MANAGEMENT u_REQ_ACK_OWED_MANAGEMENT();
    tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT();
    tb_REQ_VALID_OUTPUT_CONTROL u_REQ_VALID_OUTPUT_CONTROL();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();
    tb_REQ_WAIT_RDATA_VALID_STATE u_REQ_WAIT_RDATA_VALID_STATE();

    initial begin
        wait (u_REQ_WRITE_REQUEST_BUFFERING.__req_done && u_REQ_BUFFER_POP_FORWARDING.__req_done && u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_ACK_OWED_MANAGEMENT.__req_done && u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.__req_done && u_REQ_VALID_OUTPUT_CONTROL.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done && u_REQ_WAIT_RDATA_VALID_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
