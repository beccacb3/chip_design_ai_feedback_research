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

// Testbench control
int test_count = 0;
logic [127:0] expected_rdata;
logic expected_ack;
logic expected_valid;
logic expected_write;
logic [127:0] expected_wdata;
logic [15:0] expected_be;
logic [31:0] expected_addr;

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

// Task to reset all inputs and expected values
task reset_inputs();
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    expected_rdata = 0;
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 0;
    expected_be = 0;
    expected_addr = 0;
endtask

// Task to check outputs
task check_outputs(string test_name);
    if (o_ack !== expected_ack) begin
        $fatal(1, "FAIL: %s - o_ack mismatch. Expected %0d, got %0d", test_name, expected_ack, o_ack);
    end
    if (o_valid !== expected_valid) begin
        $fatal(1, "FAIL: %s - o_valid mismatch. Expected %0d, got %0d", test_name, expected_valid, o_valid);
    end
    if (o_write !== expected_write) begin
        $fatal(1, "FAIL: %s - o_write mismatch. Expected %0d, got %0d", test_name, expected_write, o_write);
    end
    if (o_wdata !== expected_wdata) begin
        $fatal(1, "FAIL: %s - o_wdata mismatch. Expected %0h, got %0h", test_name, expected_wdata, o_wdata);
    end
    if (o_be !== expected_be) begin
        $fatal(1, "FAIL: %s - o_be mismatch. Expected %0h, got %0h", test_name, expected_be, o_be);
    end
    if (o_addr !== expected_addr) begin
        $fatal(1, "FAIL: %s - o_addr mismatch. Expected %0h, got %0h", test_name, expected_addr, o_addr);
    end
    if (o_rdata !== expected_rdata) begin
        $fatal(1, "FAIL: %s - o_rdata mismatch. Expected %0h, got %0h", test_name, expected_rdata, o_rdata);
    end
endtask

