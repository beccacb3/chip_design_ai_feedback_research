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
integer errors = 0;

// Task to wait for clock edge
task wait_clk;
    @(posedge i_axi_clk);
    #1;
endtask

// Task to reset DUT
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
        repeat (2) @(posedge i_axi_clk);
        #1;
        i_axi_reset_n = 1;
        repeat (2) @(posedge i_axi_clk);
        #1;
    end
endtask

// Task to send AXI write address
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
        i_axi_awsize = 2; // 4 bytes
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        wait_clk;
        while (!o_axi_awready) wait_clk;
        i_axi_awvalid = 0;
        #1;
    end
endtask

// Task to send AXI write data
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
        #1;
    end
endtask

// Task to wait for WB transaction and respond
task wb_respond;
    input logic ack;
    input logic stall;
    input logic err;
    begin
        // Wait for WB transaction
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        i_wb_ack = ack;
        i_wb_stall = stall;
        i_wb_err = err;
        wait_clk;
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;
        #1;
    end
endtask

// Task to wait for B response
task wait_bresp;
    output [C_AXI_ID_WIDTH-1:0] bid;
    output [1:0] bresp;
    begin
        while (!o_axi_bvalid) wait_clk;
        bid = o_axi_bid;
        bresp = o_axi_bresp;
        i_axi_bready = 1;
        wait_clk;
        i_axi_bready = 0;
        #1;
    end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset;
    begin
        $display("Test: Reset [REQ_RESET]");
        reset_dut;
        
        // Check reset values
        if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_RESET]: cyc not cleared after reset");
        if (o_wb_stb !== 0) $fatal(1, "FAIL [REQ_RESET]: stb not cleared after reset");
        if (o_axi_awready !== 0) $fatal(1, "FAIL [REQ_RESET]: awready not cleared after reset");
        if (o_axi_wready !== 0) $fatal(1, "FAIL [REQ_RESET]: wready not cleared after reset");
        if (o_axi_bvalid !== 0) $fatal(1, "FAIL [REQ_RESET]: bvalid not cleared after reset");
        
        // Test reset during operation
        send_aw(1, 32'h1000, 8'd1, 2'b01);
        send_w(32'hDEADBEEF, 4'hF, 1'b1);
        
        // Assert reset
        i_axi_reset_n = 0;
        wait_clk;
        #1;
        if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_RESET]: cyc not cleared during reset");
        if (o_wb_stb !== 0) $fatal(1, "FAIL [REQ_RESET]: stb not cleared during reset");
        if (o_axi_awready !== 0) $fatal(1, "FAIL [REQ_RESET]: awready not cleared during reset");
        if (o_axi_wready !== 0) $fatal(1, "FAIL [REQ_RESET]: wready not cleared during reset");
        if (o_axi_bvalid !== 0) $fatal(1, "FAIL [REQ_RESET]: bvalid not cleared during reset");
        
        i_axi_reset_n = 1;
        wait_clk;
        #1;
        $display("  Reset test passed");
    end
endtask

// Test 2: AXI AW channel [REQ_AXI_AW_CHANNEL]
task test_aw_channel;
    begin
        $display("Test: AW Channel [REQ_AXI_AW_CHANNEL]");
        reset_dut;
        
        // Test AW handshake with non-zero burst
        send_aw(3, 32'h2000, 8'd2, 2'b01);
        if (o_axi_awready !== 1) $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: awready not asserted after handshake");
        
        // Test AW with zero burst length
        send_aw(4, 32'h3000, 8'd0, 2'b00);
        
        // Test AW backpressure (fill FIFO)
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(i, 32'h4000 + i*4, 8'd0, 2'b00);
        end
        // FIFO should be full now
        i_axi_awvalid = 1;
        i_axi_awaddr = 32'h5000;
        i_axi_awlen = 8'd0;
        wait_clk;
        #1;
        if (o_axi_awready !== 0) $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: awready asserted when FIFO full");
        i_axi_awvalid = 0;
        
        $display("  AW channel test passed");
    end
endtask

// Test 3: AXI W channel [REQ_AXI_W_CHANNEL]
task test_w_channel;
    begin
        $display("Test: W Channel [REQ_AXI_W_CHANNEL]");
        reset_dut;
        
        // Test W handshake
        send_aw(1, 32'h1000, 8'd1, 2'b01);
        send_w(32'h12345678, 4'hF, 1'b1);
        
        // Test W with zero data
        send_aw(2, 32'h2000, 8'd1, 2'b01);
        send_w(32'h00000000, 4'h0, 1'b1);
        
        // Test W backpressure (fill FIFO)
        send_aw(3, 32'h3000, 8'dF, 2'b01);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w(32'hA0000000 + i, 4'hF, (i == FIFO_DEPTH-1) ? 1'b1 : 1'b0);
        end
        // FIFO should be full now
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hB0000000;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1'b1;
        wait_clk;
        #1;
        if (o_axi_wready !== 0) $fatal(1, "FAIL [REQ_AXI_W_CHANNEL]: wready asserted when FIFO full");
        i_axi_wvalid = 0;
        
        $display("  W channel test passed");
    end
endtask

// Test 4: FIFO filling [REQ_FIFO_FILLING]
task test_fifo_filling;
    begin
        $display("Test: FIFO Filling [REQ_FIFO_FILLING]");
        reset_dut;
        
        // Test filling with increment
        send_aw(1, 32'h1000, 8'd3, 2'b01); // INCR burst, 4 beats
        send_w(32'h11111111, 4'hF, 1'b0);
        send_w(32'h22222222, 4'hF, 1'b0);
        send_w(32'h33333333, 4'hF, 1'b0);
        send_w(32'h44444444, 4'hF, 1'b1);
        
        // Check WB transaction starts
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        if (o_wb_addr !== 26'h1000) $fatal(1, "FAIL [REQ_FIFO_FILLING]: incorrect first address");
        if (o_wb_data !== 32'h11111111) $fatal(1, "FAIL [REQ_FIFO_FILLING]: incorrect first data");
        
        // Complete WB transactions
        for (int i = 0; i < 4; i++) begin
            wb_respond(1, 0, 0);
            if (i < 3) begin
                #1;
                if (o_wb_addr !== (26'h1000 + (i+1)*4)) $fatal(1, "FAIL [REQ_FIFO_FILLING]: incorrect address increment");
            end
        end
        
        $display("  FIFO filling test passed");
    end
endtask

// Test 5: WB transaction start [REQ_WB_TRANSACTION_START]
task test_wb_start;
    begin
        $display("Test: WB Transaction Start [REQ_WB_TRANSACTION_START]");
        reset_dut;
        
        // Send transaction
        send_aw(1, 32'h1000, 8'd0, 2'b00);
        send_w(32'hCAFEBABE, 4'hF, 1'b1);
        
        // Check WB signals
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        if (o_wb_addr !== 26'h1000) $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: incorrect address");
        if (o_wb_data !== 32'hCAFEBABE) $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: incorrect data");
        if (o_wb_sel !== 4'hF) $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: incorrect byte selects");
        
        // Complete transaction
        wb_respond(1, 0, 0);
        
        $display("  WB start test passed");
    end
endtask

// Test 6: WB transaction progress [REQ_WB_TRANSACTION_PROGRESS]
task test_wb_progress;
    begin
        $display("Test: WB Transaction Progress [REQ_WB_TRANSACTION_PROGRESS]");
        reset_dut;
        
        // Send multi-beat transaction
        send_aw(1, 32'h1000, 8'd2, 2'b01);
        send_w(32'h11111111, 4'hF, 1'b0);
        send_w(32'h22222222, 4'hF, 1'b0);
        send_w(32'h33333333, 4'hF, 1'b1);
        
        // Test stall
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        wb_respond(0, 1, 0); // Stall
        #1;
        if (o_wb_stb !== 1) $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: stb not held during stall");
        
        // Complete with ack
        wb_respond(1, 0, 0);
        #1;
        if (o_wb_addr !== 26'h1004) $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: address not advanced after ack");
        
        // Complete remaining beats
        wb_respond(1, 0, 0);
        wb_respond(1, 0, 0);
        
        // Check cycle deasserted
        #1;
        if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: cyc not deasserted after last beat");
        
        $display("  WB progress test passed");
    end
endtask

// Test 7: WB error handling [REQ_WB_ERROR_HANDLING]
task test_wb_error;
    begin
        $display("Test: WB Error Handling [REQ_WB_ERROR_HANDLING]");
        reset_dut;
        
        // Send transaction
        send_aw(1, 32'h1000, 8'd0, 2'b00);
        send_w(32'hDEADBEEF, 4'hF, 1'b1);
        
        // Wait for WB transaction and assert error
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        wb_respond(0, 0, 1); // Error
        
        // Check error response
        #1;
        if (o_wb_cyc !== 0) $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: cyc not deasserted after error");
        if (o_wb_stb !== 0) $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: stb not deasserted after error");
        
        // Check B response with error
        wait_bresp(o_axi_bid, o_axi_bresp);
        if (o_axi_bresp !== 2'b10) $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: incorrect error response");
        if (o_axi_bid !== 6'd1) $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: incorrect response ID");
        
        $display("  WB error test passed");
    end
endtask

// Test 8: AXI B channel [REQ_AXI_B_CHANNEL]
task test_b_channel;
    begin
        $display("Test: B Channel [REQ_AXI_B_CHANNEL]");
        reset_dut;
        
        // Test successful transaction
        send_aw(5, 32'h1000, 8'd0, 2'b00);
        send_w(32'h12345678, 4'hF, 1'b1);
        
        // Complete WB transaction
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        wb_respond(1, 0, 0);
        
        // Check B response
        wait_bresp(o_axi_bid, o_axi_bresp);
        if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: incorrect success response");
        if (o_axi_bid !== 6'd5) $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: incorrect response ID");
        
        // Test B backpressure
        send_aw(6, 32'h2000, 8'd0, 2'b00);
        send_w(32'h87654321, 4'hF, 1'b1);
        while (!(o_wb_cyc && o_wb_stb)) wait_clk;
        #1;
        wb_respond(1, 0, 0);
        
        // Don't accept B response
        while (!o_axi_bvalid) wait_clk;
        #1;
        if (o_axi_bvalid !== 1) $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: bvalid not asserted");
        
        // Now accept
        i_axi_bready = 1;
        wait_clk;
        i_axi_bready = 0;
        #1;
        
        $display("  B channel test passed");
    end
endtask

// Test 9: FIFO full backpressure [REQ_FIFO_FULL_BACKPRESSURE]
task test_fifo_backpressure;
    begin
        $display("Test: FIFO Full Backpressure [REQ_FIFO_FULL_BACKPRESSURE]");
        reset_dut;
        
        // Fill address FIFO
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(i, 32'h1000 + i*4, 8'd0, 2'b00);
        end
        
        // Check awready deasserted
        i_axi_awvalid = 1;
        i_axi_awaddr = 32'h2000;
        i_axi_awlen = 8'd0;
        wait_clk;
        #1;
        if (o_axi_awready !== 0) $fatal(1, "FAIL [REQ_FIFO_FULL_BACKPRESSURE]: awready asserted when FIFO full");
        i_axi_awvalid = 0;
        
        // Drain some transactions
        for (int i = 0; i < FIFO_DEPTH/2; i++) begin
            while (!(o_wb_cyc && o_wb_stb)) wait_clk;
            #1;
            wb_respond(1, 0, 0);
            wait_bresp(o_axi_bid, o_axi_bresp);
        end
        
        // Check awready reasserted
        i_axi_awvalid = 1;
        i_axi_awaddr = 32'h3000;
        i_axi_awlen = 8'd0;
        wait_clk;
        #1;
        if (o_axi_awready !== 1) $fatal(1, "FAIL [REQ_FIFO_FULL_BACKPRESSURE]: awready not asserted when space available");
        i_axi_awvalid = 0;
        
        $display("  FIFO backpressure test passed");
    end
endtask

// Main test sequence
initial begin
    $display("Starting AXI to Wishbone bridge tests...");
    
    test_reset();
    test_aw_channel();
    test_w_channel();
    test_fifo_filling();
    test_wb_start();
    test_wb_progress();
    test_wb_error();
    test_b_channel();
    test_fifo_backpressure();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $display("TIMEOUT: Testbench exceeded time limit");
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
