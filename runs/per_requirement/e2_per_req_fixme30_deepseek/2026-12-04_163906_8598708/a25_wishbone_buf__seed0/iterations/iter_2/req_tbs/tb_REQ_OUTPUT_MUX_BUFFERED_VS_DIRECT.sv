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

// Testbench signals
logic [127:0] expected_wdata;
logic [15:0] expected_be;
logic [31:0] expected_addr;
logic expected_write;

// Task to apply a request
task apply_request(
    input logic write,
    input logic [127:0] wdata,
    input logic [15:0] be,
    input logic [31:0] addr
);
begin
    @(negedge i_clk);
    i_req = 1;
    i_write = write;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
end
endtask

// Task to check outputs
task check_outputs(
    input logic [127:0] exp_wdata,
    input logic [15:0] exp_be,
    input logic [31:0] exp_addr,
    input logic exp_write,
    input string scenario
);
begin
    @(negedge i_clk);
    if (o_wdata !== exp_wdata) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata mismatch. Expected %h, got %h", scenario, exp_wdata, o_wdata);
    end
    if (o_be !== exp_be) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected %h, got %h", scenario, exp_be, o_be);
    end
    if (o_addr !== exp_addr) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected %h, got %h", scenario, exp_addr, o_addr);
    end
    if (o_write !== exp_write) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected %b, got %b", scenario, exp_write, o_write);
    end
end
endtask

// Task to reset DUT state
task reset_dut;
begin
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;
    // Wait for reset to propagate
    repeat(2) @(negedge i_clk);
end
endtask

// Test scenario: output_direct_write
task test_output_direct_write;
begin
    $display("Testing output_direct_write...");
    reset_dut;
    
    // Apply a write request directly
    expected_wdata = 128'hDEAD_BEEF_CAFE_F00D_1234_5678_9ABC_DEF0;
    expected_be = 16'hA5A5;
    expected_addr = 32'h1234_5678;
    expected_write = 1;
    
    apply_request(1, expected_wdata, expected_be, expected_addr);
    
    // Check outputs reflect direct inputs (buffer empty)
    check_outputs(expected_wdata, expected_be, expected_addr, expected_write, "output_direct_write");
    
    // Complete the transaction
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
end
endtask

// Test scenario: output_direct_read
task test_output_direct_read;
begin
    $display("Testing output_direct_read...");
    reset_dut;
    
    // Apply a read request directly
    expected_wdata = 128'h0;
    expected_be = 16'hFFFF;  // All ones for read
    expected_addr = 32'hABCD_EF01;
    expected_write = 0;
    
    apply_request(0, 128'h0, 16'h0, expected_addr);
    
    // Check outputs reflect direct inputs with be = all ones
    check_outputs(expected_wdata, expected_be, expected_addr, expected_write, "output_direct_read");
    
    // Complete the read transaction
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    @(negedge i_clk);
    i_rdata_valid = 1;
    i_rdata = 128'h1234;
    @(negedge i_clk);
    i_rdata_valid = 0;
end
endtask

// Test scenario: output_from_buffer
task test_output_from_buffer;
    // Local variables declared at the beginning
    logic [127:0] buf_wdata;
    logic [15:0] buf_be;
    logic [31:0] buf_addr;
    logic [127:0] direct_wdata;
    logic [15:0] direct_be;
    logic [31:0] direct_addr;
begin
    $display("Testing output_from_buffer...");
    reset_dut;
    
    // First request: write that will be buffered
    buf_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    buf_be = 16'h0F0F;
    buf_addr = 32'h1111_2222;
    
    // Apply first write request (will be buffered)
    apply_request(1, buf_wdata, buf_be, buf_addr);
    
    // Don't accept yet, so it stays in buffer
    // Apply second request (direct write) while buffer is non-empty
    direct_wdata = 128'h9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000;
    direct_be = 16'hF0F0;
    direct_addr = 32'h3333_4444;
    
    apply_request(1, direct_wdata, direct_be, direct_addr);
    
    // Now buffer is non-empty, outputs should reflect buffered request
    check_outputs(buf_wdata, buf_be, buf_addr, 1, "output_from_buffer");
    
    // Accept the buffered request to pop it
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Now buffer should be empty, outputs should reflect direct request
    check_outputs(direct_wdata, direct_be, direct_addr, 1, "output_from_buffer_after_pop");
    
    // Complete the direct request
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
end
endtask

// Main test flow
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
    #20;
    
    // Run all test scenarios
    test_output_direct_write;
    test_output_direct_read;
    test_output_from_buffer;
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    $finish;
end

endmodule
