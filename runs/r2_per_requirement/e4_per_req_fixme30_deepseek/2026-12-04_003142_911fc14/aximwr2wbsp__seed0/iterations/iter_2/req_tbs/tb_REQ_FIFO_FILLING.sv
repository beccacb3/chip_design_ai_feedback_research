`timescale 1ns/1ps

module tb_REQ_FIFO_FILLING;

    // Parameters matching DUT defaults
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
    
    // Test variables
    integer test_num;
    reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
    reg [7:0] expected_len;
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [C_AXI_DATA_WIDTH/8-1:0] expected_strb;
    reg [C_AXI_ID_WIDTH-1:0] expected_id;
    reg [1:0] expected_burst;
    reg [2:0] expected_size;
    reg [AW-1:0] temp_addr;
    reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
    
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
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write address
    task send_aw(
        input [C_AXI_ID_WIDTH-1:0] id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0] len,
        input [2:0] size,
        input [1:0] burst
    );
        begin
            @(posedge i_axi_clk);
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
            wait (o_axi_awready);
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data
    task send_w(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_DATA_WIDTH/8-1:0] strb,
        input last
    );
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            wait (o_axi_wready);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to check Wishbone transaction
    task check_wb(
        input [AW-1:0] expected_wb_addr,
        input [C_AXI_DATA_WIDTH-1:0] expected_wb_data,
        input [C_AXI_DATA_WIDTH/8-1:0] expected_wb_sel
    );
        begin
            // Wait for Wishbone transaction
            wait (o_wb_cyc && o_wb_stb);
            @(posedge i_axi_clk);
            if (o_wb_addr !== expected_wb_addr) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch. Expected %h, got %h", expected_wb_addr, o_wb_addr);
            end
            if (o_wb_data !== expected_wb_data) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone data mismatch. Expected %h, got %h", expected_wb_data, o_wb_data);
            end
            if (o_wb_sel !== expected_wb_sel) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone select mismatch. Expected %h, got %h", expected_wb_sel, o_wb_sel);
            end
            // Acknowledge the transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Task to check AXI response
    task check_bresp(
        input [C_AXI_ID_WIDTH-1:0] expected_bid,
        input [1:0] expected_bresp
    );
        begin
            wait (o_axi_bvalid);
            if (o_axi_bid !== expected_bid) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] AXI response ID mismatch. Expected %h, got %h", expected_bid, o_axi_bid);
            end
            if (o_axi_bresp !== expected_bresp) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] AXI response code mismatch. Expected %h, got %h", expected_bresp, o_axi_bresp);
            end
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: filling_active - Verify FIFO filling captures multiple beats
    task test_filling_active;
        begin
            $display("Test 1: filling_active");
            reset_dut();
            
            // Send address for burst of 4 beats, INCR burst
            expected_id = 6'h01;
            base_addr = 28'h0000100;
            expected_len = 8'd3;  // 4 beats total
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send 4 data beats
            expected_data = 32'hDEADBEEF;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            
            // Check first Wishbone transaction - use base_addr directly
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Send second beat
            expected_data = 32'hCAFEBABE;
            send_w(expected_data, expected_strb, 0);
            
            // Check second Wishbone transaction (address should increment by 4)
            temp_addr = (base_addr + 4)[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Send third beat
            expected_data = 32'h12345678;
            send_w(expected_data, expected_strb, 0);
            
            // Check third Wishbone transaction
            temp_addr = (base_addr + 8)[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Send last beat
            expected_data = 32'h87654321;
            send_w(expected_data, expected_strb, 1);
            
            // Check fourth Wishbone transaction
            temp_addr = (base_addr + 12)[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Check response
            check_bresp(expected_id, 2'b00);
        end
    endtask
    
    // Test 2: filling_last_beat - Verify filling flag clears after last beat
    task test_filling_last_beat;
        begin
            $display("Test 2: filling_last_beat");
            reset_dut();
            
            // Send address for burst of 2 beats
            expected_id = 6'h02;
            base_addr = 28'h0000200;
            expected_len = 8'd1;  // 2 beats total
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send first beat
            expected_data = 32'hAAAAAAAA;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            
            // Check first Wishbone transaction
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Send last beat
            expected_data = 32'hBBBBBBBB;
            send_w(expected_data, expected_strb, 1);
            
            // Check second Wishbone transaction
            temp_addr = (base_addr + 4)[AW-1:0];
            check_wb(temp_addr, expected_data, expected_strb);
            
            // Check response
            check_bresp(expected_id, 2'b00);
            
            // Verify no more Wishbone transactions are generated
            @(posedge i_axi_clk);
            if (o_wb_cyc || o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone transaction after burst completion");
            end
        end
    endtask
    
    // Test 3: filling_not_full - Verify FIFO can accept multiple bursts
    task test_filling_not_full;
        begin
            $display("Test 3: filling_not_full");
            reset_dut();
            
            // Send first burst of 2 beats
            expected_id = 6'h03;
            base_addr = 28'h0000300;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send first burst data
            expected_data = 32'h11111111;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            send_w(32'h22222222, expected_strb, 1);
            
            // Check first burst Wishbone transactions
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, 32'h11111111, expected_strb);
            temp_addr = (base_addr + 4)[AW-1:0];
            check_wb(temp_addr, 32'h22222222, expected_strb);
            
            // Check first burst response
            check_bresp(expected_id, 2'b00);
            
            // Send second burst immediately
            expected_id = 6'h04;
            base_addr = 28'h0000400;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send second burst data
            send_w(32'h33333333, expected_strb, 0);
            send_w(32'h44444444, expected_strb, 1);
            
            // Check second burst Wishbone transactions
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, 32'h33333333, expected_strb);
            temp_addr = (base_addr + 4)[AW-1:0];
            check_wb(temp_addr, 32'h44444444, expected_strb);
            
            // Check second burst response
            check_bresp(expected_id, 2'b00);
        end
    endtask
    
    // Test 4: filling_increment - Verify address increment for different burst types
    task test_filling_increment;
        begin
            $display("Test 4: filling_increment");
            reset_dut();
            
            // Test INCR burst
            expected_id = 6'h05;
            base_addr = 28'h0000500;
            expected_len = 8'd2;  // 3 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send 3 beats
            send_w(32'h55555555, 4'hF, 0);
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, 32'h55555555, 4'hF);
            
            send_w(32'h66666666, 4'hF, 0);
            temp_addr = (base_addr + 4)[AW-1:0];
            check_wb(temp_addr, 32'h66666666, 4'hF);
            
            send_w(32'h77777777, 4'hF, 1);
            temp_addr = (base_addr + 8)[AW-1:0];
            check_wb(temp_addr, 32'h77777777, 4'hF);
            
            check_bresp(expected_id, 2'b00);
            
            // Test FIXED burst (no increment)
            expected_id = 6'h06;
            base_addr = 28'h0000600;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b00;  // FIXED
            
            send_aw(expected_id, base_addr, expected_len, expected_size, expected_burst);
            
            // Send 2 beats
            send_w(32'h88888888, 4'hF, 0);
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, 32'h88888888, 4'hF);
            
            send_w(32'h99999999, 4'hF, 1);
            temp_addr = base_addr[AW-1:0];
            check_wb(temp_addr, 32'h99999999, 4'hF);
            
            check_bresp(expected_id, 2'b00);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_filling_active();
        test_num = test_num + 1;
        
        test_filling_last_beat();
        test_num = test_num + 1;
        
        test_filling_not_full();
        test_num = test_num + 1;
        
        test_filling_increment();
        test_num = test_num + 1;
        
        $display("PASS: [REQ_FIFO_FILLING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] Testbench timeout");
    end

endmodule
