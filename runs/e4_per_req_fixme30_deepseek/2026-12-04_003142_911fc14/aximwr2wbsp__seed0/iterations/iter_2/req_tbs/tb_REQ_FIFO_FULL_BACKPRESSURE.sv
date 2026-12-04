`timescale 1ns/1ps

module tb_REQ_FIFO_FULL_BACKPRESSURE;

    // Parameters matching DUT defaults
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO; // 16 entries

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
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end

    // Test control variables
    integer i;
    integer aw_count;
    integer w_count;
    integer timeout_count;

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

    // Task: Send AXI write address with timeout
    task send_aw;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        begin
            i_axi_awid = 0;
            i_axi_awaddr = addr;
            i_axi_awlen = len;
            i_axi_awsize = size;
            i_axi_awburst = burst;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_awvalid = 1;
            timeout_count = 0;
            @(posedge i_axi_clk);
            // Wait for handshake with timeout
            while (!o_axi_awready) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for awready");
                end
                @(posedge i_axi_clk);
            end
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Send AXI write data with timeout
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            timeout_count = 0;
            @(posedge i_axi_clk);
            // Wait for handshake with timeout
            while (!o_axi_wready) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for wready");
                end
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Complete Wishbone transaction
    task wb_complete;
        begin
            // Wait for Wishbone cycle with timeout
            timeout_count = 0;
            while (!o_wb_cyc || !o_wb_stb) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for Wishbone cycle");
                end
                @(posedge i_axi_clk);
            end
            // Provide ack
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Wait for AXI response
    task wait_bresp;
        begin
            i_axi_bready = 1;
            timeout_count = 0;
            while (!o_axi_bvalid) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout waiting for bvalid");
                end
                @(posedge i_axi_clk);
            end
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask

    // Task: Drain one complete transaction (WB + response)
    task drain_transaction;
        begin
            wb_complete();
            wait_bresp();
        end
    endtask

    // Test 1: aw_fifo_full - Fill address FIFO and check awready deasserts
    task test_aw_fifo_full;
        begin
            $display("Starting test: aw_fifo_full");
            
            // Fill address FIFO until awready deasserts
            aw_count = 0;
            i_axi_awvalid = 1;
            i_axi_awid = 0;
            i_axi_awaddr = 32'h1000;
            i_axi_awlen = 0;
            i_axi_awsize = 2'b10;
            i_axi_awburst = 2'b01;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            
            // Keep sending addresses until awready deasserts
            while (o_axi_awready) begin
                @(posedge i_axi_clk);
                if (o_axi_awready && i_axi_awvalid) begin
                    aw_count = aw_count + 1;
                    i_axi_awaddr = 32'h1000 + (aw_count * 4);
                end
                if (aw_count >= FIFO_DEPTH * 2) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready never deasserted after many transactions");
                end
            end
            
            // Verify awready is deasserted
            if (o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full");
            end
            
            // Deassert valid
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
            
            // Send data for all pending addresses
            for (i = 0; i < aw_count; i = i + 1) begin
                send_w(32'hA5A5A5A5 + i, 4'hF, 1);
            end
            
            // Drain one transaction to make space
            drain_transaction();
            
            // Now should accept new address
            i_axi_awvalid = 1;
            i_axi_awaddr = 32'h2000;
            i_axi_awlen = 0;
            i_axi_awsize = 2'b10;
            i_axi_awburst = 2'b01;
            timeout_count = 0;
            @(posedge i_axi_clk);
            while (!o_axi_awready) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after space freed in FIFO");
                end
                @(posedge i_axi_clk);
            end
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
            
            $display("Test aw_fifo_full passed");
        end
    endtask

    // Test 2: w_fifo_full - Fill data FIFO and check wready deasserts
    task test_w_fifo_full;
        begin
            $display("Starting test: w_fifo_full");
            
            // Send address for a long burst
            send_aw(32'h3000, 8'h0F, 2'b10, 2'b01); // 16 beats
            
            // Fill data FIFO until wready deasserts
            w_count = 0;
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hA5A5A5A5;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 0;
            
            // Keep sending data until wready deasserts
            while (o_axi_wready) begin
                @(posedge i_axi_clk);
                if (o_axi_wready && i_axi_wvalid) begin
                    w_count = w_count + 1;
                    i_axi_wdata = 32'hA5A5A5A5 + w_count;
                end
                if (w_count >= FIFO_DEPTH * 2) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready never deasserted after many transactions");
                end
            end
            
            // Verify wready is deasserted
            if (o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full");
            end
            
            // Deassert valid
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            // Drain one transaction
            drain_transaction();
            
            // Now should accept new data
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hDEADBEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 0;
            timeout_count = 0;
            @(posedge i_axi_clk);
            while (!o_axi_wready) begin
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after space freed in FIFO");
                end
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            $display("Test w_fifo_full passed");
        end
    endtask

    // Test 3: aw_ready_when_space - Verify awready when FIFO has space
    task test_aw_ready_when_space;
        begin
            $display("Starting test: aw_ready_when_space");
            
            // After reset, FIFO should be empty and awready asserted
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when FIFO is empty");
            end
            
            // Send one transaction
            send_aw(32'h4000, 0, 2'b10, 2'b01);
            
            // Should still be ready (FIFO not full)
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when FIFO has space");
            end
            
            $display("Test aw_ready_when_space passed");
        end
    endtask

    // Test 4: w_ready_when_space - Verify wready when FIFO has space
    task test_w_ready_when_space;
        begin
            $display("Starting test: w_ready_when_space");
            
            // After reset, FIFO should be empty and wready asserted
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when FIFO is empty");
            end
            
            // Send address and one data beat
            send_aw(32'h5000, 0, 2'b10, 2'b01);
            send_w(32'h12345678, 4'hF, 1);
            
            // Should still be ready (FIFO not full)
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when FIFO has space");
            end
            
            $display("Test w_ready_when_space passed");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Run tests
        test_aw_ready_when_space();
        test_w_ready_when_space();
        test_aw_fifo_full();
        
        // Reset between tests
        reset_dut();
        test_w_fifo_full();
        
        // Drain remaining transactions
        timeout_count = 0;
        while (o_axi_bvalid || o_wb_cyc) begin
            if (o_wb_cyc && o_wb_stb) begin
                wb_complete();
            end
            if (o_axi_bvalid) begin
                wait_bresp();
            end
            timeout_count = timeout_count + 1;
            if (timeout_count > 1000) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout draining transactions");
            end
            @(posedge i_axi_clk);
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout");
    end

endmodule
