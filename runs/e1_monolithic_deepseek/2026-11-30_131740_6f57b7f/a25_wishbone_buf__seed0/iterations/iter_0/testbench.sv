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

// Task to reset all inputs
task reset_inputs();
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
endtask

// Task to apply a write request
task apply_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
endtask

// Task to apply a read request
task apply_read(input [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
endtask

// Task to check outputs
task check_outputs();
    if (o_ack !== expected_ack) begin
        $fatal(1, "FAIL: o_ack mismatch. Expected %0d, got %0d", expected_ack, o_ack);
    end
    if (o_valid !== expected_valid) begin
        $fatal(1, "FAIL: o_valid mismatch. Expected %0d, got %0d", expected_valid, o_valid);
    end
    if (o_write !== expected_write) begin
        $fatal(1, "FAIL: o_write mismatch. Expected %0d, got %0d", expected_write, o_write);
    end
    if (o_wdata !== expected_wdata) begin
        $fatal(1, "FAIL: o_wdata mismatch. Expected %h, got %h", expected_wdata, o_wdata);
    end
    if (o_be !== expected_be) begin
        $fatal(1, "FAIL: o_be mismatch. Expected %h, got %h", expected_be, o_be);
    end
    if (o_addr !== expected_addr) begin
        $fatal(1, "FAIL: o_addr mismatch. Expected %h, got %h", expected_addr, o_addr);
    end
    if (o_rdata !== expected_rdata) begin
        $fatal(1, "FAIL: o_rdata mismatch. Expected %h, got %h", expected_rdata, o_rdata);
    end
endtask

// Task to wait for ack
task wait_for_ack();
    int timeout;
    timeout = 0;
    while (!o_ack && timeout < 100) begin
        @(posedge i_clk);
        timeout++;
    end
    if (timeout >= 100) begin
        $fatal(1, "FAIL: Timeout waiting for ack");
    end
endtask

// Main test sequence
initial begin
    // Initialize
    reset_inputs();
    expected_rdata = 0;
    expected_ack = 0;
    expected_valid = 0;
    expected_write = 0;
    expected_wdata = 0;
    expected_be = 0;
    expected_addr = 0;
    
    // Wait for reset
    repeat (2) @(posedge i_clk);
    
    // Test 1: Direct write accepted immediately
    $display("Test 1: Direct write accepted");
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hDEADBEEF;
    expected_be = 16'hFFFF;
    expected_addr = 32'h1000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 2: Direct read with data return
    $display("Test 2: Direct read");
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_addr = 32'h2000;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Return read data
    i_rdata = 128'h123456789ABCDEF0;
    i_rdata_valid = 1;
    expected_rdata = i_rdata;
    expected_ack = 1;
    @(negedge i_clk);
    check_outputs();
    i_rdata_valid = 0;
    expected_ack = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 3: Buffer two writes when not accepted
    $display("Test 3: Buffer two writes");
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hAAAA;
    expected_be = 16'h00FF;
    expected_addr = 32'h3000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Second write while first not accepted
    expected_wdata = 128'hBBBB;
    expected_be = 16'hFF00;
    expected_addr = 32'h4000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Accept first write
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Accept second write
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 4: Buffer full behavior
    $display("Test 4: Buffer full");
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hCCCC;
    expected_be = 16'h0F0F;
    expected_addr = 32'h5000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Second write fills buffer
    expected_wdata = 128'hDDDD;
    expected_be = 16'hF0F0;
    expected_addr = 32'h6000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Third write should not be accepted (buffer full)
    expected_ack = 0;
    expected_valid = 0;
    apply_write(128'hEEEE, 16'hFFFF, 32'h7000);
    @(negedge i_clk);
    check_outputs();
    
    // Accept first buffered write
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Now third write can be accepted
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hEEEE;
    expected_be = 16'hFFFF;
    expected_addr = 32'h7000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Accept remaining writes
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 5: Read while write buffered
    $display("Test 5: Read while write buffered");
    // Buffer a write
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1111;
    expected_be = 16'hAAAA;
    expected_addr = 32'h8000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Issue read while write is buffered
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_addr = 32'h9000;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Accept read
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Return read data
    i_rdata = 128'hFEDCBA9876543210;
    i_rdata_valid = 1;
    expected_rdata = i_rdata;
    expected_ack = 1;
    @(negedge i_clk);
    check_outputs();
    i_rdata_valid = 0;
    expected_ack = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Accept buffered write
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 6: Back-to-back reads
    $display("Test 6: Back-to-back reads");
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_addr = 32'hA000;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Second read
    expected_addr = 32'hB000;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Return first read data
    i_rdata = 128'h0000000000000001;
    i_rdata_valid = 1;
    expected_rdata = i_rdata;
    expected_ack = 1;
    @(negedge i_clk);
    check_outputs();
    i_rdata_valid = 0;
    expected_ack = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Return second read data
    i_rdata = 128'h0000000000000002;
    i_rdata_valid = 1;
    expected_rdata = i_rdata;
    expected_ack = 1;
    @(negedge i_clk);
    check_outputs();
    i_rdata_valid = 0;
    expected_ack = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 7: Write with no byte enables
    $display("Test 7: Write with no byte enables");
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'hCAFEBABE;
    expected_be = 16'h0000;
    expected_addr = 32'hC000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 8: Write with single byte enable
    $display("Test 8: Write with single byte enable");
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h00000000000000FF;
    expected_be = 16'h0001;
    expected_addr = 32'hD000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    // Test 9: Read with no data return (timeout check)
    $display("Test 9: Read with no data return");
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_addr = 32'hE000;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Verify no ack without data
    repeat (5) @(posedge i_clk);
    if (o_ack !== 0) begin
        $fatal(1, "FAIL: Unexpected ack without read data");
    end
    test_count++;
    
    // Test 10: Mixed operations
    $display("Test 10: Mixed operations");
    // Write
    expected_ack = 1;
    expected_valid = 1;
    expected_write = 1;
    expected_wdata = 128'h1234;
    expected_be = 16'h00FF;
    expected_addr = 32'hF000;
    apply_write(expected_wdata, expected_be, expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Read while write pending
    expected_ack = 0;
    expected_valid = 1;
    expected_write = 0;
    expected_addr = 32'hF100;
    apply_read(expected_addr);
    @(negedge i_clk);
    check_outputs();
    
    // Accept read
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    expected_ack = 0;
    expected_valid = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Return read data
    i_rdata = 128'hABCD;
    i_rdata_valid = 1;
    expected_rdata = i_rdata;
    expected_ack = 1;
    @(negedge i_clk);
    check_outputs();
    i_rdata_valid = 0;
    expected_ack = 0;
    @(negedge i_clk);
    check_outputs();
    
    // Accept write
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    @(negedge i_clk);
    check_outputs();
    test_count++;
    
    $display("ALL TESTS PASSED");
    $display("Total tests executed: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
