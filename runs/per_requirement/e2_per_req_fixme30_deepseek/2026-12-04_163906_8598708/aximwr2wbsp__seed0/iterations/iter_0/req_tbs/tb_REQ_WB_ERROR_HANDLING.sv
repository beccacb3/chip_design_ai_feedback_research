`timescale 1ns/1ps

module tb_REQ_WB_ERROR_HANDLING;
    // Parameters matching DUT defaults
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
    // Testbench signals
    reg i_axi_clk = 0;
    reg i_axi_reset_n = 0;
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
    reg i_wb_ack = 0;
    reg i_wb_stall = 0;
    reg i_wb_err = 0;
    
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
    always #5 i_axi_clk = ~i_axi_clk;
    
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
            repeat (5) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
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
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction start
    task wait_wb_start;
        begin
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to wait for AXI response
    task wait_axi_response;
        begin
            while (!o_axi_bvalid) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_err_during_stb - Error during strobe
    initial begin
        reset_dut();
        
        // Send single write transaction
        send_axi_write(3, 32'h00001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error during strobe
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Check that Wishbone cycle and strobe are deasserted
        @(posedge i_axi_clk);
        if (o_wb_cyc !== 0)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error during strobe");
        if (o_wb_stb !== 0)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_stb not deasserted after error during strobe");
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response
        if (o_axi_bresp !== 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %02b", o_axi_bresp);
        if (o_axi_bid !== 3)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=3, got %0d", o_axi_bid);
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] wb_err_during_stb");
    end
    
    // Test 2: wb_err_during_cycle - Error during cycle but not strobe
    initial begin
        // Wait for test 1 to complete
        #100;
        reset_dut();
        
        // Send single write transaction
        send_axi_write(5, 32'h00002000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Wait for strobe to deassert (if it does)
        while (o_wb_stb) @(posedge i_axi_clk);
        
        // Assert error while cycle is still active
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Check that cycle is deasserted
        @(posedge i_axi_clk);
        if (o_wb_cyc !== 0)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error during cycle");
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response
        if (o_axi_bresp !== 2'b10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %02b", o_axi_bresp);
        if (o_axi_bid !== 5)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=5, got %0d", o_axi_bid);
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle");
    end
    
    // Test 3: err_state_active - No new transaction while in error state
    initial begin
        // Wait for test 2 to complete
        #200;
        reset_dut();
        
        // Send first transaction that will error
        send_axi_write(7, 32'h00003000, 8'd0, 3'b010, 2'b01, 32'hA5A5A5A5, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Wait for error state to be active (cycle deasserted)
        while (o_wb_cyc) @(posedge i_axi_clk);
        
        // Try to send another transaction while in error state
        @(posedge i_axi_clk);
        i_axi_awid = 8;
        i_axi_awaddr = 32'h00004000;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        // Check that awready is not asserted while in error state
        @(posedge i_axi_clk);
        if (o_axi_awready !== 0)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] awready asserted while in error state");
        
        // Deassert awvalid
        i_axi_awvalid = 0;
        
        // Wait for AXI response for first transaction
        wait_axi_response();
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] err_state_active");
    end
    
    // Test 4: err_state_clear - Error state cleared after response propagated
    initial begin
        // Wait for test 3 to complete
        #300;
        reset_dut();
        
        // Send first transaction that will error
        send_axi_write(9, 32'h00005000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Wait for AXI response
        wait_axi_response();
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Wait a few cycles for error state to clear
        repeat (5) @(posedge i_axi_clk);
        
        // Now send a successful transaction
        send_axi_write(10, 32'h00006000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Complete with ack
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response is OKAY
        if (o_axi_bresp !== 2'b00)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response after error state cleared, got %02b", o_axi_bresp);
        if (o_axi_bid !== 10)
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=10, got %0d", o_axi_bid);
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] err_state_clear");
    end
    
    // Final check
    initial begin
        #500;
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end
    
    // Timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout");
    end

endmodule
