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
    
    // Task to send AXI write address
    task send_axi_address;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        begin
            @(posedge i_axi_clk);
            i_axi_awvalid = 1;
            i_axi_awid = awid;
            i_axi_awaddr = awaddr;
            i_axi_awlen = awlen;
            i_axi_awsize = awsize;
            i_axi_awburst = awburst;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            
            // Wait for awready
            wait(o_axi_awready);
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
            i_axi_wvalid = 1;
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            
            // Wait for wready
            wait(o_axi_wready);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction and verify outputs
    task check_wb_transaction;
        input [AW-1:0] expected_addr;
        input [C_AXI_DATA_WIDTH-1:0] expected_data;
        input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            // Wait for Wishbone transaction to start
            wait(o_wb_cyc && o_wb_stb);
            #1; // Sample after settling
            
            // Check cyc and stb
            if (o_wb_cyc !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted");
            end
            if (o_wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted");
            end
            
            // Check address
            if (o_wb_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected %h, got %h", expected_addr, o_wb_addr);
            end
            
            // Check data
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch. Expected %h, got %h", expected_data, o_wb_data);
            end
            
            // Check byte selects
            if (o_wb_sel !== expected_sel) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch. Expected %h, got %h", expected_sel, o_wb_sel);
            end
            
            // Complete Wishbone transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            wait(o_axi_bvalid);
            #1;
            if (o_axi_bresp !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response status %h", o_axi_bresp);
            end
            if (o_axi_bid !== expected_id) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response ID. Expected %h, got %h", expected_id, o_axi_bid);
            end
            
            // Accept response
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Task to check no Wishbone transaction
    task check_no_wb_transaction;
        begin
            #20;
            if (o_wb_cyc !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc asserted when FIFO condition not met");
            end
            if (o_wb_stb !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb asserted when FIFO condition not met");
            end
        end
    endtask
    
    // Test stimulus
    initial begin
        // Initialize signals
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
        
        // Reset
        #20;
        i_axi_reset_n = 1;
        #20;
        
        // Test 1: wb_start_condition - both FIFOs have entries
        // Use addresses that fit within 26-bit Wishbone address width
        send_axi_address(6'h2A, 28'h0000040, 8'd0, 3'b010, 2'b01);
        send_axi_data(32'hDEADBEEF, 4'hF, 1);
        check_wb_transaction(26'h0000040, 32'hDEADBEEF, 4'hF, 6'h2A);
        
        // Test 2: wb_start_condition with different address/data
        send_axi_address(6'h15, 28'h0000080, 8'd0, 3'b010, 2'b01);
        send_axi_data(32'h12345678, 4'hA, 1);
        check_wb_transaction(26'h0000080, 32'h12345678, 4'hA, 6'h15);
        
        // Test 3: Verify no Wishbone transaction when only address FIFO has entry
        send_axi_address(6'h33, 28'h00000C0, 8'd0, 3'b010, 2'b01);
        check_no_wb_transaction;
        
        // Now send data to complete the transaction
        send_axi_data(32'hCAFEBABE, 4'hF, 1);
        check_wb_transaction(26'h00000C0, 32'hCAFEBABE, 4'hF, 6'h33);
        
        // Test 4: Verify no Wishbone transaction when only data FIFO has entry
        send_axi_data(32'h11112222, 4'hF, 1);
        check_no_wb_transaction;
        
        // Send address to complete
        send_axi_address(6'h44, 28'h0000100, 8'd0, 3'b010, 2'b01);
        check_wb_transaction(26'h0000100, 32'h11112222, 4'hF, 6'h44);
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end
    
endmodule
