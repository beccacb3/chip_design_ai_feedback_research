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
    
    // Wait for reset/initialization
    @(posedge i_clk);
    #1;
    
    // Test 1: output_direct_write - buffer empty, write request
    test_direct_write();
    
    // Test 2: output_direct_read - buffer empty, read request
    test_direct_read();
    
    // Test 3: output_from_buffer - buffer non-empty, write request buffered
    test_output_from_buffer();
    
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    $finish;
end

// Task: Test direct write output when buffer is empty
task test_direct_write();
    // Drive write request
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEF_CAFEBABE_12345678_9ABCDEF0;
    i_be = 16'hA5A5;
    i_addr = 32'h12345678;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check outputs directly reflect inputs
    if (o_wdata !== i_wdata) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_wdata mismatch. Expected %h, got %h", i_wdata, o_wdata);
    end
    if (o_write !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_write not high");
    end
    if (o_addr !== i_addr) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_addr mismatch. Expected %h, got %h", i_addr, o_addr);
    end
    if (o_be !== i_be) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write: o_be mismatch. Expected %h, got %h", i_be, o_be);
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

// Task: Test direct read output when buffer is empty
task test_direct_read();
    // Drive read request
    @(negedge i_clk);
    i_req = 1;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'hABCDEF01;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check outputs - for read, o_write should be 0, o_be should be all ones
    if (o_write !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_write not low");
    end
    if (o_addr !== i_addr) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_addr mismatch. Expected %h, got %h", i_addr, o_addr);
    end
    if (o_be !== 16'hFFFF) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_be not all ones. Expected ffff, got %h", o_be);
    end
    if (o_wdata !== 128'h0) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct read: o_wdata should be 0");
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

// Task: Test output from buffer when buffer is non-empty
task test_output_from_buffer();
    logic [127:0] buffered_wdata;
    logic [15:0] buffered_be;
    logic [31:0] buffered_addr;
    
    // First, fill the buffer with a write request
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h11112222_33334444_55556666_77778888;
    i_be = 16'h0F0F;
    i_addr = 32'h55556666;
    i_accepted = 0;
    
    // Let the request be accepted and buffered
    @(posedge i_clk);
    #1;
    // Check that the request was accepted (o_ack should be high for buffered write)
    if (o_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer fill: o_ack not high");
    end
    
    // Store expected buffered values
    buffered_wdata = i_wdata;
    buffered_be = i_be;
    buffered_addr = i_addr;
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
    
    // Now drive a different request while buffer is non-empty
    @(negedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hAAAAAAAA_BBBBBBBB_CCCCCCCC_DDDDDDDD;
    i_be = 16'hF0F0;
    i_addr = 32'h77778888;
    i_accepted = 0;
    
    // Sample at next posedge
    @(posedge i_clk);
    #1;
    
    // Check that outputs reflect buffered request, not current input
    if (o_wdata !== buffered_wdata) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_wdata mismatch. Expected %h, got %h", buffered_wdata, o_wdata);
    end
    if (o_write !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_write not high");
    end
    if (o_addr !== buffered_addr) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_addr mismatch. Expected %h, got %h", buffered_addr, o_addr);
    end
    if (o_be !== buffered_be) begin
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Buffer output: o_be mismatch. Expected %h, got %h", buffered_be, o_be);
    end
    
    // Clear request
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_wdata = 128'h0;
    i_be = 16'h0;
    i_addr = 32'h0;
    @(posedge i_clk);
    #1;
endtask

endmodule
