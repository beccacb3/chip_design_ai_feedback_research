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
        // Send AXI write address
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'h2A;
        i_axi_awaddr = 28'h0001000;
        i_axi_awlen = 8'd0;  // Single beat
        i_axi_awsize = 3'b010;  // 4 bytes
        i_axi_awburst = 2'b01;  // INCR
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        
        // Wait for awready
        wait(o_axi_awready);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        // Send AXI write data
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hDEADBEEF;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        
        // Wait for wready
        wait(o_axi_wready);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        i_axi_wlast = 0;
        
        // Check Wishbone transaction starts
        #20;
        
        // Test wb_cyc_asserted
        if (o_wb_cyc !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when both FIFOs have entries");
        end
        
        // Test wb_stb_asserted
        if (o_wb_stb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when both FIFOs have entries");
        end
        
        // Test wb_addr_nonzero
        if (o_wb_addr !== 26'h0001000) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected 26'h0001000, got %h", o_wb_addr);
        end
        
        // Test wb_data_nonzero
        if (o_wb_data !== 32'hDEADBEEF) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch. Expected 32'hDEADBEEF, got %h", o_wb_data);
        end
        
        // Test byte selects
        if (o_wb_sel !== 4'hF) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch. Expected 4'hF, got %h", o_wb_sel);
        end
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        wait(o_axi_bvalid);
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response status %h", o_axi_bresp);
        end
        if (o_axi_bid !== 6'h2A) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response ID %h", o_axi_bid);
        end
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 2: wb_start_condition with different address/data
        // Send another transaction with different values
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'h15;
        i_axi_awaddr = 28'h0002000;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        
        wait(o_axi_awready);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'h12345678;
        i_axi_wstrb = 4'hA;
        i_axi_wlast = 1;
        
        wait(o_axi_wready);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        i_axi_wlast = 0;
        
        #20;
        
        // Verify Wishbone transaction with new values
        if (o_wb_cyc !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted for second transaction");
        end
        if (o_wb_stb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted for second transaction");
        end
        if (o_wb_addr !== 26'h0002000) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch for second transaction. Expected 26'h0002000, got %h", o_wb_addr);
        end
        if (o_wb_data !== 32'h12345678) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch for second transaction. Expected 32'h12345678, got %h", o_wb_data);
        end
        if (o_wb_sel !== 4'hA) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch for second transaction. Expected 4'hA, got %h", o_wb_sel);
        end
        
        // Complete second transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        wait(o_axi_bvalid);
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response status for second transaction");
        end
        if (o_axi_bid !== 6'h15) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response ID for second transaction");
        end
        
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 3: Verify no Wishbone transaction when only address FIFO has entry
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'h33;
        i_axi_awaddr = 28'h0003000;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        
        wait(o_axi_awready);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        #20;
        
        // Check that no Wishbone transaction starts (data FIFO empty)
        if (o_wb_cyc !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc asserted when data FIFO is empty");
        end
        if (o_wb_stb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb asserted when data FIFO is empty");
        end
        
        // Now send data to complete the transaction
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        
        wait(o_axi_wready);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        i_axi_wlast = 0;
        
        #20;
        
        // Verify Wishbone transaction starts now
        if (o_wb_cyc !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted after data arrives");
        end
        if (o_wb_stb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted after data arrives");
        end
        if (o_wb_addr !== 26'h0003000) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch for third transaction");
        end
        if (o_wb_data !== 32'hCAFEBABE) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch for third transaction");
        end
        
        // Complete third transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        wait(o_axi_bvalid);
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 4: Verify no Wishbone transaction when only data FIFO has entry
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'h11112222;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        
        wait(o_axi_wready);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        i_axi_wlast = 0;
        
        #20;
        
        // Check that no Wishbone transaction starts (address FIFO empty)
        if (o_wb_cyc !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc asserted when address FIFO is empty");
        end
        if (o_wb_stb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb asserted when address FIFO is empty");
        end
        
        // Clean up - send address to complete
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'h44;
        i_axi_awaddr = 28'h0004000;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        
        wait(o_axi_awready);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        #20;
        
        // Verify Wishbone transaction starts
        if (o_wb_cyc !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted for fourth transaction");
        end
        if (o_wb_stb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted for fourth transaction");
        end
        if (o_wb_addr !== 26'h0004000) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch for fourth transaction");
        end
        if (o_wb_data !== 32'h11112222) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch for fourth transaction");
        end
        
        // Complete fourth transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        wait(o_axi_bvalid);
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end
    
endmodule
