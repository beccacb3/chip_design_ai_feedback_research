`timescale 1ns/1ps

module tb_aximwr2wbsp;

// Parameters
localparam C_AXI_ID_WIDTH = 6;
localparam C_AXI_DATA_WIDTH = 32;
localparam C_AXI_ADDR_WIDTH = 28;
localparam AW = 26;
localparam LGFIFO = 4;
localparam DEPTH = 1 << LGFIFO;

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

// Testbench control
integer test_num = 0;
integer errors = 0;

// Task: Reset DUT
task reset_dut;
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
    repeat (5) @(posedge i_axi_clk);
    i_axi_reset_n = 1;
    repeat (2) @(posedge i_axi_clk);
end
endtask

// Task: Wait for AXI address ready
task wait_awready;
begin
    wait (o_axi_awready === 1);
    @(posedge i_axi_clk);
end
endtask

// Task: Wait for AXI write ready
task wait_wready;
begin
    wait (o_axi_wready === 1);
    @(posedge i_axi_clk);
end
endtask

// Task: Wait for Wishbone cycle
task wait_wb_cycle;
begin
    wait (o_wb_cyc === 1);
    @(posedge i_axi_clk);
end
endtask

// Task: Perform single AXI write transaction
task axi_write;
    input [C_AXI_ID_WIDTH-1:0] awid;
    input [C_AXI_ADDR_WIDTH-1:0] awaddr;
    input [7:0] awlen;
    input [2:0] awsize;
    input [1:0] awburst;
    input [C_AXI_DATA_WIDTH-1:0] wdata;
    input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    input wlast;
    input expect_error;
begin
    // Send address
    i_axi_awid = awid;
    i_axi_awaddr = awaddr;
    i_axi_awlen = awlen;
    i_axi_awsize = awsize;
    i_axi_awburst = awburst;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 1;
    
    // Send data
    i_axi_wdata = wdata;
    i_axi_wstrb = wstrb;
    i_axi_wlast = wlast;
    i_axi_wvalid = 1;
    
    // Wait for handshake
    fork
        wait_awready;
        wait_wready;
    join
    
    i_axi_awvalid = 0;
    i_axi_wvalid = 0;
    
    // Wait for Wishbone transaction
    wait_wb_cycle;
    
    // Check Wishbone signals
    if (o_wb_addr !== awaddr[AW-1:0]) begin
        $fatal(1, "FAIL: Wishbone address mismatch. Expected %h, got %h", awaddr[AW-1:0], o_wb_addr);
    end
    if (o_wb_data !== wdata) begin
        $fatal(1, "FAIL: Wishbone data mismatch. Expected %h, got %h", wdata, o_wb_data);
    end
    if (o_wb_sel !== wstrb) begin
        $fatal(1, "FAIL: Wishbone strobe mismatch. Expected %h, got %h", wstrb, o_wb_sel);
    end
    
    // Complete Wishbone transaction
    @(posedge i_axi_clk);
    i_wb_ack = 1;
    @(posedge i_axi_clk);
    i_wb_ack = 0;
    
    // Wait for AXI response
    wait (o_axi_bvalid === 1);
    if (o_axi_bid !== awid) begin
        $fatal(1, "FAIL: AXI response ID mismatch. Expected %h, got %h", awid, o_axi_bid);
    end
    if (expect_error) begin
        if (o_axi_bresp !== 2'b10) begin
            $fatal(1, "FAIL: Expected error response, got %b", o_axi_bresp);
        end
    end else begin
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: Expected OKAY response, got %b", o_axi_bresp);
        end
    end
    
    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
    @(posedge i_axi_clk);
end
endtask

// Task: Perform AXI burst write
task axi_burst_write;
    input [C_AXI_ID_WIDTH-1:0] awid;
    input [C_AXI_ADDR_WIDTH-1:0] awaddr;
    input [7:0] awlen;
    input [2:0] awsize;
    input [1:0] awburst;
    input [C_AXI_DATA_WIDTH-1:0] wdata [0:255];
    input [C_AXI_DATA_WIDTH/8-1:0] wstrb [0:255];
    input expect_error;
    integer i;
begin
    // Send address
    i_axi_awid = awid;
    i_axi_awaddr = awaddr;
    i_axi_awlen = awlen;
    i_axi_awsize = awsize;
    i_axi_awburst = awburst;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 1;
    
    // Send data beats
    for (i = 0; i <= awlen; i = i + 1) begin
        i_axi_wdata = wdata[i];
        i_axi_wstrb = wstrb[i];
        i_axi_wlast = (i == awlen) ? 1 : 0;
        i_axi_wvalid = 1;
        
        // Wait for handshake
        if (i == 0) begin
            fork
                wait_awready;
                wait_wready;
            join
            i_axi_awvalid = 0;
        end else begin
            wait_wready;
        end
    end
    i_axi_wvalid = 0;
    
    // Process Wishbone transactions
    for (i = 0; i <= awlen; i = i + 1) begin
        wait_wb_cycle;
        
        // Check Wishbone signals
        if (o_wb_addr !== (awaddr + i*4)) begin
            $fatal(1, "FAIL: Burst address mismatch at beat %0d. Expected %h, got %h", i, awaddr + i*4, o_wb_addr);
        end
        if (o_wb_data !== wdata[i]) begin
            $fatal(1, "FAIL: Burst data mismatch at beat %0d. Expected %h, got %h", i, wdata[i], o_wb_data);
        end
        if (o_wb_sel !== wstrb[i]) begin
            $fatal(1, "FAIL: Burst strobe mismatch at beat %0d. Expected %h, got %h", i, wstrb[i], o_wb_sel);
        end
        
        // Complete Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
    end
    
    // Wait for AXI response
    wait (o_axi_bvalid === 1);
    if (o_axi_bid !== awid) begin
        $fatal(1, "FAIL: AXI response ID mismatch. Expected %h, got %h", awid, o_axi_bid);
    end
    if (expect_error) begin
        if (o_axi_bresp !== 2'b10) begin
            $fatal(1, "FAIL: Expected error response, got %b", o_axi_bresp);
        end
    end else begin
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: Expected OKAY response, got %b", o_axi_bresp);
        end
    end
    
    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
    @(posedge i_axi_clk);
end
endtask

// Test 1: Basic single write
task test_single_write;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
begin
    test_num = test_num + 1;
    $display("Test %0d: Single write transaction", test_num);
    
    wdata = 32'hDEADBEEF;
    wstrb = 4'hF;
    
    axi_write(6'h01, 28'h0001000, 8'h00, 3'b010, 2'b01, wdata, wstrb, 1'b1, 0);
end
endtask

// Test 2: Single write with partial strobes
task test_partial_strobe;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
begin
    test_num = test_num + 1;
    $display("Test %0d: Single write with partial strobes", test_num);
    
    wdata = 32'hAABBCCDD;
    wstrb = 4'b1010;
    
    axi_write(6'h02, 28'h0002000, 8'h00, 3'b010, 2'b01, wdata, wstrb, 1'b1, 0);
end
endtask

// Test 3: Burst write (INCR)
task test_burst_incr;
    reg [C_AXI_DATA_WIDTH-1:0] wdata [0:255];
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb [0:255];
    integer i;
begin
    test_num = test_num + 1;
    $display("Test %0d: Burst write INCR", test_num);
    
    for (i = 0; i < 4; i = i + 1) begin
        wdata[i] = 32'h10000000 + i;
        wstrb[i] = 4'hF;
    end
    
    axi_burst_write(6'h03, 28'h0003000, 8'h03, 3'b010, 2'b01, wdata, wstrb, 0);
end
endtask

// Test 4: Burst write (WRAP)
task test_burst_wrap;
    reg [C_AXI_DATA_WIDTH-1:0] wdata [0:255];
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb [0:255];
    integer i;
begin
    test_num = test_num + 1;
    $display("Test %0d: Burst write WRAP", test_num);
    
    for (i = 0; i < 4; i = i + 1) begin
        wdata[i] = 32'h20000000 + i;
        wstrb[i] = 4'hF;
    end
    
    axi_burst_write(6'h04, 28'h0004000, 8'h03, 3'b010, 2'b10, wdata, wstrb, 0);
end
endtask

// Test 5: Error response
task test_error_response;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
begin
    test_num = test_num + 1;
    $display("Test %0d: Error response", test_num);
    
    wdata = 32'h12345678;
    wstrb = 4'hF;
    
    // Send AXI write
    i_axi_awid = 6'h05;
    i_axi_awaddr = 28'h0005000;
    i_axi_awlen = 8'h00;
    i_axi_awsize = 3'b010;
    i_axi_awburst = 2'b01;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 1;
    
    i_axi_wdata = wdata;
    i_axi_wstrb = wstrb;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    
    fork
        wait_awready;
        wait_wready;
    join
    
    i_axi_awvalid = 0;
    i_axi_wvalid = 0;
    
    // Wait for Wishbone transaction
    wait_wb_cycle;
    
    // Complete with error
    @(posedge i_axi_clk);
    i_wb_err = 1;
    @(posedge i_axi_clk);
    i_wb_err = 0;
    
    // Wait for AXI response
    wait (o_axi_bvalid === 1);
    if (o_axi_bid !== 6'h05) begin
        $fatal(1, "FAIL: AXI response ID mismatch. Expected %h, got %h", 6'h05, o_axi_bid);
    end
    if (o_axi_bresp !== 2'b10) begin
        $fatal(1, "FAIL: Expected error response, got %b", o_axi_bresp);
    end
    
    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
    @(posedge i_axi_clk);
end
endtask

// Test 6: Wishbone stall
task test_wb_stall;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
begin
    test_num = test_num + 1;
    $display("Test %0d: Wishbone stall", test_num);
    
    wdata = 32'hCAFEBABE;
    wstrb = 4'hF;
    
    // Send AXI write
    i_axi_awid = 6'h06;
    i_axi_awaddr = 28'h0006000;
    i_axi_awlen = 8'h00;
    i_axi_awsize = 3'b010;
    i_axi_awburst = 2'b01;
    i_axi_awlock = 0;
    i_axi_awcache = 0;
    i_axi_awprot = 0;
    i_axi_awqos = 0;
    i_axi_awvalid = 1;
    
    i_axi_wdata = wdata;
    i_axi_wstrb = wstrb;
    i_axi_wlast = 1;
    i_axi_wvalid = 1;
    
    fork
        wait_awready;
        wait_wready;
    join
    
    i_axi_awvalid = 0;
    i_axi_wvalid = 0;
    
    // Wait for Wishbone transaction
    wait_wb_cycle;
    
    // Assert stall for a few cycles
    i_wb_stall = 1;
    repeat (3) @(posedge i_axi_clk);
    i_wb_stall = 0;
    
    // Complete transaction
    @(posedge i_axi_clk);
    i_wb_ack = 1;
    @(posedge i_axi_clk);
    i_wb_ack = 0;
    
    // Wait for AXI response
    wait (o_axi_bvalid === 1);
    if (o_axi_bresp !== 2'b00) begin
        $fatal(1, "FAIL: Expected OKAY response, got %b", o_axi_bresp);
    end
    
    // Accept response
    i_axi_bready = 1;
    @(posedge i_axi_clk);
    i_axi_bready = 0;
    @(posedge i_axi_clk);
end
endtask

// Test 7: Multiple transactions back-to-back
task test_multiple_transactions;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    integer i;
begin
    test_num = test_num + 1;
    $display("Test %0d: Multiple back-to-back transactions", test_num);
    
    for (i = 0; i < 8; i = i + 1) begin
        wdata = 32'h30000000 + i;
        wstrb = 4'hF;
        axi_write(i, 28'h0007000 + i*4, 8'h00, 3'b010, 2'b01, wdata, wstrb, 1'b1, 0);
    end
end
endtask

// Test 8: FIFO overflow (large burst)
task test_fifo_overflow;
    reg [C_AXI_DATA_WIDTH-1:0] wdata [0:255];
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb [0:255];
    integer i;
begin
    test_num = test_num + 1;
    $display("Test %0d: Large burst to test FIFO", test_num);
    
    for (i = 0; i < 16; i = i + 1) begin
        wdata[i] = 32'h40000000 + i;
        wstrb[i] = 4'hF;
    end
    
    axi_burst_write(6'h08, 28'h0008000, 8'h0F, 3'b010, 2'b01, wdata, wstrb, 0);
end
endtask

// Test 9: Reset behavior
task test_reset;
begin
    test_num = test_num + 1;
    $display("Test %0d: Reset behavior", test_num);
    
    // Assert reset
    i_axi_reset_n = 0;
    repeat (3) @(posedge i_axi_clk);
    
    // Check outputs are deasserted
    if (o_axi_awready !== 0 && o_axi_awready !== 1) begin
        $fatal(1, "FAIL: awready not in valid state after reset");
    end
    if (o_axi_wready !== 0 && o_axi_wready !== 1) begin
        $fatal(1, "FAIL: wready not in valid state after reset");
    end
    if (o_axi_bvalid !== 0) begin
        $fatal(1, "FAIL: bvalid should be 0 after reset");
    end
    if (o_wb_cyc !== 0) begin
        $fatal(1, "FAIL: wb_cyc should be 0 after reset");
    end
    if (o_wb_stb !== 0) begin
        $fatal(1, "FAIL: wb_stb should be 0 after reset");
    end
    
    // Release reset
    i_axi_reset_n = 1;
    repeat (2) @(posedge i_axi_clk);
end
endtask

// Test 10: Different data widths and strobes
task test_data_widths;
    reg [C_AXI_DATA_WIDTH-1:0] wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] wstrb;
begin
    test_num = test_num + 1;
    $display("Test %0d: Different data widths and strobes", test_num);
    
    // Byte access
    wdata = 32'h000000AB;
    wstrb = 4'b0001;
    axi_write(6'h0A, 28'h000A000, 8'h00, 3'b000, 2'b01, wdata, wstrb, 1'b1, 0);
    
    // Half-word access
    wdata = 32'h0000CDEF;
    wstrb = 4'b0011;
    axi_write(6'h0B, 28'h000B000, 8'h00, 3'b001, 2'b01, wdata, wstrb, 1'b1, 0);
    
    // Word access
    wdata = 32'h12345678;
    wstrb = 4'b1111;
    axi_write(6'h0C, 28'h000C000, 8'h00, 3'b010, 2'b01, wdata, wstrb, 1'b1, 0);
end
endtask

// Main test sequence
initial begin
    $display("Starting AXI to Wishbone bridge tests");
    
    reset_dut;
    test_reset;
    test_single_write;
    test_partial_strobe;
    test_burst_incr;
    test_burst_wrap;
    test_error_response;
    test_wb_stall;
    test_multiple_transactions;
    test_fifo_overflow;
    test_data_widths;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
