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

// Testbench-local expected values
logic [127:0] buffered_wdata;
logic [15:0] buffered_be;
logic [31:0] buffered_addr;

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

// Helper task to drive a request
task drive_request(
    input logic req,
    input logic write,
    input logic [127:0] wdata,
    input logic [15:0] be,
    input logic [31:0] addr
);
    @(negedge i_clk);
    i_req = req;
    i_write = write;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
endtask

// Helper task to clear request
task clear_request;
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
endtask

// Helper task to sample and check outputs
task check_outputs(
    input logic [127:0] exp_wdata,
    input logic exp_write,
    input logic [31:0] exp_addr,
    input logic [15:0] exp_be,
    input string test_name
);
    @(posedge i_clk);
    #3; // Allow combinational logic to settle
    
    if (o_wdata !== exp_wdata) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_wdata mismatch. Expected %h, got %h", test_name, exp_wdata, o_wdata);
    end
    if (o_write !== exp_write) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_write mismatch. Expected %b, got %b", test_name, exp_write, o_write);
    end
    if (o_addr !== exp_addr) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_addr mismatch. Expected %h, got %h", test_name, exp_addr, o_addr);
    end
    if (o_be !== exp_be) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] %s: o_be mismatch. Expected %h, got %h", test_name, exp_be, o_be);
    end
endtask

// Testbench control
initial begin
    // Initialize inputs
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    i_accepted = 0;
    i_rdata = 128'h0;
    i_rdata_valid = 0;
    
    // Wait for initial state
    @(posedge i_clk);
    #3;
    
    // Test 1: output_direct_write - buffer empty, write request
    drive_request(1, 1, 128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0, 16'hA5A5, 32'h12345678);
    check_outputs(128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0, 1'b1, 32'h12345678, 16'hA5A5, "Direct write");
    clear_request;
    @(posedge i_clk);
    #3;
    
    // Test 2: output_direct_read - buffer empty, read request
    drive_request(1, 0, 128'h0, 16'h0, 32'hABCDEF01);
    check_outputs(128'h0, 1'b0, 32'hABCDEF01, 16'hFFFF, "Direct read");
    clear_request;
    @(posedge i_clk);
    #3;
    
    // Test 3: output_from_buffer - buffer non-empty, write request buffered
    // First, fill the buffer with a write request
    drive_request(1, 1, 128'h11112222_33334444_55556666_77778888, 16'h0F0F, 32'h55556666);
    @(posedge i_clk);
    #3;
    
    // Verify the write was accepted and buffered
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer fill: o_ack not high");
    end
    
    // Store expected buffered values
    buffered_wdata = 128'h11112222_33334444_55556666_77778888;
    buffered_be = 16'h0F0F;
    buffered_addr = 32'h55556666;
    
    // Clear request
    clear_request;
    @(posedge i_clk);
    #3;
    
    // Now drive a different request while buffer is non-empty
    drive_request(1, 1, 128'hAAAAAAAA_BBBBBBBB_CCCCCCCC_DDDDDDDD, 16'hF0F0, 32'h77778888);
    check_outputs(buffered_wdata, 1'b1, buffered_addr, buffered_be, "Buffer output");
    clear_request;
    
    // Wait for buffer to drain
    @(posedge i_clk);
    #3;
    @(posedge i_clk);
    #3;
    
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    $finish;
end

endmodule
