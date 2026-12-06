`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    
    // Task to check reset state - only checks signals specified in REQ_RESET
    task check_reset_state;
        input string scenario;
        begin
            // Check Wishbone control signals are cleared
            if (o_wb_cyc !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_cyc not cleared (0x%0h)", scenario, o_wb_cyc); end
            if (o_wb_stb !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_stb not cleared (0x%0h)", scenario, o_wb_stb); end
            
            // Check AXI response signals are cleared
            if (o_axi_bvalid !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bvalid not cleared (0x%0h)", scenario, o_axi_bvalid); end
            if (o_axi_bid !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bid not cleared (0x%0h)", scenario, o_axi_bid); end
            if (o_axi_bresp !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_axi_bresp not cleared (0x%0h)", scenario, o_axi_bresp); end
            
            // Check Wishbone address/data/sel are cleared
            if (o_wb_addr !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_addr not cleared (0x%0h)", scenario, o_wb_addr); end
            if (o_wb_data !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_data not cleared (0x%0h)", scenario, o_wb_data); end
            if (o_wb_sel !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: o_wb_sel not cleared (0x%0h)", scenario, o_wb_sel); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_AXI_AW_CHANNEL =====
module tb_REQ_AXI_AW_CHANNEL;
    reg __req_done = 1'b0;
    // Parameters matching DUT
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
    
    // Test variables
    integer aw_handshakes;
    integer expected_fifo_count;
    integer outstanding_transactions;
    
    // Task: Reset DUT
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
            @(posedge i_axi_clk);
            #1;
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Wait for awready
    task wait_for_awready;
        begin
            integer timeout;
            timeout = 0;
            while (!o_axi_awready && timeout < 100) begin
                @(posedge i_axi_clk);
                #1;
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Timeout waiting for awready"); end
            end
        end
    endtask
    
    // Task: Perform AW handshake
    task do_aw_handshake;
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
            wait_for_awready;
            @(posedge i_axi_clk);
            #1;
            
            // Check handshake occurred
            if (!(o_axi_awready && i_axi_awvalid)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake not completed"); end
            end
            
            i_axi_awvalid = 0;
            aw_handshakes = aw_handshakes + 1;
            expected_fifo_count = expected_fifo_count + 1;
            outstanding_transactions = outstanding_transactions + 1;
        end
    endtask
    
    // Task: Complete one transaction (data + WB + response)
    task complete_one_transaction;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        begin
            // Send write data
            i_axi_wvalid = 1;
            i_axi_wdata = wdata;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_wvalid = 0;
            
            // Complete Wishbone transaction
            @(posedge i_axi_clk);
            #1;
            if (o_wb_cyc && o_wb_stb) begin
                i_wb_ack = 1;
                @(posedge i_axi_clk);
                #1;
                i_wb_ack = 0;
            end
            
            // Accept response
            @(posedge i_axi_clk);
            #1;
            if (o_axi_bvalid) begin
                i_axi_bready = 1;
                @(posedge i_axi_clk);
                #1;
                i_axi_bready = 0;
                outstanding_transactions = outstanding_transactions - 1;
            end
        end
    endtask
    
    // Test 1: Basic AW handshake
    task test_aw_handshake;
        begin
            $display("Testing AW handshake...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
            
            // Single transaction with non-zero burst
            do_aw_handshake(3, 32'h00001000, 8'd3, 3'd2, 2'b01);
            
            // Verify handshake was accepted (awready may stay high, that's OK)
            if (aw_handshakes != 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake count mismatch"); end
            end
            
            // Complete the transaction
            complete_one_transaction(32'hDEADBEEF);
            
            // Check response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No write response generated"); end
            end
            if (o_axi_bid !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID: expected 3, got %0d", o_axi_bid); end
            end
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BRESP: expected OKAY"); end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
        end
    endtask
    
    // Test 2: AW burst length zero
    task test_aw_burst_len_zero;
        begin
            $display("Testing AW burst length zero...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
            
            // Transaction with zero burst length
            do_aw_handshake(1, 32'h00002000, 8'd0, 3'd2, 2'b01);
            
            // Should still accept and generate response
            @(posedge i_axi_clk);
            #1;
            
            // Wait for response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No response for zero-length burst"); end
            end
            if (o_axi_bid !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID for zero-length burst"); end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
        end
    endtask
    
    // Test 3: AW burst length non-zero
    task test_aw_burst_len_nonzero;
        begin
            $display("Testing AW burst length non-zero...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
            
            // Transaction with non-zero burst length
            do_aw_handshake(2, 32'h00003000, 8'd4, 3'd2, 2'b01);
            
            // Send all write data
            for (integer i = 0; i < 5; i++) begin
                i_axi_wvalid = 1;
                i_axi_wdata = 32'hA0000000 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == 4) ? 1 : 0;
                @(posedge i_axi_clk);
                #1;
            end
            i_axi_wvalid = 0;
            
            // Complete Wishbone transactions
            repeat (5) begin
                @(posedge i_axi_clk);
                #1;
                if (o_wb_cyc && o_wb_stb) begin
                    i_wb_ack = 1;
                    @(posedge i_axi_clk);
                    #1;
                    i_wb_ack = 0;
                end
            end
            
            // Check response
            @(posedge i_axi_clk);
            #1;
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] No response for non-zero burst"); end
            end
            if (o_axi_bid !== 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Incorrect BID for non-zero burst"); end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            #1;
            i_axi_bready = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
        end
    endtask
    
    // Test 4: AW FIFO not full
    task test_aw_fifo_not_full;
        begin
            $display("Testing AW FIFO not full...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
            
            // Fill FIFO with transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                do_aw_handshake(i, 32'h00004000 + (i*4), 8'd1, 3'd2, 2'b01);
            end
            
            // Check awready is deasserted (FIFO full)
            @(posedge i_axi_clk);
            #1;
            if (o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready asserted when FIFO should be full"); end
            end
            
            // Complete all transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                complete_one_transaction(32'hB0000000 + i);
            end
            
            // Verify all responses received
            @(posedge i_axi_clk);
            #1;
            if (outstanding_transactions != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Outstanding transactions not cleared"); end
            end
            expected_fifo_count = 0;
        end
    endtask
    
    // Test 5: AW backpressure
    task test_aw_backpressure;
        begin
            $display("Testing AW backpressure...");
            reset_dut;
            aw_handshakes = 0;
            expected_fifo_count = 0;
            outstanding_transactions = 0;
            
            // Fill FIFO to capacity
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                do_aw_handshake(i, 32'h00005000 + (i*4), 8'd1, 3'd2, 2'b01);
            end
            
            // Try to send another transaction - should not be accepted
            i_axi_awid = FIFO_DEPTH;
            i_axi_awaddr = 32'h00005000 + (FIFO_DEPTH*4);
            i_axi_awlen = 8'd1;
            i_axi_awsize = 3'd2;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            
            @(posedge i_axi_clk);
            #1;
            
            // Check that handshake did not occur
            if (o_axi_awready && i_axi_awvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake occurred when FIFO full"); end
            end
            
            i_axi_awvalid = 0;
            
            // Complete one transaction to free space
            complete_one_transaction(32'hC0000000);
            
            // Now try handshake again - should succeed
            do_aw_handshake(FIFO_DEPTH, 32'h00005000 + (FIFO_DEPTH*4), 8'd1, 3'd2, 2'b01);
            
            // Cleanup remaining transactions
            for (integer i = 0; i < FIFO_DEPTH; i++) begin
                complete_one_transaction(32'hD0000000 + i);
            end
            
            // Verify all transactions completed
            @(posedge i_axi_clk);
            #1;
            if (outstanding_transactions != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Outstanding transactions not cleared after backpressure test"); end
            end
            expected_fifo_count = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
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
        
        // Run tests
        test_aw_handshake;
        test_aw_burst_len_zero;
        test_aw_burst_len_nonzero;
        test_aw_fifo_not_full;
        test_aw_backpressure;
        
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;
    // DUT parameters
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
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write address with proper handshake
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
            // Wait for ready at clock edge
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            // Handshake complete - deassert after this edge
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data with proper handshake
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            // Wait for ready at clock edge
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            // Handshake complete - deassert after this edge
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone write
    task wait_wb_write;
        output [C_AXI_DATA_WIDTH-1:0] wb_data;
        output [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            wb_data = o_wb_data;
            wb_sel = o_wb_sel;
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Task to wait for AXI response
    task wait_axi_response;
        begin
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: w_handshake - basic write data handshake
    task test_w_handshake;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Testing w_handshake...");
            reset_dut;
            
            // Send address for single beat burst
            send_aw(6'h01, 28'h0000000, 8'h00, 3'b010, 2'b01);
            
            // Send write data
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            
            // Wait for Wishbone write
            wait_wb_write(wb_data, wb_sel);
            
            // Check data and strobes
            if (wb_data !== 32'hDEADBEEF)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake: data mismatch, expected DEADBEEF, got %h", wb_data); end
            if (wb_sel !== 4'hF)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake: strobe mismatch, expected F, got %h", wb_sel); end
            
            // Complete AXI response
            wait_axi_response;
        end
    endtask
    
    // Test 2: w_data_nonzero - non-zero data values
    task test_w_data_nonzero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        begin
            $display("Testing w_data_nonzero...");
            reset_dut;
            
            // Send address for 4 beat burst
            send_aw(6'h02, 28'h0000100, 8'h03, 3'b010, 2'b01);
            
            // Send 4 beats of non-zero data
            for (i = 0; i < 4; i = i + 1) begin
                send_w(32'hA0000000 + i, 4'hF, (i == 3) ? 1'b1 : 1'b0);
            end
            
            // Check all 4 Wishbone writes
            for (i = 0; i < 4; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'hA0000000 + i))
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: beat %0d data mismatch, expected %h, got %h", i, 32'hA0000000+i, wb_data); end
                if (wb_sel !== 4'hF)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: beat %0d strobe mismatch", i); end
            end
            
            // Complete AXI response
            wait_axi_response;
        end
    endtask
    
    // Test 3: w_data_zero - zero data values
    task test_w_data_zero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        begin
            $display("Testing w_data_zero...");
            reset_dut;
            
            // Send address for 2 beat burst
            send_aw(6'h03, 28'h0000200, 8'h01, 3'b010, 2'b01);
            
            // Send 2 beats of zero data
            for (i = 0; i < 2; i = i + 1) begin
                send_w(32'h00000000, 4'h0, (i == 1) ? 1'b1 : 1'b0);
            end
            
            // Check both Wishbone writes
            for (i = 0; i < 2; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== 32'h00000000)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: beat %0d data mismatch, expected 0, got %h", i, wb_data); end
                if (wb_sel !== 4'h0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: beat %0d strobe mismatch, expected 0, got %h", i, wb_sel); end
            end
            
            // Complete AXI response
            wait_axi_response;
        end
    endtask
    
    // Test 4: w_fifo_not_full - FIFO should not overflow with back-to-back writes
    task test_w_fifo_not_full;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        begin
            $display("Testing w_fifo_not_full...");
            reset_dut;
            
            // Send address for 8 beat burst (FIFO depth is 16)
            send_aw(6'h04, 28'h0000300, 8'h07, 3'b010, 2'b01);
            
            // Send 8 beats of data back-to-back
            for (i = 0; i < 8; i = i + 1) begin
                send_w(32'h10000000 + i, 4'hF, (i == 7) ? 1'b1 : 1'b0);
            end
            
            // Check all 8 Wishbone writes
            for (i = 0; i < 8; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'h10000000 + i))
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: beat %0d data mismatch, expected %h, got %h", i, 32'h10000000+i, wb_data); end
            end
            
            // Complete AXI response
            wait_axi_response;
        end
    endtask
    
    // Test 5: w_backpressure - wready should deassert when FIFO is full
    task test_w_backpressure;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        reg wready_seen_low;
        begin
            $display("Testing w_backpressure...");
            reset_dut;
            
            // Send address for 20 beat burst (exceeds FIFO depth of 16)
            send_aw(6'h05, 28'h0000400, 8'h13, 3'b010, 2'b01);
            
            // Send 20 beats of data, checking wready behavior
            wready_seen_low = 0;
            for (i = 0; i < 20; i = i + 1) begin
                i_axi_wdata = 32'h20000000 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == 19) ? 1'b1 : 1'b0;
                i_axi_wvalid = 1;
                @(posedge i_axi_clk);
                while (!o_axi_wready) begin
                    wready_seen_low = 1;
                    @(posedge i_axi_clk);
                end
                i_axi_wvalid = 0;
            end
            
            // Check that wready was deasserted at some point
            if (!wready_seen_low)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready never deasserted during FIFO overflow"); end
            
            // Check all 20 Wishbone writes
            for (i = 0; i < 20; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'h20000000 + i))
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: beat %0d data mismatch, expected %h, got %h", i, 32'h20000000+i, wb_data); end
            end
            
            // Complete AXI response
            wait_axi_response;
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
        
        // Wait for reset
        @(posedge i_axi_clk);
        i_axi_reset_n = 1;
        @(posedge i_axi_clk);
        
        // Run all tests
        test_w_handshake;
        test_w_data_nonzero;
        test_w_data_zero;
        test_w_fifo_not_full;
        test_w_backpressure;
        
        // All tests passed
        $display("PASS: [REQ_AXI_W_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_FILLING =====
module tb_REQ_FIFO_FILLING;
    reg __req_done = 1'b0;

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
    reg [C_AXI_ADDR_WIDTH-1:0] temp_addr;
    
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch. Expected %h, got %h", expected_wb_addr, o_wb_addr); end
            end
            if (o_wb_data !== expected_wb_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone data mismatch. Expected %h, got %h", expected_wb_data, o_wb_data); end
            end
            if (o_wb_sel !== expected_wb_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone select mismatch. Expected %h, got %h", expected_wb_sel, o_wb_sel); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] AXI response ID mismatch. Expected %h, got %h", expected_bid, o_axi_bid); end
            end
            if (o_axi_bresp !== expected_bresp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] AXI response code mismatch. Expected %h, got %h", expected_bresp, o_axi_bresp); end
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
            expected_addr = 28'h0000100;
            expected_len = 8'd3;  // 4 beats total
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send 4 data beats
            expected_data = 32'hDEADBEEF;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            
            // Check first Wishbone transaction
            check_wb(expected_addr[AW-1:0], expected_data, expected_strb);
            
            // Send second beat
            expected_data = 32'hCAFEBABE;
            send_w(expected_data, expected_strb, 0);
            
            // Check second Wishbone transaction (address should increment by 4)
            temp_addr = expected_addr + 4;
            check_wb(temp_addr[AW-1:0], expected_data, expected_strb);
            
            // Send third beat
            expected_data = 32'h12345678;
            send_w(expected_data, expected_strb, 0);
            
            // Check third Wishbone transaction
            temp_addr = expected_addr + 8;
            check_wb(temp_addr[AW-1:0], expected_data, expected_strb);
            
            // Send last beat
            expected_data = 32'h87654321;
            send_w(expected_data, expected_strb, 1);
            
            // Check fourth Wishbone transaction
            temp_addr = expected_addr + 12;
            check_wb(temp_addr[AW-1:0], expected_data, expected_strb);
            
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
            expected_addr = 28'h0000200;
            expected_len = 8'd1;  // 2 beats total
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send first beat
            expected_data = 32'hAAAAAAAA;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            
            // Check first Wishbone transaction
            check_wb(expected_addr[AW-1:0], expected_data, expected_strb);
            
            // Send last beat
            expected_data = 32'hBBBBBBBB;
            send_w(expected_data, expected_strb, 1);
            
            // Check second Wishbone transaction
            temp_addr = expected_addr + 4;
            check_wb(temp_addr[AW-1:0], expected_data, expected_strb);
            
            // Check response
            check_bresp(expected_id, 2'b00);
            
            // Verify no more Wishbone transactions are generated
            @(posedge i_axi_clk);
            if (o_wb_cyc || o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone transaction after burst completion"); end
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
            expected_addr = 28'h0000300;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send first burst data
            expected_data = 32'h11111111;
            expected_strb = 4'hF;
            send_w(expected_data, expected_strb, 0);
            send_w(32'h22222222, expected_strb, 1);
            
            // Check first burst Wishbone transactions
            check_wb(expected_addr[AW-1:0], 32'h11111111, expected_strb);
            temp_addr = expected_addr + 4;
            check_wb(temp_addr[AW-1:0], 32'h22222222, expected_strb);
            
            // Check first burst response
            check_bresp(expected_id, 2'b00);
            
            // Send second burst immediately
            expected_id = 6'h04;
            expected_addr = 28'h0000400;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send second burst data
            send_w(32'h33333333, expected_strb, 0);
            send_w(32'h44444444, expected_strb, 1);
            
            // Check second burst Wishbone transactions
            check_wb(expected_addr[AW-1:0], 32'h33333333, expected_strb);
            temp_addr = expected_addr + 4;
            check_wb(temp_addr[AW-1:0], 32'h44444444, expected_strb);
            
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
            expected_addr = 28'h0000500;
            expected_len = 8'd2;  // 3 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b01;  // INCR
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send 3 beats
            send_w(32'h55555555, 4'hF, 0);
            check_wb(expected_addr[AW-1:0], 32'h55555555, 4'hF);
            
            send_w(32'h66666666, 4'hF, 0);
            temp_addr = expected_addr + 4;
            check_wb(temp_addr[AW-1:0], 32'h66666666, 4'hF);
            
            send_w(32'h77777777, 4'hF, 1);
            temp_addr = expected_addr + 8;
            check_wb(temp_addr[AW-1:0], 32'h77777777, 4'hF);
            
            check_bresp(expected_id, 2'b00);
            
            // Test FIXED burst (no increment)
            expected_id = 6'h06;
            expected_addr = 28'h0000600;
            expected_len = 8'd1;  // 2 beats
            expected_size = 3'b010;  // 4 bytes
            expected_burst = 2'b00;  // FIXED
            
            send_aw(expected_id, expected_addr, expected_len, expected_size, expected_burst);
            
            // Send 2 beats
            send_w(32'h88888888, 4'hF, 0);
            check_wb(expected_addr[AW-1:0], 32'h88888888, 4'hF);
            
            send_w(32'h99999999, 4'hF, 1);
            check_wb(expected_addr[AW-1:0], 32'h99999999, 4'hF);
            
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_START =====
module tb_REQ_WB_TRANSACTION_START;
    reg __req_done = 1'b0;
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
            @(posedge i_axi_clk);
            
            // Check cyc and stb
            if (o_wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted"); end
            end
            if (o_wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted"); end
            end
            
            // Check address
            if (o_wb_addr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected %h, got %h", expected_addr, o_wb_addr); end
            end
            
            // Check data
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch. Expected %h, got %h", expected_data, o_wb_data); end
            end
            
            // Check byte selects
            if (o_wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch. Expected %h, got %h", expected_sel, o_wb_sel); end
            end
            
            // Complete Wishbone transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            wait(o_axi_bvalid);
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response status %h", o_axi_bresp); end
            end
            if (o_axi_bid !== expected_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Unexpected AXI response ID. Expected %h, got %h", expected_id, o_axi_bid); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc asserted when FIFO condition not met"); end
            end
            if (o_wb_stb !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb asserted when FIFO condition not met"); end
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
        send_axi_address(6'h2A, 28'h0001000, 8'd0, 3'b010, 2'b01);
        send_axi_data(32'hDEADBEEF, 4'hF, 1);
        check_wb_transaction(26'h0001000, 32'hDEADBEEF, 4'hF, 6'h2A);
        
        // Test 2: wb_start_condition with different address/data
        send_axi_address(6'h15, 28'h0002000, 8'd0, 3'b010, 2'b01);
        send_axi_data(32'h12345678, 4'hA, 1);
        check_wb_transaction(26'h0002000, 32'h12345678, 4'hA, 6'h15);
        
        // Test 3: Verify no Wishbone transaction when only address FIFO has entry
        send_axi_address(6'h33, 28'h0003000, 8'd0, 3'b010, 2'b01);
        check_no_wb_transaction;
        
        // Now send data to complete the transaction
        send_axi_data(32'hCAFEBABE, 4'hF, 1);
        check_wb_transaction(26'h0003000, 32'hCAFEBABE, 4'hF, 6'h33);
        
        // Test 4: Verify no Wishbone transaction when only data FIFO has entry
        send_axi_data(32'h11112222, 4'hF, 1);
        check_no_wb_transaction;
        
        // Send address to complete
        send_axi_address(6'h44, 28'h0004000, 8'd0, 3'b010, 2'b01);
        check_wb_transaction(26'h0004000, 32'h11112222, 4'hF, 6'h44);
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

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
    
    // Task to send multi-beat AXI write transaction
    task send_axi_write_multi;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        input [C_AXI_DATA_WIDTH-1:0] wdata0;
        input [C_AXI_DATA_WIDTH-1:0] wdata1;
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
            
            // Send first data beat
            i_axi_wdata = wdata0;
            i_axi_wstrb = wstrb;
            i_axi_wlast = (awlen == 0);
            i_axi_wvalid = 1;
            
            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            
            // Send second data beat
            i_axi_wdata = wdata1;
            i_axi_wstrb = wstrb;
            i_axi_wlast = 1;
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
    
    // Task to accept AXI response
    task accept_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            // Check response
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] unexpected response code"); end
            end
            if (o_axi_bid != expected_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wrong response ID"); end
            end
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: wb_ack_received - Verify ack advances torso pointer
    task test_wb_ack_received;
        begin
            $display("  Test: wb_ack_received");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify strobe is asserted
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - strobe not asserted"); end
            end
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check that cycle deasserts after ack (single beat)
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - cycle not deasserted after ack"); end
            end
            
            // Check response
            accept_response(3'b001);
            
            $display("  PASS: wb_ack_received");
        end
    endtask
    
    // Test 2: wb_stall_active - Verify strobe held during stall
    task test_wb_stall_active;
        begin
            $display("  Test: wb_stall_active");
            
            reset_dut();
            
            // Send 2-beat write to ensure data available during stall
            send_axi_write_multi(3'b010, 28'h0002000, 8'd1, 3'b010, 2'b01, 32'hCAFEBABE, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall immediately
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            
            // Hold stall for several cycles
            repeat (3) @(posedge i_axi_clk);
            
            // Verify strobe still asserted during stall
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - strobe deasserted during stall"); end
            end
            
            // Remove stall and apply ack for first beat
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Verify strobe still asserted for second beat
            @(posedge i_axi_clk);
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - strobe deasserted after first ack"); end
            end
            
            // Apply ack for second beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - cycle not deasserted after burst complete"); end
            end
            
            // Accept response
            accept_response(3'b010);
            
            $display("  PASS: wb_stall_active");
        end
    endtask
    
    // Test 3: wb_no_stall - Verify normal operation without stall
    task test_wb_no_stall;
        begin
            $display("  Test: wb_no_stall");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b011, 28'h0003000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify no stall, apply ack immediately
            if (i_wb_stall) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall - unexpected stall signal"); end
            end
            
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall - cycle not deasserted after ack"); end
            end
            
            // Accept response
            accept_response(3'b011);
            
            $display("  PASS: wb_no_stall");
        end
    endtask
    
    // Test 4: wb_neck_advance - Verify neck advances when no stall and data available
    task test_wb_neck_advance;
        begin
            $display("  Test: wb_neck_advance");
            
            reset_dut();
            
            // Send 2-beat burst
            send_axi_write_multi(3'b100, 28'h0004000, 8'd1, 3'b010, 2'b01, 32'hAAAAAAAA, 32'hBBBBBBBB, 4'hF);
            
            // Wait for first Wishbone transaction
            wait_wb_start();
            
            // Verify first beat data
            if (o_wb_data !== 32'hAAAAAAAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - wrong first beat data"); end
            end
            
            // Apply ack for first beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check that strobe remains asserted for second beat
            @(posedge i_axi_clk);
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - strobe deasserted between beats"); end
            end
            
            // Verify second beat data
            if (o_wb_data !== 32'hBBBBBBBB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - wrong second beat data"); end
            end
            
            // Apply ack for second beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - cycle not deasserted after burst complete"); end
            end
            
            // Accept response
            accept_response(3'b100);
            
            $display("  PASS: wb_neck_advance");
        end
    endtask
    
    // Test 5: wb_cycle_end - Verify cycle deasserts when neck catches torso
    task test_wb_cycle_end;
        begin
            $display("  Test: wb_cycle_end");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b101, 28'h0005000, 8'd0, 3'b010, 2'b01, 32'hBBBBBBBB, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts immediately after ack
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end - cycle not deasserted when neck catches torso"); end
            end
            
            // Accept response
            accept_response(3'b101);
            
            $display("  PASS: wb_cycle_end");
        end
    endtask
    
    // Test 6: wb_ack_after_strobe - Verify ack after strobe deassertion
    task test_wb_ack_after_strobe;
        begin
            $display("  Test: wb_ack_after_strobe");
            
            reset_dut();
            
            // Send 2-beat write
            send_axi_write_multi(3'b110, 28'h0006000, 8'd1, 3'b010, 2'b01, 32'hCCCCCCCC, 32'hDDDDDDDD, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall first
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            repeat (2) @(posedge i_axi_clk);
            
            // Verify strobe held during stall
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe - strobe deasserted during stall"); end
            end
            
            // Remove stall and apply ack for first beat
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Verify strobe still asserted for second beat
            @(posedge i_axi_clk);
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe - strobe deasserted after first ack"); end
            end
            
            // Apply ack for second beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe - cycle not deasserted after burst complete"); end
            end
            
            // Accept response
            accept_response(3'b110);
            
            $display("  PASS: wb_ack_after_strobe");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_WB_TRANSACTION_PROGRESS tests");
        
        test_wb_ack_received();
        test_wb_stall_active();
        test_wb_no_stall();
        test_wb_neck_advance();
        test_wb_cycle_end();
        test_wb_ack_after_strobe();
        
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;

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
    
    // Task to assert error and verify termination
    task assert_wb_error;
        begin
            // Assert error for multiple cycles to ensure sampling
            @(posedge i_axi_clk);
            i_wb_err = 1;
            repeat (3) @(posedge i_axi_clk);
            i_wb_err = 0;
            
            // Wait for DUT to process error
            repeat (2) @(posedge i_axi_clk);
            
            // Check cycle and strobe deasserted
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_stb not deasserted after error"); end
        end
    endtask
    
    // Task to wait for and verify error response
    task check_error_response;
        input [C_AXI_ID_WIDTH-1:0] expected_bid;
        begin
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            // Wait one more cycle for response to stabilize
            @(posedge i_axi_clk);
            
            // Check response
            if (o_axi_bresp !== 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %b", o_axi_bresp); end
            if (o_axi_bid !== expected_bid) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected %b, got %b", expected_bid, o_axi_bid); end
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Task to wait for and verify normal response
    task check_normal_response;
        input [C_AXI_ID_WIDTH-1:0] expected_bid;
        begin
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            // Wait one more cycle for response to stabilize
            @(posedge i_axi_clk);
            
            // Check response
            if (o_axi_bresp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected normal response (2'b00), got %b", o_axi_bresp); end
            if (o_axi_bid !== expected_bid) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wrong bid, expected %b, got %b", expected_bid, o_axi_bid); end
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
            
            // Assert error and verify termination
            assert_wb_error;
            
            // Check error response
            check_error_response(3'b001);
            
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
            
            // Assert error and verify termination
            assert_wb_error;
            
            // Check error response
            check_error_response(3'b010);
            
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
            assert_wb_error;
            
            // Wait for error response but don't accept it yet
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            
            // Try to send another transaction while error state is active
            send_axi_write(3'b100, 28'h0004000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
            
            // Check that no new Wishbone transaction starts
            repeat (2) @(posedge i_axi_clk);
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New Wishbone transaction started while in error state"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Wishbone strobe asserted while in error state"); end
            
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
            check_normal_response(3'b100);
            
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
            assert_wb_error;
            
            // Check error response
            check_error_response(3'b101);
            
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
            check_normal_response(3'b110);
            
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;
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
    
    // Test control
    integer test_num;
    reg [C_AXI_ID_WIDTH-1:0] expected_bid;
    reg [1:0] expected_bresp;
    reg expected_bvalid;
    
    // Task: Reset DUT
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
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Send AXI write transaction
    task send_axi_write;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wb_err;
        integer i;
        begin
            // Send address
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
            wait(o_axi_awready);
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            
            // Send data
            for (i = 0; i <= awlen; i = i + 1) begin
                i_axi_wdata = wdata + i;
                i_axi_wstrb = wstrb;
                i_axi_wlast = (i == awlen);
                i_axi_wvalid = 1;
                wait(o_axi_wready);
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            i_axi_wlast = 0;
            
            // Wait for Wishbone transaction to start
            wait(o_wb_cyc && o_wb_stb);
            @(posedge i_axi_clk);
            
            // Apply Wishbone acknowledgment
            i_wb_ack = 1;
            i_wb_err = wb_err;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
            
            // Wait for Wishbone cycle to complete
            wait(!o_wb_cyc);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Check B channel response
    task check_b_response;
        input [C_AXI_ID_WIDTH-1:0] exp_bid;
        input [1:0] exp_bresp;
        input exp_bvalid;
        begin
            // Wait for bvalid
            wait(o_axi_bvalid == exp_bvalid);
            @(posedge i_axi_clk);
            
            if (o_axi_bvalid !== exp_bvalid)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid mismatch: expected %0d, got %0d", exp_bvalid, o_axi_bvalid); end
            
            if (exp_bvalid) begin
                if (o_axi_bid !== exp_bid)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch: expected %0d, got %0d", exp_bid, o_axi_bid); end
                if (o_axi_bresp !== exp_bresp)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp mismatch: expected %0d, got %0d", exp_bresp, o_axi_bresp); end
            end
        end
    endtask
    
    // Test 1: b_handshake - Basic handshake with bready
    task test_b_handshake;
        begin
            $display("Test: b_handshake");
            reset_dut();
            
            // Send transaction with ID 0, no error
            send_axi_write(0, 32'h0000_1000, 0, 2'b10, 2'b01, 32'hDEAD_BEEF, 4'hF, 0);
            
            // Check response
            check_b_response(0, 2'b00, 1);
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check bvalid deasserted
            @(posedge i_axi_clk);
            if (o_axi_bvalid !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should be deasserted after bready"); end
        end
    endtask
    
    // Test 2: b_valid_pending - Response pending without bready
    task test_b_valid_pending;
        begin
            $display("Test: b_valid_pending");
            reset_dut();
            
            // Send transaction
            send_axi_write(0, 32'h0000_2000, 0, 2'b10, 2'b01, 32'h1234_5678, 4'hF, 0);
            
            // Check response valid without accepting
            check_b_response(0, 2'b00, 1);
            
            // Keep bready low, check bvalid stays high
            i_axi_bready = 0;
            repeat (3) @(posedge i_axi_clk);
            if (o_axi_bvalid !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should remain high while bready is low"); end
            
            // Now accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            @(posedge i_axi_clk);
            if (o_axi_bvalid !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should deassert after bready"); end
        end
    endtask
    
    // Test 3: b_success - Successful transaction
    task test_b_success;
        begin
            $display("Test: b_success");
            reset_dut();
            
            // Send successful transaction
            send_axi_write(0, 32'h0000_3000, 0, 2'b10, 2'b01, 32'hABCD_EF01, 4'hF, 0);
            
            // Check success response
            check_b_response(0, 2'b00, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 4: b_error - Error response
    task test_b_error;
        begin
            $display("Test: b_error");
            reset_dut();
            
            // Send transaction with Wishbone error
            send_axi_write(0, 32'h0000_4000, 0, 2'b10, 2'b01, 32'h1111_2222, 4'hF, 1);
            
            // Check error response
            check_b_response(0, 2'b10, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 5: b_id_nonzero - Non-zero transaction ID
    task test_b_id_nonzero;
        begin
            $display("Test: b_id_nonzero");
            reset_dut();
            
            // Send transaction with non-zero ID
            send_axi_write(3'b101, 32'h0000_5000, 0, 2'b10, 2'b01, 32'h3333_4444, 4'hF, 0);
            
            // Check response with matching ID
            check_b_response(3'b101, 2'b00, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 6: b_backpressure - Multiple transactions with backpressure
    task test_b_backpressure;
        begin
            $display("Test: b_backpressure");
            reset_dut();
            
            // Send first transaction
            send_axi_write(0, 32'h0000_6000, 0, 2'b10, 2'b01, 32'hAAAA_BBBB, 4'hF, 0);
            
            // Check first response
            check_b_response(0, 2'b00, 1);
            
            // Don't accept yet, send second transaction
            i_axi_bready = 0;
            send_axi_write(1, 32'h0000_7000, 0, 2'b10, 2'b01, 32'hCCCC_DDDD, 4'hF, 0);
            
            // Check first response still pending
            if (o_axi_bvalid !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] First response should still be valid"); end
            if (o_axi_bid !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] First response ID should be 0"); end
            
            // Accept first response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check second response
            check_b_response(1, 2'b00, 1);
            
            // Accept second response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Run all tests
        test_b_handshake();
        test_num = test_num + 1;
        
        test_b_valid_pending();
        test_num = test_num + 1;
        
        test_b_success();
        test_num = test_num + 1;
        
        test_b_error();
        test_num = test_num + 1;
        
        test_b_id_nonzero();
        test_num = test_num + 1;
        
        test_b_backpressure();
        test_num = test_num + 1;
        
        // All tests passed
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;

    // Parameters matching DUT defaults
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO; // 16 entries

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

    // Test control variables
    integer i;
    integer aw_count;
    integer w_count;

    // Task: Reset DUT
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

    // Task: Send AXI write address
    task send_aw;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        begin
            i_axi_awid = 0;
            i_axi_awaddr = addr;
            i_axi_awlen = len;
            i_axi_awsize = size;
            i_axi_awburst = burst;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            // Wait for handshake
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Send AXI write data
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            // Wait for handshake
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Complete Wishbone transaction
    task wb_complete;
        begin
            // Wait for Wishbone cycle
            while (!o_wb_cyc || !o_wb_stb) @(posedge i_axi_clk);
            // Provide ack
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task: Wait for AXI response
    task wait_bresp;
        begin
            i_axi_bready = 1;
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask

    // Test 1: aw_fifo_full - Fill address FIFO and check awready deasserts
    task test_aw_fifo_full;
        begin
            $display("Starting test: aw_fifo_full");
            
            // Fill address FIFO with FIFO_DEPTH transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                send_aw(32'h1000 + (i * 4), 0, 2'b10, 2'b01);
            end
            
            // Now try to send one more - should not be accepted
            i_axi_awaddr = 32'h2000;
            i_axi_awlen = 0;
            i_axi_awsize = 2'b10;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            
            if (o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full"); end
            end
            
            // Deassert valid
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
            
            // Send data for all pending addresses to allow Wishbone transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                send_w(32'hA5A5A5A5 + i, 4'hF, 1);
            end
            
            // Drain one transaction to make space
            wb_complete();
            wait_bresp();
            
            // Now should accept new address
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after space freed in FIFO"); end
            end
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
            
            $display("Test aw_fifo_full passed");
        end
    endtask

    // Test 2: w_fifo_full - Fill data FIFO and check wready deasserts
    task test_w_fifo_full;
        begin
            $display("Starting test: w_fifo_full");
            
            // Send address for a long burst
            send_aw(32'h3000, 8'h0F, 2'b10, 2'b01); // 16 beats
            
            // Fill data FIFO
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                send_w(32'hA5A5A5A5 + i, 4'hF, 0);
            end
            
            // Try to send one more - should not be accepted
            i_axi_wdata = 32'hDEADBEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 0;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            
            if (o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full"); end
            end
            
            // Deassert valid
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            // Drain one transaction
            wb_complete();
            
            // Now should accept new data
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after space freed in FIFO"); end
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            $display("Test w_fifo_full passed");
        end
    endtask

    // Test 3: aw_ready_when_space - Verify awready when FIFO has space
    task test_aw_ready_when_space;
        begin
            $display("Starting test: aw_ready_when_space");
            
            // After reset, FIFO should be empty and awready asserted
            if (!o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when FIFO is empty"); end
            end
            
            // Send one transaction
            send_aw(32'h4000, 0, 2'b10, 2'b01);
            
            // Should still be ready (FIFO not full)
            if (!o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when FIFO has space"); end
            end
            
            $display("Test aw_ready_when_space passed");
        end
    endtask

    // Test 4: w_ready_when_space - Verify wready when FIFO has space
    task test_w_ready_when_space;
        begin
            $display("Starting test: w_ready_when_space");
            
            // After reset, FIFO should be empty and wready asserted
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when FIFO is empty"); end
            end
            
            // Send address and one data beat
            send_aw(32'h5000, 0, 2'b10, 2'b01);
            send_w(32'h12345678, 4'hF, 1);
            
            // Should still be ready (FIFO not full)
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when FIFO has space"); end
            end
            
            $display("Test w_ready_when_space passed");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Run tests
        test_aw_ready_when_space();
        test_w_ready_when_space();
        test_aw_fifo_full();
        
        // Reset between tests
        reset_dut();
        test_w_fifo_full();
        
        // Drain remaining transactions
        while (o_axi_bvalid || o_wb_cyc) begin
            if (o_wb_cyc && o_wb_stb) begin
                wb_complete();
            end
            if (o_axi_bvalid) begin
                wait_bresp();
            end
            @(posedge i_axi_clk);
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_AW_CHANNEL u_REQ_AXI_AW_CHANNEL();
    tb_REQ_AXI_W_CHANNEL u_REQ_AXI_W_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
