`timescale 1ns/1ps

module tb_REQ_WB_ERROR_HANDLING;

    // Parameters matching DUT
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
    // Testbench signals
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
            i_axi_wlast = (awlen == 0);
            i_axi_wvalid = 1;
            
            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction
    task wait_for_wb_transaction;
        begin
            // Wait for cycle and strobe
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_err_during_stb - Error asserted during strobe
    task test_wb_err_during_stb;
        begin
            $display("Starting test: wb_err_during_stb");
            
            // Send AXI write
            send_axi_write(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
            
            // Wait for Wishbone transaction
            wait_for_wb_transaction;
            
            // Assert error during strobe
            @(posedge i_axi_clk);
            i_wb_err = 1;
            @(posedge i_axi_clk);
            i_wb_err = 0;
            
            // Check that cycle and strobe are deasserted
            @(posedge i_axi_clk);
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error");
            if (o_wb_stb !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_stb not deasserted after error");
            
            // Check that error response is generated
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b10) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %b", o_axi_bresp);
            if (o_axi_bid !== 3'b001) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected 3'b001, got %b", o_axi_bid);
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("Test wb_err_during_stb passed");
        end
    endtask
    
    // Test 2: wb_err_during_cycle - Error asserted during cycle but not strobe
    task test_wb_err_during_cycle;
        begin
            $display("Starting test: wb_err_during_cycle");
            
            // Send AXI write
            send_axi_write(3'b010, 28'h0002000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
            
            // Wait for Wishbone transaction
            wait_for_wb_transaction;
            
            // Wait for strobe to deassert (if it does)
            @(posedge i_axi_clk);
            // Assert error while cycle is active
            i_wb_err = 1;
            @(posedge i_axi_clk);
            i_wb_err = 0;
            
            // Check that cycle is deasserted
            @(posedge i_axi_clk);
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error during cycle");
            
            // Check that error response is generated
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b10) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %b", o_axi_bresp);
            if (o_axi_bid !== 3'b010) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected 3'b010, got %b", o_axi_bid);
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("Test wb_err_during_cycle passed");
        end
    endtask
    
    // Test 3: err_state_active - No new transaction while in error state
    task test_err_state_active;
        begin
            $display("Starting test: err_state_active");
            
            // Send first AXI write that will error
            send_axi_write(3'b011, 28'h0003000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_for_wb_transaction;
            
            // Assert error
            @(posedge i_axi_clk);
            i_wb_err = 1;
            @(posedge i_axi_clk);
            i_wb_err = 0;
            
            // Wait for error response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            // Try to send another transaction while error state is active
            // This should not start a new Wishbone transaction
            send_axi_write(3'b100, 28'h0004000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
            
            // Check that no new Wishbone transaction starts
            @(posedge i_axi_clk);
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New Wishbone transaction started while in error state");
            if (o_wb_stb !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wishbone strobe asserted while in error state");
            
            // Accept the error response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Now the error state should be cleared, and the pending transaction should proceed
            // Wait for Wishbone transaction to start
            wait_for_wb_transaction;
            
            // Complete the transaction normally
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check for normal response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected normal response (2'b00), got %b", o_axi_bresp);
            if (o_axi_bid !== 3'b100) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected 3'b100, got %b", o_axi_bid);
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("Test err_state_active passed");
        end
    endtask
    
    // Test 4: err_state_clear - Error state cleared after response
    task test_err_state_clear;
        begin
            $display("Starting test: err_state_clear");
            
            // Send AXI write that will error
            send_axi_write(3'b101, 28'h0005000, 8'd0, 3'b010, 2'b01, 32'hABCDEF01, 4'hF);
            
            // Wait for Wishbone transaction
            wait_for_wb_transaction;
            
            // Assert error
            @(posedge i_axi_clk);
            i_wb_err = 1;
            @(posedge i_axi_clk);
            i_wb_err = 0;
            
            // Wait for error response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // After accepting response, error state should be cleared
            // Send another transaction and verify it works normally
            send_axi_write(3'b110, 28'h0006000, 8'd0, 3'b010, 2'b01, 32'hFEDCBA98, 4'hF);
            
            // Wait for Wishbone transaction
            wait_for_wb_transaction;
            
            // Complete normally
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check for normal response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected normal response (2'b00), got %b", o_axi_bresp);
            if (o_axi_bid !== 3'b110) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected 3'b110, got %b", o_axi_bid);
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("Test err_state_clear passed");
        end
    endtask
    
    // Main test sequence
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
        
        // Reset DUT
        reset_dut;
        
        // Run tests
        test_wb_err_during_stb;
        test_wb_err_during_cycle;
        test_err_state_active;
        test_err_state_clear;
        
        // All tests passed
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout");
    end

endmodule
