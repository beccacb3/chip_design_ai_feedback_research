`timescale 1ns/1ps

module tb_REQ_AXI_AW_CHANNEL;
    // Parameters matching DUT
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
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
    
    // Test state
    integer test_count;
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
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Send AXI write address and verify handshake
    task send_aw;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        reg handshake_ok;
        integer wait_count;
        begin
            handshake_ok = 0;
            wait_count = 0;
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
            
            // Wait for handshake with timeout
            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 20) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] aw_handshake timeout waiting for awready");
                end
            end
            handshake_ok = 1;
            
            // Verify awready was asserted
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted during handshake");
            end
            
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Send AXI write data
    task send_wdata;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        integer wait_count;
        begin
            wait_count = 0;
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            while (!(o_axi_wready && i_axi_wvalid)) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 20) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] wdata handshake timeout");
                end
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Complete Wishbone transaction
    task wb_complete;
        input reg wb_err_in;
        begin
            i_wb_ack = 1;
            i_wb_err = wb_err_in;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Check AXI response
    task check_response;
        input [C_AXI_ID_WIDTH-1:0] exp_bid;
        input [1:0] exp_bresp;
        integer wait_count;
        begin
            wait_count = 0;
            // Wait for bvalid with timeout
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 20) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] bvalid timeout");
                end
            end
            if (o_axi_bid !== exp_bid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Response ID mismatch. Expected %0d, got %0d", exp_bid, o_axi_bid);
            end
            if (o_axi_bresp !== exp_bresp) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Response code mismatch. Expected %0d, got %0d", exp_bresp, o_axi_bresp);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: aw_handshake - Basic handshake
    task test_aw_handshake;
        begin
            $display("Test: aw_handshake");
            reset_dut();
            
            // Send address with non-zero burst
            send_aw(3, 32'h00001000, 8'd1, 3'b010, 2'b01);
            
            // Send write data
            send_wdata(32'hDEADBEEF, 4'hF, 1);
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(3, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: aw_burst_len_zero - Zero burst length
    task test_aw_burst_len_zero;
        begin
            $display("Test: aw_burst_len_zero");
            reset_dut();
            
            // Send address with zero burst length
            send_aw(5, 32'h00002000, 8'd0, 3'b010, 2'b01);
            
            // Send write data for zero-length burst
            send_wdata(32'h00000000, 4'hF, 1);
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(5, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: aw_burst_len_nonzero - Non-zero burst length
    task test_aw_burst_len_nonzero;
        begin
            $display("Test: aw_burst_len_nonzero");
            reset_dut();
            
            // Send address with non-zero burst length
            send_aw(7, 32'h00003000, 8'd3, 3'b010, 2'b01);
            
            // Send write data for burst
            for (int i = 0; i < 4; i++) begin
                send_wdata(32'h11111111 + i, 4'hF, (i == 3) ? 1 : 0);
            end
            
            // Complete Wishbone transactions
            for (int i = 0; i < 4; i++) begin
                wb_complete(0);
            end
            
            // Check response
            check_response(7, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: aw_fifo_not_full - FIFO not full condition
    task test_aw_fifo_not_full;
        begin
            $display("Test: aw_fifo_not_full");
            reset_dut();
            
            // Send multiple addresses to fill FIFO
            for (int i = 0; i < 4; i++) begin
                send_aw(i, 32'h00004000 + (i*4), 8'd0, 3'b010, 2'b01);
                // Send write data for each
                send_wdata(32'h00000000 + i, 4'hF, 1);
            end
            
            // Complete all transactions
            for (int i = 0; i < 4; i++) begin
                wb_complete(0);
                check_response(i, 2'b00);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: aw_backpressure - Backpressure handling
    task test_aw_backpressure;
        begin
            $display("Test: aw_backpressure");
            reset_dut();
            
            // Send address first
            send_aw(9, 32'h00005000, 8'd1, 3'b010, 2'b01);
            
            // Assert backpressure on Wishbone
            i_wb_stall = 1;
            
            // Send write data
            send_wdata(32'hCAFEBABE, 4'hF, 1);
            
            // Release backpressure
            i_wb_stall = 0;
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(9, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        test_aw_handshake();
        test_aw_burst_len_zero();
        test_aw_burst_len_nonzero();
        test_aw_fifo_not_full();
        test_aw_backpressure();
        
        // All tests passed
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Simulation timeout");
    end
    
endmodule
