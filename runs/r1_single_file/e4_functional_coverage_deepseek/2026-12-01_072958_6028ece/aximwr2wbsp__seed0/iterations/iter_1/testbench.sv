`timescale 1ns/1ps

module tb_aximwr2wbsp;

// Parameters
localparam C_AXI_ID_WIDTH = 6;
localparam C_AXI_DATA_WIDTH = 32;
localparam C_AXI_ADDR_WIDTH = 28;
localparam AW = 26;
localparam LGFIFO = 4;
localparam FIFO_DEPTH = 1 << LGFIFO;

// DUT signals
reg i_axi_clk;
reg i_axi_reset_n;
wire o_axi_awready;
reg [C_AXI_ID_WIDTH-1:0] i_axi_awid;
reg [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
reg [7:0] i_axi_awlen;
reg [2:0] i_axi_awsize;
reg [1:0] i_axi_awburst;
reg [0:0] i_axi_awlock;
reg [3:0] i_axi_awcache;
reg [2:0] i_axi_awprot;
reg [3:0] i_axi_awqos;
reg i_axi_awvalid;
wire o_axi_wready;
reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
reg i_axi_wlast;
reg i_axi_wvalid;
wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
wire [1:0] o_axi_bresp;
wire o_axi_bvalid;
reg i_axi_bready;
wire o_wb_cyc;
wire o_wb_stb;
wire [AW-1:0] o_wb_addr;
wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
reg i_wb_ack;
reg i_wb_stall;
reg i_wb_err;

// DUT instantiation
aximwr2wbsp #(
    .C_AXI_ID_WIDTH(C_AXI_ID_WIDTH),
    .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
    .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
    .AW(AW),
    .LGFIFO(LGFIFO)
) dut (
    .i_axi_clk(i_axi_clk),
    .i_axi_reset_n(i_axi_reset_n),
    .o_axi_awready(o_axi_awready),
    .i_axi_awid(i_axi_awid),
    .i_axi_awaddr(i_axi_awaddr),
    .i_axi_awlen(i_axi_awlen),
    .i_axi_awsize(i_axi_awsize),
    .i_axi_awburst(i_axi_awburst),
    .i_axi_awlock(i_axi_awlock),
    .i_axi_awcache(i_axi_awcache),
    .i_axi_awprot(i_axi_awprot),
    .i_axi_awqos(i_axi_awqos),
    .i_axi_awvalid(i_axi_awvalid),
    .o_axi_wready(o_axi_wready),
    .i_axi_wdata(i_axi_wdata),
    .i_axi_wstrb(i_axi_wstrb),
    .i_axi_wlast(i_axi_wlast),
    .i_axi_wvalid(i_axi_wvalid),
    .o_axi_bid(o_axi_bid),
    .o_axi_bresp(o_axi_bresp),
    .o_axi_bvalid(o_axi_bvalid),
    .i_axi_bready(i_axi_bready),
    .o_wb_cyc(o_wb_cyc),
    .o_wb_stb(o_wb_stb),
    .o_wb_addr(o_wb_addr),
    .o_wb_data(o_wb_data),
    .o_wb_sel(o_wb_sel),
    .i_wb_ack(i_wb_ack),
    .i_wb_stall(i_wb_stall),
    .i_wb_err(i_wb_err)
);

// Clock generation
initial i_axi_clk = 0;
always #5 i_axi_clk = ~i_axi_clk;

// Test control
integer test_count = 0;

// Task: Initialize all inputs
task init_inputs;
begin
    i_axi_reset_n = 0;
    i_axi_awid = 0;
    i_axi_awaddr = 0;
    i_axi_awlen = 0;
    i_axi_awsize = 0;
    i_axi_awburst = 0;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 0;
    i_axi_wdata = 0;
    i_axi_wstrb = 0;
    i_axi_wlast = 0;
    i_axi_wvalid = 0;
    i_axi_bready = 0;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;
end
endtask

// Task: Check reset state while reset is asserted
task check_reset_state;
begin
    // Check all outputs while reset is asserted
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_wb_cyc not 0");
    if (o_wb_stb !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_wb_stb not 0");
    if (o_axi_awready !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_axi_awready not 0");
    if (o_axi_wready !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_axi_wready not 0");
    if (o_axi_bvalid !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_axi_bvalid not 0");
    if (o_axi_bresp !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_axi_bresp not 0");
    if (o_axi_bid !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_axi_bid not 0");
    if (o_wb_addr !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_wb_addr not 0");
    if (o_wb_data !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_wb_data not 0");
    if (o_wb_sel !== 0) $fatal(1, "[REQ_RESET] reset_asserted: o_wb_sel not 0");
end
endtask

// Task: Reset DUT and verify reset state
task reset_dut;
begin
    init_inputs;
    i_axi_reset_n = 0;
    // Hold reset for 20 clock cycles to ensure full propagation
    repeat (20) @(posedge i_axi_clk);
    #1;
    check_reset_state;  // Check while reset is still asserted
    i_axi_reset_n = 1;
    repeat (5) @(posedge i_axi_clk);
    #1;
end
endtask

// Task: Wait for rising edge with small delay
task wait_clk;
begin
    @(posedge i_axi_clk);
    #1;
end
endtask

// Task: Send AXI write address
task send_aw;
    input [C_AXI_ID_WIDTH-1:0] id;
    input [C_AXI_ADDR_WIDTH-1:0] addr;
    input [7:0] len;
    input [1:0] burst;
begin
    i_axi_awid = id;
    i_axi_awaddr = addr;
    i_axi_awlen = len;
    i_axi_awburst = burst;
    i_axi_awvalid = 1;
    wait_clk;
    while (!o_axi_awready) wait_clk;
    i_axi_awvalid = 0;
    wait_clk;
end
endtask

// Task: Send AXI write data
task send_w;
    input [C_AXI_DATA_WIDTH-1:0] data;
    input [C_AXI_DATA_WIDTH/8-1:0] strb;
    input last;
begin
    i_axi_wdata = data;
    i_axi_wstrb = strb;
    i_axi_wlast = last;
    i_axi_wvalid = 1;
    wait_clk;
    while (!o_axi_wready) wait_clk;
    i_axi_wvalid = 0;
    wait_clk;
end
endtask

// Task: Complete Wishbone transaction
task wb_complete;
    input ack;
    input stall;
    input err;
begin
    i_wb_ack = ack;
    i_wb_stall = stall;
    i_wb_err = err;
    wait_clk;
    i_wb_ack = 0;
    i_wb_stall = 0;
    i_wb_err = 0;
end
endtask

// Test 1: Reset behavior
task test_reset;
begin
    $display("Test: Reset behavior");
    reset_dut;
    // Test reset release
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_RESET] reset_release: o_wb_cyc not 0");
    if (o_wb_stb !== 0) $fatal(1, "[REQ_RESET] reset_release: o_wb_stb not 0");
    test_count = test_count + 1;
end
endtask

// Test 2: AXI AW channel basic handshake
task test_aw_channel;
begin
    $display("Test: AXI AW channel");
    reset_dut;
    
    // Test aw_handshake with non-zero burst
    send_aw(3, 32'h1000, 8'd2, 2'b01);
    if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] aw_handshake: awready not asserted");
    
    // Test aw_burst_len_zero
    send_aw(4, 32'h2000, 8'd0, 2'b01);
    if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] aw_burst_len_zero: awready not asserted");
    
    // Test aw_burst_len_nonzero
    send_aw(5, 32'h3000, 8'd3, 2'b01);
    if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] aw_burst_len_nonzero: awready not asserted");
    
    // Test aw_fifo_not_full
    send_aw(6, 32'h4000, 8'd1, 2'b01);
    if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] aw_fifo_not_full: awready not asserted");
    
    // Test aw_backpressure - fill FIFO
    for (int i = 0; i < FIFO_DEPTH; i++) begin
        send_aw(i, 32'h5000 + i*4, 8'd0, 2'b01);
    end
    // FIFO should be full now, awready should be 0
    i_axi_awvalid = 1;
    i_axi_awid = 7;
    i_axi_awaddr = 32'h6000;
    i_axi_awlen = 0;
    i_axi_awburst = 2'b01;
    wait_clk;
    if (o_axi_awready !== 0) $fatal(1, "[REQ_AXI_AW_CHANNEL] aw_backpressure: awready should be 0 when FIFO full");
    i_axi_awvalid = 0;
    
    test_count = test_count + 1;
end
endtask

// Test 3: AXI W channel basic handshake
task test_w_channel;
begin
    $display("Test: AXI W channel");
    reset_dut;
    
    // Test w_handshake
    send_w(32'hDEADBEEF, 4'hF, 0);
    if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] w_handshake: wready not asserted");
    
    // Test w_data_nonzero
    send_w(32'h12345678, 4'hF, 0);
    if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] w_data_nonzero: wready not asserted");
    
    // Test w_data_zero
    send_w(32'h00000000, 4'h0, 0);
    if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] w_data_zero: wready not asserted");
    
    // Test w_fifo_not_full
    send_w(32'hA5A5A5A5, 4'hF, 0);
    if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] w_fifo_not_full: wready not asserted");
    
    // Test w_backpressure - fill FIFO
    for (int i = 0; i < FIFO_DEPTH; i++) begin
        send_w(32'h11111111 * i, 4'hF, 0);
    end
    // FIFO should be full now
    i_axi_wvalid = 1;
    i_axi_wdata = 32'h22222222;
    i_axi_wstrb = 4'hF;
    i_axi_wlast = 0;
    wait_clk;
    if (o_axi_wready !== 0) $fatal(1, "[REQ_AXI_W_CHANNEL] w_backpressure: wready should be 0 when FIFO full");
    i_axi_wvalid = 0;
    
    test_count = test_count + 1;
end
endtask

// Test 4: FIFO filling behavior
task test_fifo_filling;
begin
    $display("Test: FIFO filling");
    reset_dut;
    
    // Test filling_active with burst length 2
    send_aw(1, 32'h1000, 8'd2, 2'b01);
    send_w(32'hAAAAAAAA, 4'hF, 0);
    send_w(32'hBBBBBBBB, 4'hF, 1);
    
    // Test filling_last_beat - should clear filling flag
    // Send another burst
    send_aw(2, 32'h2000, 8'd1, 2'b01);
    send_w(32'hCCCCCCCC, 4'hF, 1);
    
    // Test filling_increment - address should increment
    // Check that Wishbone transaction starts with correct address
    wait_clk;
    if (o_wb_cyc !== 1) $fatal(1, "[REQ_FIFO_FILLING] filling_increment: cyc not asserted");
    if (o_wb_addr !== 26'h1000) $fatal(1, "[REQ_FIFO_FILLING] filling_increment: wrong address");
    
    // Complete first transaction
    wb_complete(1, 0, 0);
    wait_clk;
    if (o_wb_addr !== 26'h1004) $fatal(1, "[REQ_FIFO_FILLING] filling_increment: address not incremented");
    
    test_count = test_count + 1;
end
endtask

// Test 5: Wishbone transaction start
task test_wb_start;
begin
    $display("Test: Wishbone transaction start");
    reset_dut;
    
    // Test wb_start_condition - need both address and data
    send_aw(1, 32'h1000, 8'd0, 2'b01);
    wait_clk;
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_start_condition: cyc asserted without data");
    
    send_w(32'h12345678, 4'hF, 1);
    wait_clk;
    if (o_wb_cyc !== 1) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_start_condition: cyc not asserted");
    if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_stb_asserted: stb not asserted");
    if (o_wb_addr !== 26'h1000) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_addr_nonzero: wrong address");
    if (o_wb_data !== 32'h12345678) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_data_nonzero: wrong data");
    if (o_wb_sel !== 4'hF) $fatal(1, "[REQ_WB_TRANSACTION_START] wb_sel: wrong byte selects");
    
    test_count = test_count + 1;
end
endtask

// Test 6: Wishbone transaction progress
task test_wb_progress;
begin
    $display("Test: Wishbone transaction progress");
    reset_dut;
    
    // Setup transaction
    send_aw(1, 32'h1000, 8'd0, 2'b01);
    send_w(32'h12345678, 4'hF, 1);
    wait_clk;
    
    // Test wb_stall_active
    wb_complete(0, 1, 0);
    if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] wb_stall_active: stb not held");
    
    // Test wb_ack_received
    wb_complete(1, 0, 0);
    wait_clk;
    
    // Test wb_cycle_end - after ack, cycle should deassert
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end: cyc not deasserted");
    
    // Test wb_ack_after_strobe
    send_aw(2, 32'h2000, 8'd0, 2'b01);
    send_w(32'h87654321, 4'hF, 1);
    wait_clk;
    if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe: stb not asserted");
    wb_complete(1, 0, 0);
    wait_clk;
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe: cyc not deasserted");
    
    test_count = test_count + 1;
end
endtask

// Test 7: Wishbone error handling
task test_wb_error;
begin
    $display("Test: Wishbone error handling");
    reset_dut;
    
    // Test wb_err_during_stb
    send_aw(1, 32'h1000, 8'd0, 2'b01);
    send_w(32'h12345678, 4'hF, 1);
    wait_clk;
    wb_complete(0, 0, 1);
    wait_clk;
    if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] wb_err_during_stb: cyc not deasserted");
    if (o_wb_stb !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] wb_err_during_stb: stb not deasserted");
    
    // Check error response
    i_axi_bready = 1;
    wait_clk;
    if (o_axi_bvalid !== 1) $fatal(1, "[REQ_WB_ERROR_HANDLING] err_state_active: bvalid not asserted");
    if (o_axi_bresp !== 2'b10) $fatal(1, "[REQ_WB_ERROR_HANDLING] err_state_active: wrong bresp");
    i_axi_bready = 0;
    
    // Test err_state_clear - after response, should be able to start new transaction
    send_aw(2, 32'h2000, 8'd0, 2'b01);
    send_w(32'h87654321, 4'hF, 1);
    wait_clk;
    if (o_wb_cyc !== 1) $fatal(1, "[REQ_WB_ERROR_HANDLING] err_state_clear: cyc not asserted after error cleared");
    
    test_count = test_count + 1;
end
endtask

// Test 8: AXI B channel
task test_b_channel;
begin
    $display("Test: AXI B channel");
    reset_dut;
    
    // Test b_success
    send_aw(1, 32'h1000, 8'd0, 2'b01);
    send_w(32'h12345678, 4'hF, 1);
    wait_clk;
    wb_complete(1, 0, 0);
    wait_clk;
    
    i_axi_bready = 1;
    wait_clk;
    if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] b_handshake: bvalid not asserted");
    if (o_axi_bresp !== 2'b00) $fatal(1, "[REQ_AXI_B_CHANNEL] b_success: wrong bresp");
    if (o_axi_bid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] b_id_nonzero: wrong bid");
    i_axi_bready = 0;
    
    // Test b_backpressure
    send_aw(2, 32'h2000, 8'd0, 2'b01);
    send_w(32'h87654321, 4'hF, 1);
    wait_clk;
    wb_complete(1, 0, 0);
    wait_clk;
    // Don't accept response, should stay valid
    if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] b_backpressure: bvalid not held");
    
    // Test b_error
    send_aw(3, 32'h3000, 8'd0, 2'b01);
    send_w(32'h11111111, 4'hF, 1);
    wait_clk;
    wb_complete(0, 0, 1);
    wait_clk;
    i_axi_bready = 1;
    wait_clk;
    if (o_axi_bresp !== 2'b10) $fatal(1, "[REQ_AXI_B_CHANNEL] b_error: wrong bresp");
    i_axi_bready = 0;
    
    test_count = test_count + 1;
end
endtask

// Test 9: FIFO full backpressure
task test_fifo_backpressure;
begin
    $display("Test: FIFO full backpressure");
    reset_dut;
    
    // Test aw_fifo_full
    for (int i = 0; i < FIFO_DEPTH; i++) begin
        send_aw(i, 32'h1000 + i*4, 8'd0, 2'b01);
    end
    i_axi_awvalid = 1;
    i_axi_awid = 7;
    i_axi_awaddr = 32'h2000;
    i_axi_awlen = 0;
    i_axi_awburst = 2'b01;
    wait_clk;
    if (o_axi_awready !== 0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full: awready not 0");
    i_axi_awvalid = 0;
    
    // Test w_fifo_full
    for (int i = 0; i < FIFO_DEPTH; i++) begin
        send_w(32'h11111111 * i, 4'hF, 0);
    end
    i_axi_wvalid = 1;
    i_axi_wdata = 32'h22222222;
    i_axi_wstrb = 4'hF;
    i_axi_wlast = 0;
    wait_clk;
    if (o_axi_wready !== 0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full: wready not 0");
    i_axi_wvalid = 0;
    
    // Test aw_ready_when_space - drain some and check
    // Complete some transactions to free space
    for (int i = 0; i < FIFO_DEPTH/2; i++) begin
        wait_clk;
        if (o_wb_cyc) begin
            wb_complete(1, 0, 0);
        end
    end
    wait_clk;
    if (o_axi_awready !== 1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space: awready not 1");
    if (o_axi_wready !== 1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space: wready not 1");
    
    test_count = test_count + 1;
end
endtask

// Main test sequence
initial begin
    $display("Starting AXI to Wishbone bridge tests");
    
    test_reset;
    test_aw_channel;
    test_w_channel;
    test_fifo_filling;
    test_wb_start;
    test_wb_progress;
    test_wb_error;
    test_b_channel;
    test_fifo_backpressure;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Test timeout");
end

endmodule
