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
        .i_axi_wdata(i_axi_wdata),
        .i_axi_wstrb(i_axi_wstrb),
        .i_axi_wlast(i_axi_wlast),
        .i_axi_wvalid(i_axi_wvalid),
        .o_axi_wready(o_axi_wready),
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
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Test control
    integer test_count;
    integer error_count;
    
    // Task: Reset DUT
    task reset_dut();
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
            repeat (3) @(posedge i_axi_clk);
            #1;
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Wait for clock edge
    task wait_clk();
        begin
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Check reset state
    task check_reset_state();
        begin
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_RESET] FAIL: o_wb_cyc not cleared after reset");
            if (o_wb_stb !== 0) $fatal(1, "[REQ_RESET] FAIL: o_wb_stb not cleared after reset");
            if (o_axi_awready !== 1) $fatal(1, "[REQ_RESET] FAIL: o_axi_awready not high after reset");
            if (o_axi_wready !== 1) $fatal(1, "[REQ_RESET] FAIL: o_axi_wready not high after reset");
            if (o_axi_bvalid !== 0) $fatal(1, "[REQ_RESET] FAIL: o_axi_bvalid not low after reset");
        end
    endtask
    
    // Task: Send AXI write address with proper handshake
    task send_aw(input [C_AXI_ID_WIDTH-1:0] id, 
                 input [C_AXI_ADDR_WIDTH-1:0] addr,
                 input [7:0] len,
                 input [1:0] burst);
        begin
            i_axi_awid = id;
            i_axi_awaddr = addr;
            i_axi_awlen = len;
            i_axi_awburst = burst;
            i_axi_awvalid = 1;
            
            // Wait for handshake
            wait_clk();
            while (!o_axi_awready) wait_clk();
            
            // Deassert valid after capture
            i_axi_awvalid = 0;
            #1;
        end
    endtask
    
    // Task: Send AXI write data with proper handshake
    task send_w(input [C_AXI_DATA_WIDTH-1:0] data,
                input [C_AXI_DATA_WIDTH/8-1:0] strb,
                input last);
        begin
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            
            // Wait for handshake
            wait_clk();
            while (!o_axi_wready) wait_clk();
            
            // Deassert valid after capture
            i_axi_wvalid = 0;
            #1;
        end
    endtask
    
    // Task: Complete Wishbone transaction
    task wb_complete(input logic ack, input logic stall, input logic err);
        begin
            i_wb_ack = ack;
            i_wb_stall = stall;
            i_wb_err = err;
            wait_clk();
            i_wb_ack = 0;
            i_wb_stall = 0;
            i_wb_err = 0;
            #1;
        end
    endtask
    
    // Task: Check AXI response
    task check_bresp(input [C_AXI_ID_WIDTH-1:0] expected_id, input [1:0] expected_resp);
        begin
            integer timeout;
            timeout = 0;
            while (!o_axi_bvalid && timeout < 100) begin
                wait_clk();
                timeout = timeout + 1;
            end
            if (timeout >= 100) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: Timeout waiting for bvalid");
            if (o_axi_bid !== expected_id) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bID mismatch. Expected %0d, got %0d", expected_id, o_axi_bid);
            if (o_axi_bresp !== expected_resp) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp mismatch. Expected %0d, got %0d", expected_resp, o_axi_bresp);
            i_axi_bready = 1;
            wait_clk();
            i_axi_bready = 0;
            #1;
        end
    endtask
    
    // Test 1: Reset behavior
    task test_reset();
        begin
            $display("Test: Reset behavior");
            reset_dut();
            check_reset_state();
            
            // Test reset while active
            i_axi_awvalid = 1;
            i_axi_awaddr = 32'h1000;
            i_axi_awlen = 8'h02;
            i_axi_reset_n = 0;
            wait_clk();
            #1;
            check_reset_state();
            i_axi_reset_n = 1;
            wait_clk();
            #1;
        end
    endtask
    
    // Test 2: AXI AW channel basic
    task test_aw_channel();
        begin
            $display("Test: AXI AW channel");
            reset_dut();
            
            // Test aw handshake with non-zero burst
            send_aw(6'h01, 28'h0001000, 8'h02, 2'b01);
            if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready not high");
            
            // Test aw with zero burst length
            send_aw(6'h02, 28'h0002000, 8'h00, 2'b00);
            
            // Test aw with non-zero burst length
            send_aw(6'h03, 28'h0003000, 8'h01, 2'b01);
        end
    endtask
    
    // Test 3: AXI W channel basic
    task test_w_channel();
        begin
            $display("Test: AXI W channel");
            reset_dut();
            
            // Send address first
            send_aw(6'h01, 28'h0001000, 8'h02, 2'b01);
            
            // Send data beats
            send_w(32'hDEADBEEF, 4'hF, 0);
            send_w(32'h12345678, 4'hF, 1);
            
            if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready not high");
        end
    endtask
    
    // Test 4: FIFO filling behavior
    task test_fifo_filling();
        begin
            integer i;
            $display("Test: FIFO filling");
            reset_dut();
            
            // Send burst of 3 beats
            send_aw(6'h01, 28'h0001000, 8'h02, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 0);
            send_w(32'h33333333, 4'hF, 1);
            
            // Complete Wishbone transactions and check responses for each
            for (i = 0; i < 3; i = i + 1) begin
                wb_complete(1, 0, 0);
                check_bresp(6'h01, 2'b00);
            end
        end
    endtask
    
    // Test 5: Wishbone transaction start
    task test_wb_start();
        begin
            $display("Test: Wishbone transaction start");
            reset_dut();
            
            // Send single beat transaction
            send_aw(6'h01, 28'h0001000, 8'h00, 2'b00);
            send_w(32'hA5A5A5A5, 4'hF, 1);
            
            // Check Wishbone signals
            wait_clk();
            if (o_wb_cyc !== 1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: stb not asserted");
            if (o_wb_addr !== 26'h0001000) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: addr mismatch");
            if (o_wb_data !== 32'hA5A5A5A5) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: data mismatch");
            if (o_wb_sel !== 4'hF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: sel mismatch");
            
            // Complete transaction
            wb_complete(1, 0, 0);
            check_bresp(6'h01, 2'b00);
        end
    endtask
    
    // Test 6: Wishbone transaction progress with stall
    task test_wb_progress();
        begin
            $display("Test: Wishbone transaction progress");
            reset_dut();
            
            // Send burst of 2 beats
            send_aw(6'h01, 28'h0001000, 8'h01, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 1);
            
            // First transaction with stall
            wait_clk();
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb not asserted");
            wb_complete(0, 1, 0); // stall
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb not held during stall");
            wb_complete(1, 0, 0); // ack
            check_bresp(6'h01, 2'b00);
            
            // Second transaction
            wait_clk();
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb not asserted for second beat");
            wb_complete(1, 0, 0);
            check_bresp(6'h01, 2'b00);
            
            // Check cycle deasserted
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: cyc not deasserted after burst");
        end
    endtask
    
    // Test 7: Wishbone error handling
    task test_wb_error();
        begin
            $display("Test: Wishbone error handling");
            reset_dut();
            
            // Send single beat transaction
            send_aw(6'h01, 28'h0001000, 8'h00, 2'b00);
            send_w(32'h11111111, 4'hF, 1);
            
            // Error on Wishbone
            wait_clk();
            wb_complete(0, 0, 1);
            
            // Check error response
            check_bresp(6'h01, 2'b10);
            
            // Verify no new transaction starts while in error state
            send_aw(6'h02, 28'h0002000, 8'h00, 2'b00);
            send_w(32'h22222222, 4'hF, 1);
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: cyc asserted during error state");
            
            // Complete error response
            check_bresp(6'h02, 2'b10);
        end
    endtask
    
    // Test 8: AXI B channel with backpressure
    task test_b_channel();
        begin
            $display("Test: AXI B channel");
            reset_dut();
            
            // Send transaction
            send_aw(6'h01, 28'h0001000, 8'h00, 2'b00);
            send_w(32'h11111111, 4'hF, 1);
            
            // Complete Wishbone
            wb_complete(1, 0, 0);
            
            // Wait for bvalid
            wait_clk();
            if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
            
            // Don't accept response yet
            i_axi_bready = 0;
            wait_clk();
            if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not held");
            
            // Accept response
            i_axi_bready = 1;
            wait_clk();
            i_axi_bready = 0;
            #1;
            if (o_axi_bvalid !== 0) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not deasserted after accept");
        end
    endtask
    
    // Test 9: FIFO full backpressure
    task test_fifo_backpressure();
        begin
            integer i;
            $display("Test: FIFO full backpressure");
            reset_dut();
            
            // Fill address FIFO
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                send_aw(6'h01, 28'h0001000, 8'h00, 2'b00);
            end
            
            // Check awready deasserted
            i_axi_awvalid = 1;
            wait_clk();
            if (o_axi_awready !== 0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not deasserted when FIFO full");
            i_axi_awvalid = 0;
            
            // Complete one transaction to make space
            send_w(32'h11111111, 4'hF, 1);
            wb_complete(1, 0, 0);
            check_bresp(6'h01, 2'b00);
            
            // Check awready reasserted
            if (o_axi_awready !== 1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not reasserted after space available");
        end
    endtask
    
    // Test 10: Complex burst with increment
    task test_burst_increment();
        begin
            integer i;
            $display("Test: Burst increment");
            reset_dut();
            
            // Send burst of 4 beats with increment
            send_aw(6'h01, 28'h0001000, 8'h03, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 0);
            send_w(32'h33333333, 4'hF, 0);
            send_w(32'h44444444, 4'hF, 1);
            
            // Complete all Wishbone transactions and check responses
            for (i = 0; i < 4; i = i + 1) begin
                wait_clk();
                wb_complete(1, 0, 0);
                check_bresp(6'h01, 2'b00);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        test_reset();
        test_aw_channel();
        test_w_channel();
        test_fifo_filling();
        test_wb_start();
        test_wb_progress();
        test_wb_error();
        test_b_channel();
        test_fifo_backpressure();
        test_burst_increment();
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
