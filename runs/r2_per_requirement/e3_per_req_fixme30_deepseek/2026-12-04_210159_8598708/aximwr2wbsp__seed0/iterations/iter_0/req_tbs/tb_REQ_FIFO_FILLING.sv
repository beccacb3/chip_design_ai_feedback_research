`timescale 1ns/1ps

module tb_REQ_FIFO_FILLING;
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
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Test control
    integer test_count;
    integer errors;
    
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
    task send_aw;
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
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write data
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            
            // Wait for handshake
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to check Wishbone transaction
    task check_wb_transaction;
        input [AW-1:0] expected_addr;
        input [C_AXI_DATA_WIDTH-1:0] expected_data;
        input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
        begin
            // Wait for Wishbone transaction
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            
            // Check address
            if (o_wb_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch: expected %h, got %h", 
                       expected_addr, o_wb_addr);
            end
            
            // Check data
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone data mismatch: expected %h, got %h", 
                       expected_data, o_wb_data);
            end
            
            // Check byte selects
            if (o_wb_sel !== expected_sel) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone byte select mismatch: expected %h, got %h", 
                       expected_sel, o_wb_sel);
            end
            
            // Acknowledge transaction
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: filling_active - Verify filling continues for multiple beats
    task test_filling_active;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_active");
            reset_dut();
            
            // Send burst of 4 beats, INCR burst
            base_addr = 28'h0000100;
            send_aw(6'h01, base_addr, 8'd3, 3'b010, 2'b01); // 4 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 4; i = i + 1) begin
                data = 32'hA0000000 | i;
                send_w(data, 4'hF, (i == 3) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 4; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hA0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_active passed");
        end
    endtask
    
    // Test 2: filling_last_beat - Verify filling stops after last beat
    task test_filling_last_beat;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_last_beat");
            reset_dut();
            
            // Send burst of 2 beats
            base_addr = 28'h0000200;
            send_aw(6'h02, base_addr, 8'd1, 3'b010, 2'b01); // 2 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 2; i = i + 1) begin
                data = 32'hB0000000 | i;
                send_w(data, 4'hF, (i == 1) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 2; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hB0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Verify no more Wishbone transactions occur
            @(posedge i_axi_clk);
            if (o_wb_cyc || o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected Wishbone transaction after last beat");
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_last_beat passed");
        end
    endtask
    
    // Test 3: filling_not_full - Verify filling continues when FIFO not full
    task test_filling_not_full;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_not_full");
            reset_dut();
            
            // Send burst of 8 beats (less than FIFO depth)
            base_addr = 28'h0000300;
            send_aw(6'h03, base_addr, 8'd7, 3'b010, 2'b01); // 8 beats, 4-byte, INCR
            
            // Send all data beats without waiting for Wishbone
            for (i = 0; i < 8; i = i + 1) begin
                data = 32'hC0000000 | i;
                send_w(data, 4'hF, (i == 7) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 8; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hC0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_not_full passed");
        end
    endtask
    
    // Test 4: filling_increment - Verify address increment for INCR bursts
    task test_filling_increment;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_increment");
            reset_dut();
            
            // Send burst of 3 beats with INCR burst type
            base_addr = 28'h0000400;
            send_aw(6'h04, base_addr, 8'd2, 3'b010, 2'b01); // 3 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 3; i = i + 1) begin
                data = 32'hD0000000 | i;
                send_w(data, 4'hF, (i == 2) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions with incrementing addresses
            for (i = 0; i < 3; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hD0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_increment passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        // Run all tests
        test_filling_active();
        test_count = test_count + 1;
        
        test_filling_last_beat();
        test_count = test_count + 1;
        
        test_filling_not_full();
        test_count = test_count + 1;
        
        test_filling_increment();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_FIFO_FILLING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] Testbench timeout");
    end
    
endmodule
