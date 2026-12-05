`timescale 1ns/1ps

module tb_REQ_RESET;
    // Parameters matching DUT
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
    // Testbench signals
    reg i_axi_clk = 0;
    reg i_axi_reset_n = 0;
    
    // AXI write address channel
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
    wire o_axi_awready;
    
    // AXI write data channel
    reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg i_axi_wlast;
    reg i_axi_wvalid;
    wire o_axi_wready;
    
    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0] o_axi_bresp;
    wire o_axi_bvalid;
    reg i_axi_bready;
    
    // Wishbone interface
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
    always #5 i_axi_clk = ~i_axi_clk;
    
    // Task to check reset state
    task check_reset_state;
        input string scenario;
        begin
            // Check all output control signals are cleared
            if (o_axi_awready !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_awready not cleared (0x%0h)", scenario, o_axi_awready);
            if (o_axi_wready !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_wready not cleared (0x%0h)", scenario, o_axi_wready);
            if (o_axi_bvalid !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bvalid not cleared (0x%0h)", scenario, o_axi_bvalid);
            if (o_axi_bid !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bid not cleared (0x%0h)", scenario, o_axi_bid);
            if (o_axi_bresp !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bresp not cleared (0x%0h)", scenario, o_axi_bresp);
            if (o_wb_cyc !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_cyc not cleared (0x%0h)", scenario, o_wb_cyc);
            if (o_wb_stb !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_stb not cleared (0x%0h)", scenario, o_wb_stb);
            if (o_wb_addr !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_addr not cleared (0x%0h)", scenario, o_wb_addr);
            if (o_wb_data !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_data not cleared (0x%0h)", scenario, o_wb_data);
            if (o_wb_sel !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_sel not cleared (0x%0h)", scenario, o_wb_sel);
        end
    endtask
    
    // Task to initialize all inputs
    task initialize_inputs;
        begin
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
        end
    endtask
    
    // Task to wait for clock edge
    task wait_clk;
        begin
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Test scenario: reset_asserted
    task test_reset_asserted;
        begin
            $display("  Testing reset_asserted scenario...");
            
            // Initialize inputs
            initialize_inputs();
            
            // Assert reset
            i_axi_reset_n = 0;
            
            // Wait a few clock cycles
            repeat (3) wait_clk();
            
            // Check reset state
            check_reset_state("reset_asserted");
            
            $display("  reset_asserted scenario passed");
        end
    endtask
    
    // Test scenario: reset_release
    task test_reset_release;
        begin
            $display("  Testing reset_release scenario...");
            
            // Initialize inputs
            initialize_inputs();
            
            // Assert reset
            i_axi_reset_n = 0;
            wait_clk();
            
            // Release reset
            i_axi_reset_n = 1;
            
            // Wait a few clock cycles
            repeat (3) wait_clk();
            
            // Check reset state (should still be in reset state after release)
            check_reset_state("reset_release");
            
            $display("  reset_release scenario passed");
        end
    endtask
    
    // Test scenario: reset during active operation
    task test_reset_during_operation;
        begin
            $display("  Testing reset during active operation...");
            
            // Initialize inputs
            initialize_inputs();
            
            // Release reset
            i_axi_reset_n = 1;
            wait_clk();
            
            // Start a transaction
            i_axi_awvalid = 1;
            i_axi_awid = 6'h2A;
            i_axi_awaddr = 28'h0000_100;
            i_axi_awlen = 8'h02;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0011;
            i_axi_awprot = 3'b010;
            i_axi_awqos = 4'b0000;
            
            // Wait for handshake
            wait_clk();
            if (o_axi_awready) begin
                i_axi_awvalid = 0;
            end
            
            // Send some data
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hDEAD_BEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 0;
            
            // Wait a bit for data to be accepted
            wait_clk();
            if (o_axi_wready) begin
                i_axi_wvalid = 0;
            end
            
            // Now assert reset during operation
            i_axi_reset_n = 0;
            wait_clk();
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            $display("  reset_during_operation scenario passed");
        end
    endtask
    
    // Test scenario: reset with Wishbone activity
    task test_reset_with_wb_activity;
        begin
            $display("  Testing reset with Wishbone activity...");
            
            // Initialize inputs
            initialize_inputs();
            
            // Release reset
            i_axi_reset_n = 1;
            wait_clk();
            
            // Start a transaction and let it reach Wishbone
            i_axi_awvalid = 1;
            i_axi_awid = 6'h15;
            i_axi_awaddr = 28'h0000_200;
            i_axi_awlen = 8'h00;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b00;
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0011;
            i_axi_awprot = 3'b010;
            i_axi_awqos = 4'b0000;
            
            wait_clk();
            if (o_axi_awready) begin
                i_axi_awvalid = 0;
            end
            
            // Send data
            i_axi_wvalid = 1;
            i_axi_wdata = 32'h1234_5678;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            
            wait_clk();
            if (o_axi_wready) begin
                i_axi_wvalid = 0;
            end
            
            // Wait for Wishbone transaction to start
            repeat (2) wait_clk();
            
            // Assert reset while Wishbone is active
            i_axi_reset_n = 0;
            wait_clk();
            
            // Check reset state
            check_reset_state("reset_with_wb_activity");
            
            $display("  reset_with_wb_activity scenario passed");
        end
    endtask
    
    // Main test flow
    initial begin
        $display("Starting REQ_RESET testbench...");
        
        // Test reset_asserted
        test_reset_asserted();
        
        // Test reset_release
        test_reset_release();
        
        // Test reset during operation
        test_reset_during_operation();
        
        // Test reset with Wishbone activity
        test_reset_with_wb_activity();
        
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
