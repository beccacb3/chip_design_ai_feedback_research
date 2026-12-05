`timescale 1ns/1ps

module tb_REQ_WB_TRANSACTION_START;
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
    
    // Test variables
    integer test_count;
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [AW-1:0] expected_addr;
    reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
    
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
            #20;
            i_axi_reset_n = 1;
            #20;
        end
    endtask
    
    // Task to send AXI write transaction
    task send_axi_write;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        begin
            // Send address
            @(posedge i_axi_clk);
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
            
            // Wait for awready
            while (!o_axi_awready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            
            // Send data
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = (awlen == 0) ? 1 : 0;
            i_axi_wvalid = 1;
            
            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            i_axi_wdata = 0;
            i_axi_wstrb = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to check Wishbone transaction start
    task check_wb_start;
        input [AW-1:0] exp_addr;
        input [C_AXI_DATA_WIDTH-1:0] exp_data;
        input [C_AXI_DATA_WIDTH/8-1:0] exp_sel;
        begin
            // Wait for Wishbone transaction to start
            #20;
            if (o_wb_cyc !== 1'b1)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted - cyc not asserted");
            if (o_wb_stb !== 1'b1)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted - stb not asserted");
            if (o_wb_addr !== exp_addr)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero - addr mismatch: expected %h, got %h", exp_addr, o_wb_addr);
            if (o_wb_data !== exp_data)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero - data mismatch: expected %h, got %h", exp_data, o_wb_data);
            if (o_wb_sel !== exp_sel)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected %h, got %h", exp_sel, o_wb_sel);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Basic write transaction with nonzero address and data
        test_count = test_count + 1;
        expected_addr = 26'h0000001;
        expected_data = 32'hDEADBEEF;
        expected_sel = 4'hF;
        
        send_axi_write(6'h01, 28'h0000001, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 2: Write with different address and data
        test_count = test_count + 1;
        expected_addr = 26'h0000100;
        expected_data = 32'h12345678;
        expected_sel = 4'h3;
        
        send_axi_write(6'h02, 28'h0000100, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 3: Write with byte selects
        test_count = test_count + 1;
        expected_addr = 26'h0000200;
        expected_data = 32'hA5A5A5A5;
        expected_sel = 4'h5;
        
        send_axi_write(6'h03, 28'h0000200, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 4: Verify no Wishbone transaction when only address is sent
        test_count = test_count + 1;
        @(posedge i_axi_clk);
        i_axi_awid = 6'h04;
        i_axi_awaddr = 28'h0000300;
        i_axi_awlen = 8'h00;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        while (!o_axi_awready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        // Check that no Wishbone transaction starts
        #20;
        if (o_wb_cyc !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without data");
        if (o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without data");
        
        // Now send data to complete the transaction
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;
        
        while (!o_axi_wready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        
        // Check Wishbone transaction starts
        check_wb_start(26'h0000300, 32'hCAFEBABE, 4'hF);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 5: Verify no Wishbone transaction when only data is sent
        test_count = test_count + 1;
        @(posedge i_axi_clk);
        i_axi_wdata = 32'h11112222;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;
        
        while (!o_axi_wready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        
        // Check that no Wishbone transaction starts
        #20;
        if (o_wb_cyc !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without address");
        if (o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without address");
        
        // Send address to complete the transaction
        @(posedge i_axi_clk);
        i_axi_awid = 6'h05;
        i_axi_awaddr = 28'h0000400;
        i_axi_awlen = 8'h00;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        while (!o_axi_awready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        // Check Wishbone transaction starts
        check_wb_start(26'h0000400, 32'h11112222, 4'hF);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end
    
endmodule
