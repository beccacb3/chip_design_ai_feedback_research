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
    
    // Test state
    integer aw_handshake_count;
    integer test_id;
    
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
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to perform AW handshake with timeout
    task do_aw_handshake;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [1:0] awburst;
        integer timeout_count;
        begin
            i_axi_awid = awid;
            i_axi_awaddr = awaddr;
            i_axi_awlen = awlen;
            i_axi_awburst = awburst;
            i_axi_awvalid = 1;
            
            // Wait for handshake with timeout
            timeout_count = 0;
            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 10) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake timeout");
                end
            end
            
            // Check handshake occurred
            if (!(o_axi_awready && i_axi_awvalid)) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake not completed");
            end
            
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            aw_handshake_count = aw_handshake_count + 1;
        end
    endtask
    
    // Task to send write data for a burst
    task send_write_data;
        input [7:0] burst_len;
        input [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        integer timeout_count;
        begin
            for (i = 0; i <= burst_len; i = i + 1) begin
                i_axi_wdata = data + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == burst_len) ? 1'b1 : 1'b0;
                i_axi_wvalid = 1;
                
                // Wait for wready
                timeout_count = 0;
                while (!o_axi_wready) begin
                    @(posedge i_axi_clk);
                    timeout_count = timeout_count + 1;
                    if (timeout_count > 10) begin
                        $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] W ready timeout");
                    end
                end
                
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to drain one Wishbone transaction
    task drain_wb_transaction;
        integer timeout_count;
        begin
            // Wait for Wishbone transaction
            timeout_count = 0;
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 20) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Wishbone transaction timeout");
                end
            end
            
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            timeout_count = 0;
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 20) begin
                    $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AXI response timeout");
                end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: Basic AW handshake
    task test_aw_handshake;
        begin
            $display("Testing AW handshake...");
            reset_dut();
            
            // Check awready is high after reset
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after reset");
            end
            
            // Perform handshake with valid data
            do_aw_handshake(3'b101, 28'h0000_100, 8'd4, 2'b01);
            send_write_data(8'd4, 32'hA5A5A5A5);
            
            // Drain the transaction
            drain_wb_transaction();
            
            // Verify handshake count
            if (aw_handshake_count != 1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake count mismatch");
            end
        end
    endtask
    
    // Test 2: AW burst length zero
    task test_aw_burst_len_zero;
        begin
            $display("Testing AW burst length zero...");
            reset_dut();
            
            // Perform handshake with zero burst length
            do_aw_handshake(3'b010, 28'h0000_200, 8'd0, 2'b01);
            send_write_data(8'd0, 32'h12345678);
            
            // Drain the transaction
            drain_wb_transaction();
            
            // Check that awready is still high (should accept more)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after zero-length burst");
            end
        end
    endtask
    
    // Test 3: AW burst length non-zero
    task test_aw_burst_len_nonzero;
        begin
            $display("Testing AW burst length non-zero...");
            reset_dut();
            
            // Perform handshake with non-zero burst length
            do_aw_handshake(3'b110, 28'h0000_300, 8'd8, 2'b01);
            send_write_data(8'd8, 32'hDEADBEEF);
            
            // Drain all transactions in the burst
            drain_wb_transaction();
            
            // Check that awready is still high (should accept more)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after non-zero burst");
            end
        end
    endtask
    
    // Test 4: AW FIFO not full
    task test_aw_fifo_not_full;
        integer i;
        begin
            $display("Testing AW FIFO not full...");
            reset_dut();
            
            // Fill FIFO with multiple transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                do_aw_handshake(i[5:0], 28'h0000_400 + (i*4), 8'd1, 2'b01);
                send_write_data(8'd1, 32'h0000_0000 + i);
            end
            
            // Check awready is low (FIFO full)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not low when FIFO full");
            end
            
            // Try to send another transaction - should not be accepted
            i_axi_awid = 6'd20;
            i_axi_awaddr = 28'h0000_800;
            i_axi_awlen = 8'd1;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW accepted when FIFO full");
            end
            i_axi_awvalid = 0;
            
            // Drain FIFO by completing Wishbone transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drain_wb_transaction();
            end
            
            // Check awready is high again
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after FIFO drained");
            end
        end
    endtask
    
    // Test 5: AW backpressure
    task test_aw_backpressure;
        integer i;
        begin
            $display("Testing AW backpressure...");
            reset_dut();
            
            // Fill FIFO to create backpressure
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                do_aw_handshake(i[5:0], 28'h0000_900 + (i*4), 8'd1, 2'b01);
                send_write_data(8'd1, 32'h0000_0000 + i);
            end
            
            // Verify awready is low
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Backpressure not applied");
            end
            
            // Attempt handshake while backpressured
            i_axi_awid = 6'd30;
            i_axi_awaddr = 28'h0000_A00;
            i_axi_awlen = 8'd1;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            
            // Verify no handshake occurred
            if (o_axi_awready && i_axi_awvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake occurred during backpressure");
            end
            
            i_axi_awvalid = 0;
            
            // Drain one transaction
            drain_wb_transaction();
            
            // Now try handshake again
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (!(o_axi_awready && i_axi_awvalid)) begin
                $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake failed after backpressure released");
            end
            i_axi_awvalid = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        aw_handshake_count = 0;
        test_id = 0;
        
        // Run all tests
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
        $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Testbench timeout");
    end

endmodule
