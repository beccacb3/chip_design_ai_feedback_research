`timescale 1ns/1ps

module tb_aximwr2wbsp;

// Parameters matching DUT defaults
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

// Task: reset DUT with proper timing
task reset_dut;
begin
    // Assert reset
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
    
    // Wait for reset to take effect
    repeat (3) @(posedge i_axi_clk);
    #1;
    
    // Check outputs while reset is still asserted
    if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_RESET]: cyc not cleared during reset");
    if (o_wb_stb !== 0) $fatal(1, "FAIL [REQ_RESET]: stb not cleared during reset");
    if (o_axi_bvalid !== 0) $fatal(1, "FAIL [REQ_RESET]: bvalid not cleared during reset");
    
    // Deassert reset
    i_axi_reset_n = 1;
    repeat (3) @(posedge i_axi_clk);
    #1;
    
    // Check outputs after reset release
    if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_RESET]: cyc not cleared after reset");
    if (o_wb_stb !== 0) $fatal(1, "FAIL [REQ_RESET]: stb not cleared after reset");
    if (o_axi_bvalid !== 0) $fatal(1, "FAIL [REQ_RESET]: bvalid not cleared after reset");
end
endtask

// Task: wait for rising edge with settle time
task wait_clk;
begin
    @(posedge i_axi_clk);
    #1;
end
endtask

// Task: AXI write address handshake with proper timing
task axi_aw_write;
    input [C_AXI_ID_WIDTH-1:0] id;
    input [C_AXI_ADDR_WIDTH-1:0] addr;
    input [7:0] len;
    input [2:0] size;
    input [1:0] burst;
    input expect_ready;
begin
    i_axi_awid = id;
    i_axi_awaddr = addr;
    i_axi_awlen = len;
    i_axi_awsize = size;
    i_axi_awburst = burst;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 1;
    
    // Wait for ready signal
    if (expect_ready) begin
        // Wait until awready is high
        wait (o_axi_awready);
        // Sample on the same clock edge where ready is observed
        @(posedge i_axi_clk);
        #1;
    end else begin
        // Check that awready is not asserted
        @(posedge i_axi_clk);
        #1;
        if (o_axi_awready) begin
            $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: awready asserted when not expected");
        end
    end
    
    i_axi_awvalid = 0;
    wait_clk();
end
endtask

// Task: AXI write data handshake with proper timing
task axi_w_write;
    input [C_AXI_DATA_WIDTH-1:0] data;
    input [C_AXI_DATA_WIDTH/8-1:0] strb;
    input last;
    input expect_ready;
begin
    i_axi_wdata = data;
    i_axi_wstrb = strb;
    i_axi_wlast = last;
    i_axi_wvalid = 1;
    
    // Wait for ready signal
    if (expect_ready) begin
        // Wait until wready is high
        wait (o_axi_wready);
        // Sample on the same clock edge where ready is observed
        @(posedge i_axi_clk);
        #1;
    end else begin
        // Check that wready is not asserted
        @(posedge i_axi_clk);
        #1;
        if (o_axi_wready) begin
            $fatal(1, "FAIL [REQ_AXI_W_CHANNEL]: wready asserted when not expected");
        end
    end
    
    i_axi_wvalid = 0;
    wait_clk();
end
endtask

// Task: Wishbone transaction with ack
task wb_ack_transaction;
    input [AW-1:0] expected_addr;
    input [C_AXI_DATA_WIDTH-1:0] expected_data;
    input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
begin
    // Wait for WB transaction to start
    wait (o_wb_cyc && o_wb_stb);
    #1;
    if (o_wb_addr !== expected_addr) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: WB addr mismatch. Expected %h, got %h", expected_addr, o_wb_addr);
    end
    if (o_wb_data !== expected_data) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: WB data mismatch. Expected %h, got %h", expected_data, o_wb_data);
    end
    if (o_wb_sel !== expected_sel) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: WB sel mismatch. Expected %h, got %h", expected_sel, o_wb_sel);
    end
    // Assert ack
    i_wb_ack = 1;
    wait_clk();
    i_wb_ack = 0;
    wait_clk();
end
endtask

// Task: Wishbone transaction with stall then ack
task wb_stall_ack_transaction;
    input [AW-1:0] expected_addr;
    input [C_AXI_DATA_WIDTH-1:0] expected_data;
    input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
begin
    wait (o_wb_cyc && o_wb_stb);
    #1;
    if (o_wb_addr !== expected_addr) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: WB addr mismatch during stall test");
    end
    if (o_wb_data !== expected_data) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: WB data mismatch during stall test");
    end
    if (o_wb_sel !== expected_sel) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: WB sel mismatch during stall test");
    end
    // Assert stall
    i_wb_stall = 1;
    wait_clk();
    if (!o_wb_stb) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: stb deasserted during stall");
    end
    i_wb_stall = 0;
    i_wb_ack = 1;
    wait_clk();
    i_wb_ack = 0;
    wait_clk();
end
endtask

// Task: Wishbone error transaction
task wb_err_transaction;
    input [AW-1:0] expected_addr;
    input [C_AXI_DATA_WIDTH-1:0] expected_data;
    input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
begin
    wait (o_wb_cyc && o_wb_stb);
    #1;
    if (o_wb_addr !== expected_addr) begin
        $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: WB addr mismatch during error test");
    end
    if (o_wb_data !== expected_data) begin
        $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: WB data mismatch during error test");
    end
    if (o_wb_sel !== expected_sel) begin
        $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: WB sel mismatch during error test");
    end
    i_wb_err = 1;
    wait_clk();
    i_wb_err = 0;
    wait_clk();
    if (o_wb_cyc || o_wb_stb) begin
        $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: WB cycle/strobe not deasserted after error");
    end
end
endtask

// Task: Check AXI response
task check_axi_response;
    input [C_AXI_ID_WIDTH-1:0] expected_id;
    input [1:0] expected_resp;
begin
    wait (o_axi_bvalid);
    #1;
    if (o_axi_bid !== expected_id) begin
        $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: Response ID mismatch. Expected %h, got %h", expected_id, o_axi_bid);
    end
    if (o_axi_bresp !== expected_resp) begin
        $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: Response code mismatch. Expected %h, got %h", expected_resp, o_axi_bresp);
    end
    i_axi_bready = 1;
    wait_clk();
    i_axi_bready = 0;
    wait_clk();
end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset;
begin
    $display("Test: Reset behavior");
    reset_dut();
    test_count++;
end
endtask

// Test 2: AXI AW channel with burst length zero [REQ_AXI_AW_CHANNEL]
task test_aw_burst_len_zero;
begin
    $display("Test: AW channel burst length zero");
    reset_dut();
    axi_aw_write(3, 32'h1000, 8'h00, 3'b010, 2'b01, 1);
    // No data expected, no WB transaction should start
    #20;
    if (o_wb_cyc || o_wb_stb) begin
        $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: WB transaction started for zero-length burst");
    end
    test_count++;
end
endtask

// Test 3: AXI AW channel with burst length non-zero [REQ_AXI_AW_CHANNEL]
task test_aw_burst_len_nonzero;
begin
    $display("Test: AW channel burst length non-zero");
    reset_dut();
    axi_aw_write(1, 32'h2000, 8'h02, 3'b010, 2'b01, 1);
    // Send data beats
    axi_w_write(32'hDEADBEEF, 4'hF, 0, 1);
    axi_w_write(32'hCAFEBABE, 4'hF, 1, 1);
    // Complete WB transactions
    wb_ack_transaction(26'h2000, 32'hDEADBEEF, 4'hF);
    wb_ack_transaction(26'h2004, 32'hCAFEBABE, 4'hF);
    // Check response
    check_axi_response(1, 2'b00);
    test_count++;
end
endtask

// Test 4: AXI W channel with zero data [REQ_AXI_W_CHANNEL]
task test_w_data_zero;
begin
    $display("Test: W channel zero data");
    reset_dut();
    axi_aw_write(2, 32'h3000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h00000000, 4'h0, 1, 1);
    wb_ack_transaction(26'h3000, 32'h00000000, 4'h0);
    check_axi_response(2, 2'b00);
    test_count++;
end
endtask

// Test 5: FIFO backpressure - fill address FIFO [REQ_FIFO_FULL_BACKPRESSURE]
task test_fifo_backpressure;
    integer i;
begin
    $display("Test: FIFO backpressure");
    reset_dut();
    // Fill address FIFO (depth 16)
    for (i = 0; i < FIFO_DEPTH; i++) begin
        axi_aw_write(i, 32'h4000 + (i*4), 8'h00, 3'b010, 2'b01, 1);
    end
    // Next AW should not be accepted
    axi_aw_write(16, 32'h5000, 8'h00, 3'b010, 2'b01, 0);
    test_count++;
end
endtask

// Test 6: Wishbone transaction with stall [REQ_WB_TRANSACTION_PROGRESS]
task test_wb_stall;
begin
    $display("Test: WB stall");
    reset_dut();
    axi_aw_write(4, 32'h6000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h12345678, 4'hF, 1, 1);
    wb_stall_ack_transaction(26'h6000, 32'h12345678, 4'hF);
    check_axi_response(4, 2'b00);
    test_count++;
end
endtask

// Test 7: Wishbone error handling [REQ_WB_ERROR_HANDLING]
task test_wb_error;
begin
    $display("Test: WB error");
    reset_dut();
    axi_aw_write(5, 32'h7000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h87654321, 4'hF, 1, 1);
    wb_err_transaction(26'h7000, 32'h87654321, 4'hF);
    check_axi_response(5, 2'b10); // SLVERR
    test_count++;
end
endtask

// Test 8: Multiple transactions with different IDs [REQ_AXI_B_CHANNEL]
task test_multiple_transactions;
begin
    $display("Test: Multiple transactions");
    reset_dut();
    // Transaction 1
    axi_aw_write(10, 32'h8000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h11111111, 4'hF, 1, 1);
    wb_ack_transaction(26'h8000, 32'h11111111, 4'hF);
    check_axi_response(10, 2'b00);
    
    // Transaction 2
    axi_aw_write(20, 32'h9000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h22222222, 4'hF, 1, 1);
    wb_ack_transaction(26'h9000, 32'h22222222, 4'hF);
    check_axi_response(20, 2'b00);
    test_count++;
end
endtask

// Test 9: Burst increment addressing [REQ_FIFO_FILLING]
task test_burst_increment;
begin
    $display("Test: Burst increment");
    reset_dut();
    axi_aw_write(7, 32'hA000, 8'h03, 3'b010, 2'b01, 1);
    axi_w_write(32'hAAAAAAAA, 4'hF, 0, 1);
    axi_w_write(32'hBBBBBBBB, 4'hF, 0, 1);
    axi_w_write(32'hCCCCCCCC, 4'hF, 0, 1);
    axi_w_write(32'hDDDDDDDD, 4'hF, 1, 1);
    
    wb_ack_transaction(26'hA000, 32'hAAAAAAAA, 4'hF);
    wb_ack_transaction(26'hA004, 32'hBBBBBBBB, 4'hF);
    wb_ack_transaction(26'hA008, 32'hCCCCCCCC, 4'hF);
    wb_ack_transaction(26'hA00C, 32'hDDDDDDDD, 4'hF);
    check_axi_response(7, 2'b00);
    test_count++;
end
endtask

// Test 10: Error state prevents new transactions [REQ_WB_ERROR_HANDLING]
task test_error_state;
begin
    $display("Test: Error state blocks new transactions");
    reset_dut();
    // First transaction with error
    axi_aw_write(8, 32'hB000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h11111111, 4'hF, 1, 1);
    wb_err_transaction(26'hB000, 32'h11111111, 4'hF);
    check_axi_response(8, 2'b10);
    
    // Second transaction should work after error cleared
    axi_aw_write(9, 32'hC000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h22222222, 4'hF, 1, 1);
    wb_ack_transaction(26'hC000, 32'h22222222, 4'hF);
    check_axi_response(9, 2'b00);
    test_count++;
end
endtask

// Test 11: AXI B channel backpressure [REQ_AXI_B_CHANNEL]
task test_b_backpressure;
begin
    $display("Test: B channel backpressure");
    reset_dut();
    axi_aw_write(11, 32'hD000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h33333333, 4'hF, 1, 1);
    wb_ack_transaction(26'hD000, 32'h33333333, 4'hF);
    
    // Don't accept response immediately
    #20;
    if (!o_axi_bvalid) begin
        $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: bvalid not asserted for pending response");
    end
    // Now accept
    i_axi_bready = 1;
    wait_clk();
    i_axi_bready = 0;
    wait_clk();
    if (o_axi_bvalid) begin
        $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: bvalid still asserted after bready");
    end
    test_count++;
end
endtask

// Test 12: Data FIFO backpressure [REQ_FIFO_FULL_BACKPRESSURE]
task test_data_fifo_backpressure;
    integer i;
begin
    $display("Test: Data FIFO backpressure");
    reset_dut();
    // Fill data FIFO
    for (i = 0; i < FIFO_DEPTH; i++) begin
        axi_aw_write(i, 32'hE000 + (i*4), 8'h01, 3'b010, 2'b01, 1);
        axi_w_write(32'h44444444 + i, 4'hF, 1, 1);
    end
    // Next data should not be accepted
    axi_w_write(32'h55555555, 4'hF, 1, 0);
    test_count++;
end
endtask

// Test 13: Wishbone cycle deassertion after last transfer [REQ_WB_TRANSACTION_PROGRESS]
task test_wb_cycle_end;
begin
    $display("Test: WB cycle end");
    reset_dut();
    axi_aw_write(12, 32'hF000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h66666666, 4'hF, 1, 1);
    wb_ack_transaction(26'hF000, 32'h66666666, 4'hF);
    #10;
    if (o_wb_cyc) begin
        $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: cyc not deasserted after last transfer");
    end
    check_axi_response(12, 2'b00);
    test_count++;
end
endtask

// Test 14: Non-zero ID response [REQ_AXI_B_CHANNEL]
task test_nonzero_id;
begin
    $display("Test: Non-zero ID response");
    reset_dut();
    axi_aw_write(63, 32'h10000, 8'h01, 3'b010, 2'b01, 1);
    axi_w_write(32'h77777777, 4'hF, 1, 1);
    wb_ack_transaction(26'h10000, 32'h77777777, 4'hF);
    check_axi_response(63, 2'b00);
    test_count++;
end
endtask

// Test 15: Concurrent AW and W handshakes [REQ_AXI_AW_CHANNEL][REQ_AXI_W_CHANNEL]
task test_concurrent_handshakes;
begin
    $display("Test: Concurrent handshakes");
    reset_dut();
    // Send AW and W simultaneously
    i_axi_awid = 13;
    i_axi_awaddr = 32'h11000;
    i_axi_awlen = 8'h01;
    i_axi_awsize = 3'b010;
    i_axi_awburst = 2'b01;
    i_axi_awvalid = 1;
    i_axi_wdata = 32'h88888888;
    i_axi_wstrb = 4'hF;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    
    // Wait for both ready signals
    wait (o_axi_awready && o_axi_wready);
    // Sample on the same clock edge
    @(posedge i_axi_clk);
    #1;
    
    i_axi_awvalid = 0;
    i_axi_wvalid = 0;
    wait_clk();
    wb_ack_transaction(26'h11000, 32'h88888888, 4'hF);
    check_axi_response(13, 2'b00);
    test_count++;
end
endtask

// Main test sequence
initial begin
    $display("Starting AXI to Wishbone bridge tests");
    
    test_reset();
    test_aw_burst_len_zero();
    test_aw_burst_len_nonzero();
    test_w_data_zero();
    test_fifo_backpressure();
    test_wb_stall();
    test_wb_error();
    test_multiple_transactions();
    test_burst_increment();
    test_error_state();
    test_b_backpressure();
    test_data_fifo_backpressure();
    test_wb_cycle_end();
    test_nonzero_id();
    test_concurrent_handshakes();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
