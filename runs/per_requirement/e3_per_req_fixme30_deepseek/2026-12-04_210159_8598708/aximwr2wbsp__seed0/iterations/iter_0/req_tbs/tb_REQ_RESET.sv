`timescale 1ns/1ps

module tb_REQ_RESET;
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
    
    // Internal observation signals (for reset checking)
    wire [LGFIFO-1:0] f_fifo_ahead;
    wire [LGFIFO-1:0] f_fifo_dhead;
    wire [LGFIFO-1:0] f_fifo_neck;
    wire [LGFIFO-1:0] f_fifo_torso;
    wire [LGFIFO-1:0] f_fifo_tail;
    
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
        .i_wb_err(i_wb_err),
        .f_fifo_ahead(f_fifo_ahead),
        .f_fifo_dhead(f_fifo_dhead),
        .f_fifo_neck(f_fifo_neck),
        .f_fifo_torso(f_fifo_torso),
        .f_fifo_tail(f_fifo_tail)
    );
    
    // Clock generation
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check AXI outputs
            if (o_axi_awready !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_awready not cleared after reset", test_name);
            if (o_axi_wready !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_wready not cleared after reset", test_name);
            if (o_axi_bvalid !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bvalid not cleared after reset", test_name);
            if (o_axi_bid !== {C_AXI_ID_WIDTH{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bid not cleared after reset", test_name);
            if (o_axi_bresp !== 2'b00)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bresp not cleared after reset", test_name);
            
            // Check Wishbone outputs
            if (o_wb_cyc !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_cyc not cleared after reset", test_name);
            if (o_wb_stb !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_stb not cleared after reset", test_name);
            if (o_wb_addr !== {AW{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_addr not cleared after reset", test_name);
            if (o_wb_data !== {C_AXI_DATA_WIDTH{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_data not cleared after reset", test_name);
            if (o_wb_sel !== {(C_AXI_DATA_WIDTH/8){1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_sel not cleared after reset", test_name);
            
            // Check FIFO pointers
            if (f_fifo_ahead !== {LGFIFO{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: f_fifo_ahead not cleared after reset", test_name);
            if (f_fifo_dhead !== {LGFIFO{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: f_fifo_dhead not cleared after reset", test_name);
            if (f_fifo_neck !== {LGFIFO{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: f_fifo_neck not cleared after reset", test_name);
            if (f_fifo_torso !== {LGFIFO{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: f_fifo_torso not cleared after reset", test_name);
            if (f_fifo_tail !== {LGFIFO{1'b0}})
                $fatal(1, "FAIL: [REQ_RESET] %0s: f_fifo_tail not cleared after reset", test_name);
        end
    endtask
    
    // Task to initialize all inputs
    task init_inputs;
        begin
            i_axi_reset_n = 1'b0;
            i_axi_awid = {C_AXI_ID_WIDTH{1'b0}};
            i_axi_awaddr = {C_AXI_ADDR_WIDTH{1'b0}};
            i_axi_awlen = 8'd0;
            i_axi_awsize = 3'd0;
            i_axi_awburst = 2'b00;
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0000;
            i_axi_awprot = 3'b000;
            i_axi_awqos = 4'b0000;
            i_axi_awvalid = 1'b0;
            i_axi_wdata = {C_AXI_DATA_WIDTH{1'b0}};
            i_axi_wstrb = {(C_AXI_DATA_WIDTH/8){1'b0}};
            i_axi_wlast = 1'b0;
            i_axi_wvalid = 1'b0;
            i_axi_bready = 1'b0;
            i_wb_ack = 1'b0;
            i_wb_stall = 1'b0;
            i_wb_err = 1'b0;
        end
    endtask
    
    // Test 1: Reset asserted from start
    task test_reset_asserted;
        begin
            init_inputs();
            i_axi_reset_n = 1'b0;
            
            // Wait for reset to take effect
            @(posedge i_axi_clk);
            #1;
            
            // Check all outputs are in reset state
            check_reset_state("reset_asserted");
            
            // Also check with some activity on inputs
            i_axi_awvalid = 1'b1;
            i_axi_awid = 6'b101010;
            i_axi_awaddr = 28'h0FF;
            i_axi_awlen = 8'd4;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_wvalid = 1'b1;
            i_axi_wdata = 32'hDEADBEEF;
            i_axi_wstrb = 4'b1111;
            i_axi_wlast = 1'b1;
            i_wb_ack = 1'b1;
            i_wb_stall = 1'b1;
            i_wb_err = 1'b1;
            
            @(posedge i_axi_clk);
            #1;
            
            // Reset should override all activity
            check_reset_state("reset_asserted_with_activity");
            
            // Clear inputs
            init_inputs();
        end
    endtask
    
    // Test 2: Reset release
    task test_reset_release;
        begin
            // Keep reset asserted
            i_axi_reset_n = 1'b0;
            @(posedge i_axi_clk);
            #1;
            
            // Release reset
            i_axi_reset_n = 1'b1;
            @(posedge i_axi_clk);
            #1;
            
            // After reset release, outputs should still be in reset state
            check_reset_state("reset_release");
            
            // Verify module can accept new transactions after reset
            // Send a simple write transaction
            @(posedge i_axi_clk);
            #1;
            i_axi_awvalid = 1'b1;
            i_axi_awid = 6'b000001;
            i_axi_awaddr = 28'h000000;
            i_axi_awlen = 8'd0;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0000;
            i_axi_awprot = 3'b000;
            i_axi_awqos = 4'b0000;
            
            i_axi_wvalid = 1'b1;
            i_axi_wdata = 32'h12345678;
            i_axi_wstrb = 4'b1111;
            i_axi_wlast = 1'b1;
            
            // Wait for handshake
            @(posedge i_axi_clk);
            #1;
            
            if (o_axi_awready !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_awready not asserted after reset release");
            if (o_axi_wready !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_wready not asserted after reset release");
            
            // Complete the transaction
            @(posedge i_axi_clk);
            #1;
            i_axi_awvalid = 1'b0;
            i_axi_wvalid = 1'b0;
            
            // Wait for Wishbone transaction to start
            @(posedge i_axi_clk);
            #1;
            
            if (o_wb_cyc !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_cyc not asserted after reset release");
            if (o_wb_stb !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_stb not asserted after reset release");
            if (o_wb_addr !== 26'h0000000)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_addr incorrect after reset release");
            if (o_wb_data !== 32'h12345678)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_data incorrect after reset release");
            if (o_wb_sel !== 4'b1111)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_sel incorrect after reset release");
            
            // Acknowledge the Wishbone transaction
            i_wb_ack = 1'b1;
            @(posedge i_axi_clk);
            #1;
            i_wb_ack = 1'b0;
            
            // Check for AXI response
            @(posedge i_axi_clk);
            #1;
            
            if (o_axi_bvalid !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bvalid not asserted after transaction");
            if (o_axi_bid !== 6'b000001)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bid incorrect after transaction");
            if (o_axi_bresp !== 2'b00)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bresp incorrect after transaction");
            
            // Accept the response
            i_axi_bready = 1'b1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 1'b0;
            
            // Clear inputs
            init_inputs();
        end
    endtask
    
    // Test 3: Reset during active transaction
    task test_reset_during_transaction;
        begin
            // Start a transaction
            @(posedge i_axi_clk);
            #1;
            i_axi_awvalid = 1'b1;
            i_axi_awid = 6'b000010;
            i_axi_awaddr = 28'h000100;
            i_axi_awlen = 8'd2;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0000;
            i_axi_awprot = 3'b000;
            i_axi_awqos = 4'b0000;
            
            i_axi_wvalid = 1'b1;
            i_axi_wdata = 32'hAAAAAAAA;
            i_axi_wstrb = 4'b1111;
            i_axi_wlast = 1'b0;
            
            // Wait for handshake
            @(posedge i_axi_clk);
            #1;
            
            // Send second beat
            i_axi_wdata = 32'hBBBBBBBB;
            i_axi_wlast = 1'b1;
            
            @(posedge i_axi_clk);
            #1;
            
            // Assert reset during active transaction
            i_axi_reset_n = 1'b0;
            @(posedge i_axi_clk);
            #1;
            
            // Check reset state
            check_reset_state("reset_during_transaction");
            
            // Release reset
            i_axi_reset_n = 1'b1;
            @(posedge i_axi_clk);
            #1;
            
            // Verify module is ready for new transactions
            if (o_axi_awready !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_during_transaction: o_axi_awready not asserted after reset release");
            if (o_axi_wready !== 1'b1)
                $fatal(1, "FAIL: [REQ_RESET] reset_during_transaction: o_axi_wready not asserted after reset release");
            
            // Clear inputs
            init_inputs();
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_inputs();
        
        // Wait for global reset
        #10;
        
        // Run tests
        test_reset_asserted();
        test_reset_release();
        test_reset_during_transaction();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end
    
endmodule
