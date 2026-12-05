`timescale 1ns/1ps

module tb_REQ_BUSY_READING_STATE;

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
int test_count = 0;

// Task to reset DUT state
task reset_dut();
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
    @(posedge i_clk);
    #1;
endtask

// Task to issue a read request
task issue_read_request(input [31:0] addr);
    @(posedge i_clk);
    #1;
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    i_accepted = 1; // Accept immediately
    @(posedge i_clk);
    #1;
    i_req = 0;
    i_accepted = 0;
endtask

// Task to provide read data
task provide_read_data(input [127:0] data);
    @(posedge i_clk);
    #1;
    i_rdata = data;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    i_rdata = 128'h0;
endtask

// Test 1: busy_reading_set - verify busy reading flag is set when read request is output
task test_busy_reading_set();
    $display("Starting test: busy_reading_set");
    
    reset_dut();
    
    // Issue a read request
    issue_read_request(32'h1000);
    
    // Check that o_valid is high and o_write is low (read request being output)
    if (o_valid !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after read request");
    end
    if (o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low for read request");
    end
    
    // Verify the address is correctly output
    if (o_addr !== 32'h1000) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch: expected 0x1000, got 0x%08h", o_addr);
    end
    
    // At this point, the module should be in busy reading state
    // We can verify this by checking that a new read request is not immediately accepted
    // (though this is internal state, we verify through behavior)
    
    test_count++;
    $display("Test busy_reading_set passed");
endtask

// Test 2: busy_reading_clear - verify busy reading flag is cleared when read data becomes valid
task test_busy_reading_clear();
    $display("Starting test: busy_reading_clear");
    
    reset_dut();
    
    // Issue a read request
    issue_read_request(32'h2000);
    
    // Verify read request is being output
    if (o_valid !== 1'b1 || o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read request not properly output");
    end
    
    // Provide read data
    provide_read_data(128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0);
    
    // Check that o_ack is high (read complete)
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read data valid");
    end
    
    // Check that o_rdata matches the provided data
    if (o_rdata !== 128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch: expected 0xDEADBEEF_CAFEBABE_12345678_9ABCDEF0, got 0x%032h", o_rdata);
    end
    
    // After read completes, the module should no longer be in busy reading state
    // Verify by checking that o_valid is low (no pending operation)
    @(posedge i_clk);
    #1;
    if (o_valid !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion");
    end
    
    test_count++;
    $display("Test busy_reading_clear passed");
endtask

// Test 3: Verify busy_reading_set with back-to-back reads
task test_busy_reading_back_to_back();
    $display("Starting test: busy_reading_back_to_back");
    
    reset_dut();
    
    // Issue first read request
    issue_read_request(32'h3000);
    
    // Verify first read is being output
    if (o_valid !== 1'b1 || o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] First read request not properly output");
    end
    
    // Complete first read
    provide_read_data(128'h11111111_22222222_33333333_44444444);
    
    // Check first read data
    if (o_rdata !== 128'h11111111_22222222_33333333_44444444) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] First read data mismatch");
    end
    
    // Issue second read request
    issue_read_request(32'h4000);
    
    // Verify second read is being output
    if (o_valid !== 1'b1 || o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Second read request not properly output");
    end
    
    // Complete second read
    provide_read_data(128'h55555555_66666666_77777777_88888888);
    
    // Check second read data
    if (o_rdata !== 128'h55555555_66666666_77777777_88888888) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Second read data mismatch");
    end
    
    test_count++;
    $display("Test busy_reading_back_to_back passed");
endtask

// Test 4: Verify busy_reading_set with delayed acceptance
task test_busy_reading_delayed_accept();
    $display("Starting test: busy_reading_delayed_accept");
    
    reset_dut();
    
    // Issue read request without immediate acceptance
    @(posedge i_clk);
    #1;
    i_req = 1;
    i_write = 0;
    i_addr = 32'h5000;
    i_accepted = 0; // Don't accept yet
    
    // Check that request is still pending
    @(posedge i_clk);
    #1;
    if (o_valid !== 1'b1 || o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read request not output while waiting for acceptance");
    end
    
    // Now accept the request
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_req = 0;
    i_accepted = 0;
    
    // Provide read data
    provide_read_data(128'hAAAAAAAA_BBBBBBBB_CCCCCCCC_DDDDDDDD);
    
    // Check read data
    if (o_rdata !== 128'hAAAAAAAA_BBBBBBBB_CCCCCCCC_DDDDDDDD) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read data mismatch after delayed acceptance");
    end
    
    test_count++;
    $display("Test busy_reading_delayed_accept passed");
endtask

// Test 5: Verify busy_reading_clear with multiple data valid cycles
task test_busy_reading_multiple_valid();
    $display("Starting test: busy_reading_multiple_valid");
    
    reset_dut();
    
    // Issue read request
    issue_read_request(32'h6000);
    
    // Provide read data with multiple valid cycles
    @(posedge i_clk);
    #1;
    i_rdata = 128'h12345678_9ABCDEF0_0FEDCBA9_87654321;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    // Keep valid high for another cycle
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    i_rdata = 128'h0;
    
    // Check that ack was generated
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read data valid");
    end
    
    // Check read data
    if (o_rdata !== 128'h12345678_9ABCDEF0_0FEDCBA9_87654321) begin
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read data mismatch with multiple valid cycles");
    end
    
    test_count++;
    $display("Test busy_reading_multiple_valid passed");
endtask

// Main test sequence
initial begin
    $display("Starting REQ_BUSY_READING_STATE tests");
    
    test_busy_reading_set();
    test_busy_reading_clear();
    test_busy_reading_back_to_back();
    test_busy_reading_delayed_accept();
    test_busy_reading_multiple_valid();
    
    $display("PASS: [REQ_BUSY_READING_STATE]");
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout");
end

endmodule
