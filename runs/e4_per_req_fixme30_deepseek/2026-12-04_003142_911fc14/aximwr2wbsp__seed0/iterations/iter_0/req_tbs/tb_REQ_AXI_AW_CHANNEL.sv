`timescale 1ns/1ps

module tb_REQ_AXI_AW_CHANNEL;
    // Parameters matching DUT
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
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Test variables
    integer aw_handshakes;
    integer expected_fifo_count;
    integer test_id;
    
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
            @(posedge i_axi_clk);
            #1;
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Wait for awready
    task wait_for_awready;
        begin
            integer timeout;
            timeout = 0;
            while (!o_axi_awready && timeout < 100) begin
                @(posedge i_axi_clk);
                #1;
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Timeout waiting for awready");
            end
        end
    endtask
    
    // Task: Perform AW handshake
    task do_aw_handshake;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        begin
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
            
            // Wait for handshake
            wait_for_awready;
            @(posedge i_axi_clk);
            #1;
            
            // Check handshake occurred
            if (!(o_axi_awready && i_axi_awvalid)) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake not completed");
            end
            
            i_axi_awvalid = 0;
            aw_handshakes = aw_handshakes + 1;
            expected_fifo_count = expected_fifo_count + 1;
        end
    endtask
    
    // Task: Check FIFO not overflowed (indirectly via awready behavior)
    task check_fifo_not_overflow;
        begin
            // After filling FIFO, awready should be deasserted
            if (expected_fifo_count >= FIFO_DEPTH) begin
                if (o_axi_awready) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready asserted when FIFO should be full");
                end
            end
        end
    endtask
    
    // Test 1: Basic AW handshake
    task test_aw_handshake;
        begin
            $display("Testing AW handshake...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            
            // Single transaction with non-zero burst
            do_aw_handshake(3, 32'h00001000, 8'd3, 3'd2, 2'b01);
            
            // Verify awready deasserted after handshake
            @(posedge i_axi_clk);
            #1;
            if (o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready still asserted after handshake");
            end
            
            // Complete the transaction to free FIFO
            // Send write data
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hDEADBEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_wvalid = 0;
            
            // Wait for Wishbone transaction
            @(posedge i_axi_clk);
            #1;
            if (o_wb_cyc && o_wb_stb) begin
                i_wb_ack = 1;
                @(posedge i_axi_clk);
                #1;
                i_wb_ack = 0;
            end
            
            // Check response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No write response generated");
            end
            if (o_axi_bid !== 3) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID: expected 3, got %0d", o_axi_bid);
            end
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BRESP: expected OKAY");
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
        end
    endtask
    
    // Test 2: AW burst length zero
    task test_aw_burst_len_zero;
        begin
            $display("Testing AW burst length zero...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            
            // Transaction with zero burst length
            do_aw_handshake(1, 32'h00002000, 8'd0, 3'd2, 2'b01);
            
            // Should still accept and generate response
            @(posedge i_axi_clk);
            #1;
            
            // Wait for response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No response for zero-length burst");
            end
            if (o_axi_bid !== 1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID for zero-length burst");
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
        end
    endtask
    
    // Test 3: AW burst length non-zero
    task test_aw_burst_len_nonzero;
        begin
            $display("Testing AW burst length non-zero...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            
            // Transaction with non-zero burst length
            do_aw_handshake(2, 32'h00003000, 8'd4, 3'd2, 2'b01);
            
            // Send all write data
            for (integer i = 0; i < 5; i++) begin
                i_axi_wvalid = 1;
                i_axi_wdata = 32'hA0000000 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == 4) ? 1 : 0;
                @(posedge i_axi_clk);
                #1;
            end
            i_axi_wvalid = 0;
            
            // Complete Wishbone transactions
            repeat (5) begin
                @(posedge i_axi_clk);
                #1;
                if (o_wb_cyc && o_wb_stb) begin
                    i_wb_ack = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_wb_ack = 0;
                end
            end
            
            // Check response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No response for non-zero burst");
            end
            if (o_axi_bid !== 2) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID for non-zero burst");
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
        end
    endtask
    
    // Test 4: AW FIFO not full
    task test_aw_fifo_not_full;
        begin
            $display("Testing AW FIFO not full...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            
            // Fill FIFO with transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                do_aw_handshake(i, 32'h00004000 + (i*4), 8'd1, 3'd2, 2'b01);
            end
            
            // Check awready is deasserted (FIFO full)
            @(posedge i_axi_clk);
            #1;
            if (o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready asserted when FIFO should be full");
            end
            
            // Complete all transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                // Send write data
                i_axi_wvalid = 1;
                i_axi_wdata = 32'hB0000000 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = 1;
                @(posedge i_axi_clk);
                #1;
                i_axi_wvalid = 0;
                
                // Complete Wishbone transaction
                @(posedge i_axi_clk);
                #1;
                if (o_wb_cyc && o_wb_stb) begin
                    i_wb_ack = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_wb_ack = 0;
                end
                
                // Accept response
                @(posedge i_axi_clk);
                #1;
                if (o_axi_bvalid) begin
                    i_axi_bready = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_axi_bready = 0;
                end
            end
            expected_fifo_count = 0;
        end
    endtask
    
    // Test 5: AW backpressure
    task test_aw_backpressure;
        begin
            $display("Testing AW backpressure...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            
            // Fill FIFO to capacity
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                do_aw_handshake(i, 32'h00005000 + (i*4), 8'd1, 3'd2, 2'b01);
            end
            
            // Try to send another transaction - should not be accepted
            i_axi_awid = FIFO_DEPTH;
            i_axi_awaddr = 32'h00005000 + (FIFO_DEPTH*4);
            i_axi_awlen = 8'd1;
            i_axi_awsize = 3'd2;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            
            @(posedge i_axi_clk);
            #1;
            
            // Check that handshake did not occur
            if (o_axi_awready && i_axi_awvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake occurred when FIFO full");
            end
            
            i_axi_awvalid = 0;
            
            // Complete one transaction to free space
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hC0000000;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_wvalid = 0;
            
            @(posedge i_axi_clk);
            #1;
            if (o_wb_cyc && o_wb_stb) begin
                i_wb_ack = 1;
                @(posedge i_axi_clk);
                #1;
                i_wb_ack = 0;
            end
            
            @(posedge i_axi_clk);
            #1;
            if (o_axi_bvalid) begin
                i_axi_bready = 1;
                @(posedge i_axi_clk);
                #1;
                i_axi_bready = 0;
            end
            expected_fifo_count = expected_fifo_count - 1;
            
            // Now try handshake again - should succeed
            do_aw_handshake(FIFO_DEPTH, 32'h00005000 + (FIFO_DEPTH*4), 8'd1, 3'd2, 2'b01);
            
            // Cleanup remaining transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                i_axi_wvalid = 1;
                i_axi_wdata = 32'hD0000000 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = 1;
                @(posedge i_axi_clk);
                #1;
                i_axi_wvalid = 0;
                
                @(posedge i_axi_clk);
                #1;
                if (o_wb_cyc && o_wb_stb) begin
                    i_wb_ack = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_wb_ack = 0;
                end
                
                @(posedge i_axi_clk);
                #1;
                if (o_axi_bvalid) begin
                    i_axi_bready = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_axi_bready = 0;
                end
            end
            expected_fifo_count = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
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
        
        // Run tests
        test_aw_handshake;
        test_aw_burst_len_zero;
        test_aw_burst_len_nonzero;
        test_aw_fifo_not_full;
        test_aw_backpressure;
        
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        $finish;
    end
    
endmodule
