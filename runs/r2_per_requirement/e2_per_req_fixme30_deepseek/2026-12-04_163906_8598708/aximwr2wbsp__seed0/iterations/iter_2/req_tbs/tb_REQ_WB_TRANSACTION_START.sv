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
    
    // Task to send AXI write address
    task send_axi_address;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        begin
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
        end
    endtask
    
    // Task to send AXI write data
    task send_axi_data;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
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
    
    // Task to wait for Wishbone transaction start and sample outputs
    task check_wb_start;
        input [AW-1:0] exp_addr;
        input [C_AXI_DATA_WIDTH-1:0] exp_data;
        input [C_AXI_DATA_WIDTH/8-1:0] exp_sel;
        integer timeout_count;
        reg [AW-1:0] sampled_addr;
        reg [C_AXI_DATA_WIDTH-1:0] sampled_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] sampled_sel;
        begin
            timeout_count = 0;
            // Wait for cyc and stb to be asserted
            while (!(o_wb_cyc === 1'b1 && o_wb_stb === 1'b1)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - timeout waiting for Wishbone transaction start");
                end
            end
            
            // Sample outputs at the same clock edge where cyc/stb are asserted
            sampled_addr = o_wb_addr;
            sampled_data = o_wb_data;
            sampled_sel = o_wb_sel;
            
            // Check signals
            if (o_wb_cyc !== 1'b1)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted - cyc not asserted");
            if (o_wb_stb !== 1'b1)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted - stb not asserted");
            if (sampled_addr !== exp_addr)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero - addr mismatch: expected %h, got %h", exp_addr, sampled_addr);
            if (sampled_data !== exp_data)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero - data mismatch: expected %h, got %h", exp_data, sampled_data);
            if (sampled_sel !== exp_sel)
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected %h, got %h", exp_sel, sampled_sel);
        end
    endtask
    
    // Task to complete Wishbone transaction and get AXI response
    task complete_wb_and_get_response;
        begin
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
        
        send_axi_address(6'h01, 28'h0000001, 8'h00, 3'b010, 2'b01);
        send_axi_data(expected_data, expected_sel, 1'b1);
        check_wb_start(expected_addr, expected_data, expected_sel);
        complete_wb_and_get_response();
        
        // Test 2: Write with different address and data
        test_count = test_count + 1;
        expected_addr = 26'h0000100;
        expected_data = 32'h12345678;
        expected_sel = 4'h3;
        
        send_axi_address(6'h02, 28'h0000100, 8'h00, 3'b010, 2'b01);
        send_axi_data(expected_data, expected_sel, 1'b1);
        check_wb_start(expected_addr, expected_data, expected_sel);
        complete_wb_and_get_response();
        
        // Test 3: Write with byte selects
        test_count = test_count + 1;
        expected_addr = 26'h0000200;
        expected_data = 32'hA5A5A5A5;
        expected_sel = 4'h5;
        
        send_axi_address(6'h03, 28'h0000200, 8'h00, 3'b010, 2'b01);
        send_axi_data(expected_data, expected_sel, 1'b1);
        check_wb_start(expected_addr, expected_data, expected_sel);
        complete_wb_and_get_response();
        
        // Test 4: Verify no Wishbone transaction when only address is sent
        test_count = test_count + 1;
        send_axi_address(6'h04, 28'h0000300, 8'h00, 3'b010, 2'b01);
        
        // Check that no Wishbone transaction starts after a few cycles
        #20;
        if (o_wb_cyc !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without data");
        if (o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without data");
        
        // Now send data to complete the transaction
        expected_addr = 26'h0000300;
        expected_data = 32'hCAFEBABE;
        expected_sel = 4'hF;
        send_axi_data(expected_data, expected_sel, 1'b1);
        check_wb_start(expected_addr, expected_data, expected_sel);
        complete_wb_and_get_response();
        
        // Test 5: Verify no Wishbone transaction when only data is sent
        test_count = test_count + 1;
        expected_data = 32'h11112222;
        expected_sel = 4'hF;
        send_axi_data(expected_data, expected_sel, 1'b1);
        
        // Check that no Wishbone transaction starts after a few cycles
        #20;
        if (o_wb_cyc !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without address");
        if (o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without address");
        
        // Send address to complete the transaction
        expected_addr = 26'h0000400;
        send_axi_address(6'h05, 28'h0000400, 8'h00, 3'b010, 2'b01);
        check_wb_start(expected_addr, expected_data, expected_sel);
        complete_wb_and_get_response();
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end
    
endmodule