// Task to apply a write request
task apply_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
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
task apply_read(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(posedge i_clk);
    #1;
    i_req = 0;
    i_write = 0;
endtask

// Task to accept a request and wait for DUT to process it
task accept_request();
    @(negedge i_clk);
    i_accepted = 1;
    @(posedge i_clk);
    #1;
    i_accepted = 0;
    // Wait for DUT to process acceptance and assert o_ack
    @(negedge i_clk);
    #1;
endtask

// Task to provide read data
task provide_read_data(input [127:0] rdata);
    @(negedge i_clk);
    i_rdata = rdata;
    i_rdata_valid = 1;
    @(posedge i_clk);
    #1;
    i_rdata_valid = 0;
    // Wait for DUT to process read data
    @(negedge i_clk);
    #1;
endtask

// Test 1: Direct write acceptance (buffer empty)
task test_direct_write();
    string test_name = "Direct write";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Set expected outputs for direct write (before acceptance)
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344;
    expected_be = 16'hFFFF;
    expected_addr = 32'h0000_1000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept the request
    accept_request();
    
    // After acceptance, ack should be high
    expected_ack = 1;
    check_outputs(test_name);
    
    // After acceptance, ack should go low
    expected_ack = 0;
    expected_valid = 0;
    #1;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 2: Direct read with data return
task test_direct_read();
    string test_name = "Direct read";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Set expected outputs for direct read
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 0;
    expected_be = 0;
    expected_addr = 32'h0000_2000;
    expected_rdata = 128'hA5A5_A5A5_5A5A_5A5A_1234_5678_9ABC_DEF0;
    
    apply_read(expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept the read request
    accept_request();
    
    // Provide read data
    provide_read_data(expected_rdata);
    
    // Check ack and rdata
    expected_ack = 1;
    check_outputs(test_name);
    
    // After ack, clear expected
    expected_ack = 0;
    expected_valid = 0;
    #1;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 3: Buffer write when not accepted
task test_buffered_write();
    string test_name = "Buffered write";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // First write - not accepted, should be buffered
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    expected_be = 16'h0F0F;
    expected_addr = 32'h0000_3000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Don't accept, apply second write
    expected_wdata = 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000;
    expected_be = 16'hF0F0;
    expected_addr = 32'h0000_4000;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Now accept first write
    accept_request();
    
    // Second write should now be output
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000;
    expected_be = 16'hF0F0;
    expected_addr = 32'h0000_4000;
    check_outputs(test_name);
    
    // Accept second write
    accept_request();
    
    expected_ack = 0;
    expected_valid = 0;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 4: Buffer full behavior
task test_buffer_full();
    string test_name = "Buffer full";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Fill buffer with two writes
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
    expected_be = 16'hFFFF;
    expected_addr = 32'h0000_5000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    expected_wdata = 128'h2222_3333_4444_5555_6666_7777_8888_9999;
    expected_be = 16'hAAAA;
    expected_addr = 32'h0000_6000;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Try third write - should not be accepted (buffer full)
    expected_ack = 0;
    expected_valid = 0;
    
    apply_write(128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0, 16'h5555, 32'h0000_7000);
    #1;
    check_outputs(test_name);
    
    // Accept first write
    accept_request();
    
    // Now third write should be accepted
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
    expected_be = 16'h5555;
    expected_addr = 32'h0000_7000;
    check_outputs(test_name);
    
    // Accept remaining writes
    accept_request();
    accept_request();
    
    expected_ack = 0;
    expected_valid = 0;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 5: Read during buffered writes
task test_read_with_buffered_writes();
    string test_name = "Read with buffered writes";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Buffer a write
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
    expected_be = 16'hFFFF;
    expected_addr = 32'h0000_8000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Now do a read - should be forwarded directly
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 0;
    expected_be = 0;
    expected_addr = 32'h0000_9000;
    expected_rdata = 128'hFEED_FACE_DEAD_BEEF_CAFE_F00D_1234_5678;
    
    apply_read(expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept read
    accept_request();
    
    // Provide read data
    provide_read_data(expected_rdata);
    
    expected_ack = 1;
    check_outputs(test_name);
    
    // After read completes, buffered write should be output
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
    expected_be = 16'hFFFF;
    expected_addr = 32'h0000_8000;
    expected_rdata = 0;
    #1;
    check_outputs(test_name);
    
    // Accept buffered write
    accept_request();
    
    expected_ack = 0;
    expected_valid = 0;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 6: Multiple back-to-back writes with delayed acceptance
task test_back_to_back_writes();
    string test_name = "Back-to-back writes";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Write 1
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h0000_0001_0000_0002_0000_0003_0000_0004;
    expected_be = 16'h00FF;
    expected_addr = 32'h0000_A000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Write 2 (buffered)
    expected_wdata = 128'h0000_0005_0000_0006_0000_0007_0000_0008;
    expected_be = 16'hFF00;
    expected_addr = 32'h0000_B000;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept write 1
    accept_request();
    
    // Write 2 should now be output
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h0000_0005_0000_0006_0000_0007_0000_0008;
    expected_be = 16'hFF00;
    expected_addr = 32'h0000_B000;
    check_outputs(test_name);
    
    // Accept write 2
    accept_request();
    
    expected_ack = 0;
    expected_valid = 0;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 7: Read data validity timing
task test_read_data_timing();
    string test_name = "Read data timing";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Issue read
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_wdata = 0;
    expected_be = 0;
    expected_addr = 32'h0000_C000;
    expected_rdata = 128'hCAFE_BABE_DEAD_BEEF_1234_5678_9ABC_DEF0;
    
    apply_read(expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept read
    accept_request();
    
    // Wait a few cycles before providing data
    repeat(3) @(posedge i_clk);
    #1;
    
    // Provide read data
    provide_read_data(expected_rdata);
    
    expected_ack = 1;
    check_outputs(test_name);
    
    // Clear
    expected_ack = 0;
    expected_valid = 0;
    #1;
    check_outputs(test_name);
    
    test_count++;
endtask

// Test 8: Write with byte enables
task test_write_byte_enables();
    string test_name = "Write byte enables";
    $display("Running test: %s", test_name);
    
    reset_inputs();
    @(negedge i_clk);
    
    // Write with specific byte enables
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h0102_0304_0506_0708_090A_0B0C_0D0E_0F10;
    expected_be = 16'h00FF;
    expected_addr = 32'h0000_D000;
    expected_rdata = 0;
    
    apply_write(expected_wdata, expected_be, expected_addr);
    #1;
    check_outputs(test_name);
    
    // Accept
    accept_request();
    
    expected_ack = 1;
    check_outputs(test_name);
    
    expected_ack = 0;
    expected_valid = 0;
    #1;
    check_outputs(test_name);
    
    test_count++;
endtask

// Main test sequence
initial begin
    reset_inputs();
    @(negedge i_clk);
    
    test_direct_write();
    test_direct_read();
    test_buffered_write();
    test_buffer_full();
    test_read_with_buffered_writes();
    test_back_to_back_writes();
    test_read_data_timing();
    test_write_byte_enables();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
