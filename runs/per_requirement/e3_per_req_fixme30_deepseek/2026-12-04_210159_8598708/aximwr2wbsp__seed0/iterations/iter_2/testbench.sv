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
    
    // Task to check reset state (only signals specified in REQ_RESET)
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check AXI response outputs (must be cleared)
            if (o_axi_bvalid !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bvalid not cleared after reset", test_name); end
            if (o_axi_bid !== {C_AXI_ID_WIDTH{1'b0}})
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bid not cleared after reset", test_name); end
            if (o_axi_bresp !== 2'b00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_axi_bresp not cleared after reset", test_name); end
            
            // Check Wishbone outputs (must be cleared)
            if (o_wb_cyc !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_cyc not cleared after reset", test_name); end
            if (o_wb_stb !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_stb not cleared after reset", test_name); end
            if (o_wb_addr !== {AW{1'b0}})
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_addr not cleared after reset", test_name); end
            if (o_wb_data !== {C_AXI_DATA_WIDTH{1'b0}})
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_data not cleared after reset", test_name); end
            if (o_wb_sel !== {(C_AXI_DATA_WIDTH/8){1'b0}})
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s: o_wb_sel not cleared after reset", test_name); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_awready not asserted after reset release"); end
            if (o_axi_wready !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_wready not asserted after reset release"); end
            
            // Complete the transaction
            @(posedge i_axi_clk);
            #1;
            i_axi_awvalid = 1'b0;
            i_axi_wvalid = 1'b0;
            
            // Wait for Wishbone transaction to start
            @(posedge i_axi_clk);
            #1;
            
            if (o_wb_cyc !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_cyc not asserted after reset release"); end
            if (o_wb_stb !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_stb not asserted after reset release"); end
            if (o_wb_addr !== 26'h0000000)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_addr incorrect after reset release"); end
            if (o_wb_data !== 32'h12345678)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_data incorrect after reset release"); end
            if (o_wb_sel !== 4'b1111)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_wb_sel incorrect after reset release"); end
            
            // Acknowledge the Wishbone transaction
            i_wb_ack = 1'b1;
            @(posedge i_axi_clk);
            #1;
            i_wb_ack = 1'b0;
            
            // Check for AXI response
            @(posedge i_axi_clk);
            #1;
            
            if (o_axi_bvalid !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bvalid not asserted after transaction"); end
            if (o_axi_bid !== 6'b000001)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bid incorrect after transaction"); end
            if (o_axi_bresp !== 2'b00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_release: o_axi_bresp incorrect after transaction"); end
            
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_during_transaction: o_axi_awready not asserted after reset release"); end
            if (o_axi_wready !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_during_transaction: o_axi_wready not asserted after reset release"); end
            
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
    
    // Test state
    integer aw_handshake_count;
    integer test_id;
    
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
    
    // Task to perform AW handshake with timeout
    task do_aw_handshake;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [1:0] awburst;
        integer timeout_count;
        begin
            i_axi_awid = awid;
            i_axi_awaddr = awaddr;
            i_axi_awlen = awlen;
            i_axi_awburst = awburst;
            i_axi_awvalid = 1;
            
            // Wait for handshake with timeout
            timeout_count = 0;
            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 10) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake timeout"); end
                end
            end
            
            // Check handshake occurred
            if (!(o_axi_awready && i_axi_awvalid)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW handshake not completed"); end
            end
            
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            aw_handshake_count = aw_handshake_count + 1;
        end
    endtask
    
    // Task to send write data for a burst
    task send_write_data;
        input [7:0] burst_len;
        input [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        integer timeout_count;
        begin
            for (i = 0; i <= burst_len; i = i + 1) begin
                i_axi_wdata = data + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == burst_len) ? 1'b1 : 1'b0;
                i_axi_wvalid = 1;
                
                // Wait for wready
                timeout_count = 0;
                while (!o_axi_wready) begin
                    @(posedge i_axi_clk);
                    timeout_count = timeout_count + 1;
                    if (timeout_count > 10) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] W ready timeout"); end
                    end
                end
                
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to drain one Wishbone transaction
    task drain_wb_transaction;
        integer timeout_count;
        begin
            // Wait for Wishbone transaction
            timeout_count = 0;
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 20) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Wishbone transaction timeout"); end
                end
            end
            
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            timeout_count = 0;
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 20) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AXI response timeout"); end
                end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: Basic AW handshake
    task test_aw_handshake;
        begin
            $display("Testing AW handshake...");
            reset_dut();
            
            // Check awready is high after reset
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after reset"); end
            end
            
            // Perform handshake with valid data
            do_aw_handshake(3'b101, 28'h0000_100, 8'd4, 2'b01);
            send_write_data(8'd4, 32'hA5A5A5A5);
            
            // Drain the transaction
            drain_wb_transaction();
            
            // Verify handshake count
            if (aw_handshake_count != 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake count mismatch"); end
            end
        end
    endtask
    
    // Test 2: AW burst length zero
    task test_aw_burst_len_zero;
        begin
            $display("Testing AW burst length zero...");
            reset_dut();
            
            // Perform handshake with zero burst length
            do_aw_handshake(3'b010, 28'h0000_200, 8'd0, 2'b01);
            send_write_data(8'd0, 32'h12345678);
            
            // Drain the transaction
            drain_wb_transaction();
            
            // Check that awready is still high (should accept more)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after zero-length burst"); end
            end
        end
    endtask
    
    // Test 3: AW burst length non-zero
    task test_aw_burst_len_nonzero;
        begin
            $display("Testing AW burst length non-zero...");
            reset_dut();
            
            // Perform handshake with non-zero burst length
            do_aw_handshake(3'b110, 28'h0000_300, 8'd8, 2'b01);
            send_write_data(8'd8, 32'hDEADBEEF);
            
            // Drain all transactions in the burst
            drain_wb_transaction();
            
            // Check that awready is still high (should accept more)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after non-zero burst"); end
            end
        end
    endtask
    
    // Test 4: AW FIFO not full
    task test_aw_fifo_not_full;
        integer i;
        begin
            $display("Testing AW FIFO not full...");
            reset_dut();
            
            // Fill FIFO with multiple transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                do_aw_handshake(i[5:0], 28'h0000_400 + (i*4), 8'd1, 2'b01);
                send_write_data(8'd1, 32'h0000_0000 + i);
            end
            
            // Check awready is low (FIFO full)
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not low when FIFO full"); end
            end
            
            // Try to send another transaction - should not be accepted
            i_axi_awid = 6'd20;
            i_axi_awaddr = 28'h0000_800;
            i_axi_awlen = 8'd1;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] AW accepted when FIFO full"); end
            end
            i_axi_awvalid = 0;
            
            // Drain FIFO by completing Wishbone transactions
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                drain_wb_transaction();
            end
            
            // Check awready is high again
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not high after FIFO drained"); end
            end
        end
    endtask
    
    // Test 5: AW backpressure
    task test_aw_backpressure;
        integer i;
        begin
            $display("Testing AW backpressure...");
            reset_dut();
            
            // Fill FIFO to create backpressure
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                do_aw_handshake(i[5:0], 28'h0000_900 + (i*4), 8'd1, 2'b01);
                send_write_data(8'd1, 32'h0000_0000 + i);
            end
            
            // Verify awready is low
            @(posedge i_axi_clk);
            if (o_axi_awready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Backpressure not applied"); end
            end
            
            // Attempt handshake while backpressured
            i_axi_awid = 6'd30;
            i_axi_awaddr = 28'h0000_A00;
            i_axi_awlen = 8'd1;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            
            // Verify no handshake occurred
            if (o_axi_awready && i_axi_awvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake occurred during backpressure"); end
            end
            
            i_axi_awvalid = 0;
            
            // Drain one transaction
            drain_wb_transaction();
            
            // Now try handshake again
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (!(o_axi_awready && i_axi_awvalid)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Handshake failed after backpressure released"); end
            end
            i_axi_awvalid = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        aw_handshake_count = 0;
        test_id = 0;
        
        // Run all tests
        test_aw_handshake();
        test_aw_burst_len_zero();
        test_aw_burst_len_nonzero();
        test_aw_fifo_not_full();
        test_aw_backpressure();
        
        // All tests passed
        $display("PASS: [REQ_AXI_AW_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Testbench timeout"); end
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
            repeat (5) @(posedge i_axi_clk);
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
            
            // Wait for awready on clock edge
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            // Deassert valid after handshake
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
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
            
            // Wait for wready on clock edge
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            // Deassert valid after handshake
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to wait for Wishbone write with proper sampling
    task wait_wb_write;
        output [C_AXI_DATA_WIDTH-1:0] wb_data;
        output [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            // Wait for Wishbone transaction
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Sample data after edge
            @(negedge i_axi_clk);
            wb_data = o_wb_data;
            wb_sel = o_wb_sel;
            // Complete transaction
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Task to wait for AXI response
    task wait_axi_response;
        begin
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: w_handshake - basic write data handshake
    task test_w_handshake;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_handshake");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h01, 28'h0000000, 8'h00, 3'b010, 2'b01);
            
            // Send data
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'hDEADBEEF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake data mismatch: expected DEADBEEF, got %h", wb_data); end
            end
            if (wb_sel !== 4'hF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake strobe mismatch: expected F, got %h", wb_sel); end
            end
            
            // Wait for response
            wait_axi_response();
            
            $display("PASS: w_handshake");
        end
    endtask
    
    // Test 2: w_data_nonzero - non-zero data transfer
    task test_w_data_nonzero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_data_nonzero");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h02, 28'h0000100, 8'h00, 3'b010, 2'b01);
            
            // Send non-zero data
            send_w(32'h12345678, 4'hA, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'h12345678) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero data mismatch: expected 12345678, got %h", wb_data); end
            end
            if (wb_sel !== 4'hA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero strobe mismatch: expected A, got %h", wb_sel); end
            end
            
            // Wait for response
            wait_axi_response();
            
            $display("PASS: w_data_nonzero");
        end
    endtask
    
    // Test 3: w_data_zero - zero data transfer
    task test_w_data_zero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_data_zero");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h03, 28'h0000200, 8'h00, 3'b010, 2'b01);
            
            // Send zero data
            send_w(32'h00000000, 4'h0, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'h00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero data mismatch: expected 00000000, got %h", wb_data); end
            end
            if (wb_sel !== 4'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero strobe mismatch: expected 0, got %h", wb_sel); end
            end
            
            // Wait for response
            wait_axi_response();
            
            $display("PASS: w_data_zero");
        end
    endtask
    
    // Test 4: w_fifo_not_full - multiple beats without overflow
    task test_w_fifo_not_full;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        begin
            $display("Test: w_fifo_not_full");
            reset_dut();
            
            // Send address for 4-beat burst
            send_aw(6'h04, 28'h0000300, 8'h03, 3'b010, 2'b01);
            
            // Send 4 beats of data
            for (i = 0; i < 4; i = i + 1) begin
                send_w(32'hA0000000 + i, 4'hF, (i == 3) ? 1'b1 : 1'b0);
            end
            
            // Check all 4 Wishbone transactions
            for (i = 0; i < 4; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'hA0000000 + i)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d data mismatch: expected %h, got %h", i, 32'hA0000000+i, wb_data); end
                end
                if (wb_sel !== 4'hF) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d strobe mismatch: expected F, got %h", i, wb_sel); end
                end
            end
            
            // Wait for response
            wait_axi_response();
            
            $display("PASS: w_fifo_not_full");
        end
    endtask
    
    // Test 5: w_backpressure - data with Wishbone stall
    task test_w_backpressure;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_backpressure");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h05, 28'h0000400, 8'h00, 3'b010, 2'b01);
            
            // Send data
            send_w(32'hCAFEBABE, 4'hF, 1'b1);
            
            // Wait for Wishbone transaction
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            
            // Assert stall
            i_wb_stall = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_wb_stall = 0;
            
            // Complete transaction
            @(negedge i_axi_clk);
            wb_data = o_wb_data;
            wb_sel = o_wb_sel;
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            if (wb_data !== 32'hCAFEBABE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure data mismatch: expected CAFEBABE, got %h", wb_data); end
            end
            if (wb_sel !== 4'hF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure strobe mismatch: expected F, got %h", wb_sel); end
            end
            
            // Wait for response
            wait_axi_response();
            
            $display("PASS: w_backpressure");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_w_handshake();
        test_w_data_nonzero();
        test_w_data_zero();
        test_w_fifo_not_full();
        test_w_backpressure();
        
        // All tests passed
        $display("PASS: [REQ_AXI_W_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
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
    
    // Task to send AXI write address with proper handshake timing
    task send_aw;
        input [C_AXI_ID_WIDTH-1:0] awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0] awlen;
        input [2:0] awsize;
        input [1:0] awburst;
        begin
            // Set address channel signals
            i_axi_awid = awid;
            i_axi_awaddr = awaddr;
            i_axi_awlen = awlen;
            i_axi_awsize = awsize;
            i_axi_awburst = awburst;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            
            // Assert valid and wait for ready
            i_axi_awvalid = 1;
            @(posedge i_axi_clk); // DUT samples on this edge
            while (!o_axi_awready) @(posedge i_axi_clk);
            
            // De-assert valid after handshake
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write data with proper handshake timing
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            // Set data channel signals
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            
            // Assert valid and wait for ready
            i_axi_wvalid = 1;
            @(posedge i_axi_clk); // DUT samples on this edge
            while (!o_axi_wready) @(posedge i_axi_clk);
            
            // De-assert valid after handshake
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
            
            // Wait one more cycle for outputs to settle
            @(posedge i_axi_clk);
            
            // Check address
            if (o_wb_addr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch: expected %h, got %h", 
                       expected_addr, o_wb_addr); end
            end
            
            // Check data
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone data mismatch: expected %h, got %h", 
                       expected_data, o_wb_data); end
            end
            
            // Check byte selects
            if (o_wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone byte select mismatch: expected %h, got %h", 
                       expected_sel, o_wb_sel); end
            end
            
            // Acknowledge transaction
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to wait for and check AXI response
    task check_axi_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            if (o_axi_bid !== expected_id) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Response ID mismatch: expected %h, got %h", 
                       expected_id, o_axi_bid); end
            end
            
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp); end
            end
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
            check_axi_response(6'h01);
            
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected Wishbone transaction after last beat"); end
            end
            
            // Wait for response
            check_axi_response(6'h02);
            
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
            check_axi_response(6'h03);
            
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
            check_axi_response(6'h04);
            
            $display("  filling_increment passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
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
    
    // Test variables
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [AW-1:0] expected_addr;
    reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
    integer test_count;
    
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
    task send_axi_address;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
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
            
            // Wait for address handshake
            while (!o_axi_awready) @(posedge i_axi_clk);
            
            // Deassert address valid after handshake
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data
    task send_axi_data;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            
            // Wait for data handshake
            while (!o_axi_wready) @(posedge i_axi_clk);
            
            // Deassert data valid after handshake
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction
    task wait_for_wb_transaction;
        begin
            // Wait for cyc and stb to be asserted
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Sample after settling
            @(negedge i_axi_clk);
        end
    endtask
    
    // Task to complete Wishbone transaction and get AXI response
    task complete_transaction;
        begin
            // Assert Wishbone acknowledge
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Wait for response to complete
            repeat (2) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send complete AXI transaction (address + data)
    task send_axi_transaction;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            // Send address first
            send_axi_address(id, addr, len, size, burst);
            
            // Send data
            send_axi_data(data, strb, last);
            
            // Wait additional cycles for DUT to process FIFO entries
            repeat (3) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_start_condition - Verify transaction starts when both FIFOs have entries
    task test_wb_start_condition;
        begin
            $display("  Testing wb_start_condition...");
            reset_dut();
            
            // Send address and data together
            expected_addr = 26'h0000001;  // Non-zero address
            expected_data = 32'hDEADBEEF; // Non-zero data
            expected_sel = 4'hF;          // All byte lanes
            
            send_axi_transaction(3'h1, 28'h0000001, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for Wishbone transaction to start
            wait_for_wb_transaction();
            
            // Check cyc and stb are asserted
            if (!o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not asserted when FIFOs have entries"); end
            end
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not asserted when FIFOs have entries"); end
            end
            
            // Complete the transaction
            complete_transaction();
            
            $display("  wb_start_condition passed");
        end
    endtask
    
    // Test 2: wb_cyc_asserted - Verify cyc remains asserted during transaction
    task test_wb_cyc_asserted;
        begin
            $display("  Testing wb_cyc_asserted...");
            reset_dut();
            
            // Send address and data
            expected_addr = 26'h0000002;
            expected_data = 32'h12345678;
            expected_sel = 4'hF;
            
            send_axi_transaction(3'h2, 28'h0000002, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify cyc is high
            if (o_wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not high during active transaction"); end
            end
            
            // Complete transaction
            complete_transaction();
            
            $display("  wb_cyc_asserted passed");
        end
    endtask
    
    // Test 3: wb_stb_asserted - Verify stb is asserted with valid data
    task test_wb_stb_asserted;
        begin
            $display("  Testing wb_stb_asserted...");
            reset_dut();
            
            // Send address and data
            expected_addr = 26'h0000003;
            expected_data = 32'hABCDEF01;
            expected_sel = 4'hF;
            
            send_axi_transaction(3'h3, 28'h0000003, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify stb is high
            if (o_wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not high during active transaction"); end
            end
            
            // Complete transaction
            complete_transaction();
            
            $display("  wb_stb_asserted passed");
        end
    endtask
    
    // Test 4: wb_addr_nonzero - Verify address is correctly presented
    task test_wb_addr_nonzero;
        begin
            $display("  Testing wb_addr_nonzero...");
            reset_dut();
            
            // Send address and data with non-zero address
            expected_addr = 26'h0000ABC0;
            expected_data = 32'hCAFEBABE;
            expected_sel = 4'hF;
            
            send_axi_transaction(3'h4, 28'h0000ABC0, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify address
            if (o_wb_addr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] address mismatch. Expected %h, got %h", 
                       expected_addr, o_wb_addr); end
            end
            
            // Complete transaction
            complete_transaction();
            
            $display("  wb_addr_nonzero passed");
        end
    endtask
    
    // Test 5: wb_data_nonzero - Verify data is correctly presented
    task test_wb_data_nonzero;
        begin
            $display("  Testing wb_data_nonzero...");
            reset_dut();
            
            // Send address and data with non-zero data
            expected_addr = 26'h0000005;
            expected_data = 32'h0F0F0F0F;
            expected_sel = 4'hF;
            
            send_axi_transaction(3'h5, 28'h0000005, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify data
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] data mismatch. Expected %h, got %h", 
                       expected_data, o_wb_data); end
            end
            
            // Verify byte selects
            if (o_wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] byte select mismatch. Expected %h, got %h", 
                       expected_sel, o_wb_sel); end
            end
            
            // Complete transaction
            complete_transaction();
            
            $display("  wb_data_nonzero passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        $display("Starting REQ_WB_TRANSACTION_START tests...");
        
        // Run all tests
        test_wb_start_condition();
        test_count++;
        
        test_wb_cyc_asserted();
        test_count++;
        
        test_wb_stb_asserted();
        test_count++;
        
        test_wb_addr_nonzero();
        test_count++;
        
        test_wb_data_nonzero();
        test_count++;
        
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Test timeout"); end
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
    
    // Task to wait for Wishbone transaction start
    task wait_wb_start;
        begin
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            @(negedge i_axi_clk); // Synchronize to negedge after stb asserted
        end
    endtask
    
    // Task to wait for Wishbone transaction end
    task wait_wb_end;
        begin
            while (o_wb_cyc) @(posedge i_axi_clk);
            #1; // Allow outputs to settle
        end
    endtask
    
    // Task to apply ack on Wishbone bus
    task apply_wb_ack;
        begin
            @(negedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            @(negedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Task to check and consume AXI response
    task check_axi_response;
        input [1:0] expected_resp;
        begin
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp != expected_resp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] unexpected AXI response: expected %0d, got %0d", expected_resp, o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: wb_ack_received - Verify ack advances torso pointer
    task test_wb_ack_received;
        begin
            $display("  Test wb_ack_received");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd1, 28'h0001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify stb is asserted
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received: stb not asserted"); end
            end
            
            // Apply ack
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            // Verify cycle deasserted
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received: cycle not deasserted after ack"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
            $display("  PASS: wb_ack_received");
        end
    endtask
    
    // Test 2: wb_stall_active - Verify strobe held during stall
    task test_wb_stall_active;
        begin
            $display("  Test wb_stall_active");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd2, 28'h0002000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall at negedge, well before next posedge
            i_wb_stall = 1;
            
            // Check stb held for multiple cycles
            repeat (4) begin
                @(posedge i_axi_clk);
                #1; // Small delay to allow DUT to settle
                if (!o_wb_stb) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active: stb deasserted during stall"); end
                end
            end
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active: cycle not deasserted"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
            $display("  PASS: wb_stall_active");
        end
    endtask
    
    // Test 3: wb_no_stall - Verify normal operation without stall
    task test_wb_no_stall;
        begin
            $display("  Test wb_no_stall");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd3, 28'h0003000, 8'd0, 3'b010, 2'b01, 32'hA5A5A5A5, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify no stall
            if (i_wb_stall) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall: unexpected stall"); end
            end
            
            // Apply ack
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall: cycle not deasserted"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
            $display("  PASS: wb_no_stall");
        end
    endtask
    
    // Test 4: wb_neck_advance - Verify neck advances when no stall and data available
    task test_wb_neck_advance;
        begin
            $display("  Test wb_neck_advance");
            
            reset_dut();
            
            // Send 2-beat burst
            send_axi_write(3'd4, 28'h0004000, 8'd1, 3'b010, 2'b01, 32'h11111111, 4'hF);
            
            // Wait for first Wishbone transaction
            wait_wb_start();
            
            // Apply ack for first beat
            apply_wb_ack();
            
            // Check that stb remains asserted for second beat
            @(posedge i_axi_clk);
            #1;
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance: stb not asserted for second beat"); end
            end
            
            // Apply ack for second beat
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance: cycle not deasserted"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
            $display("  PASS: wb_neck_advance");
        end
    endtask
    
    // Test 5: wb_cycle_end - Verify cycle deasserted when neck catches torso
    task test_wb_cycle_end;
        begin
            $display("  Test wb_cycle_end");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd5, 28'h0005000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply ack
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            // Verify cycle and strobe deasserted
            #1;
            if (o_wb_cyc || o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end: cycle/strobe not deasserted"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
            $display("  PASS: wb_cycle_end");
        end
    endtask
    
    // Test 6: wb_ack_after_strobe - Verify ack after strobe deassertion
    task test_wb_ack_after_strobe;
        begin
            $display("  Test wb_ack_after_strobe");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd6, 28'h0006000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall first
            i_wb_stall = 1;
            @(posedge i_axi_clk);
            #1;
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            apply_wb_ack();
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe: cycle not deasserted"); end
            end
            
            // Check response
            check_axi_response(2'b00);
            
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;
    // DUT parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
    // DUT signals
    logic i_axi_clk;
    logic i_axi_reset_n;
    logic o_axi_awready;
    logic [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    logic [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    logic [7:0] i_axi_awlen;
    logic [2:0] i_axi_awsize;
    logic [1:0] i_axi_awburst;
    logic [0:0] i_axi_awlock;
    logic [3:0] i_axi_awcache;
    logic [2:0] i_axi_awprot;
    logic [3:0] i_axi_awqos;
    logic i_axi_awvalid;
    logic o_axi_wready;
    logic [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    logic [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    logic i_axi_wlast;
    logic i_axi_wvalid;
    logic [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    logic [1:0] o_axi_bresp;
    logic o_axi_bvalid;
    logic i_axi_bready;
    logic o_wb_cyc;
    logic o_wb_stb;
    logic [AW-1:0] o_wb_addr;
    logic [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    logic [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
    logic i_wb_ack;
    logic i_wb_stall;
    logic i_wb_err;
    
    // DUT instance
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
    
    // Testbench control
    integer test_num;
    
    // Clock generation
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Task: reset DUT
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
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: send AXI write address
    task send_aw;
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
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task: send AXI write data
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task: wait for WB transaction and assert error, hold until cycle terminates
    task wb_err_during_stb;
        begin
            // Wait for WB cycle and strobe
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Assert error and hold it
            i_wb_err = 1;
            // Wait for DUT to sample error and deassert cycle/strobe
            @(posedge i_axi_clk);
            while (o_wb_cyc || o_wb_stb) @(posedge i_axi_clk);
            // Check that both are deasserted
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_stb not deasserted after error"); end
            // Deassert error after cycle terminated
            i_wb_err = 0;
            // Wait for error to propagate through FIFO
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: wait for WB cycle and assert error during cycle (not strobe)
    task wb_err_during_cycle;
        begin
            // Wait for WB cycle
            @(posedge i_axi_clk);
            while (!o_wb_cyc) @(posedge i_axi_clk);
            // Wait for strobe to deassert (if it was asserted)
            @(posedge i_axi_clk);
            while (o_wb_stb) @(posedge i_axi_clk);
            // Assert error while cycle is active but strobe is not
            i_wb_err = 1;
            // Wait for DUT to sample error and deassert cycle
            @(posedge i_axi_clk);
            while (o_wb_cyc) @(posedge i_axi_clk);
            // Check that cyc is deasserted
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error during cycle"); end
            // Deassert error after cycle terminated
            i_wb_err = 0;
            // Wait for error to propagate through FIFO
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: check error state active (no new WB transaction)
    task check_err_state_active;
        begin
            // Wait a few clocks
            repeat (3) @(posedge i_axi_clk);
            // Check that no new WB transaction starts
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New WB transaction started while in error state"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] WB strobe asserted while in error state"); end
        end
    endtask
    
    // Task: check error response and state clear
    task check_err_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            // Check response
            if (o_axi_bid !== expected_id) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch"); end
            if (o_axi_bresp !== 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected SLVERR response"); end
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            // Wait for bvalid to deassert
            @(posedge i_axi_clk);
            while (o_axi_bvalid) @(posedge i_axi_clk);
            // Wait for error state to clear
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: complete a normal WB transaction
    task complete_normal_wb;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            // Wait for WB transaction
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Complete transaction
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response"); end
            if (o_axi_bid !== expected_id) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch"); end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            // Wait for bvalid to deassert
            @(posedge i_axi_clk);
            while (o_axi_bvalid) @(posedge i_axi_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        reset_dut();
        
        // Test 1: wb_err_during_stb
        test_num = 1;
        send_aw(0, 32'h000, 0, 2'b010, 2'b01);
        send_w(32'h12345678, 4'hF, 1);
        wb_err_during_stb();
        check_err_state_active();
        check_err_response(0);
        
        // Test 2: wb_err_during_cycle
        test_num = 2;
        send_aw(2, 32'h200, 0, 2'b010, 2'b01);
        send_w(32'h87654321, 4'hF, 1);
        wb_err_during_cycle();
        check_err_state_active();
        check_err_response(2);
        
        // Test 3: err_state_active - verify no new transaction during error
        test_num = 3;
        send_aw(3, 32'h300, 0, 2'b010, 2'b01);
        send_w(32'hA5A5A5A5, 4'hF, 1);
        wb_err_during_stb();
        // Try to send new AXI transaction while in error state
        send_aw(4, 32'h400, 0, 2'b010, 2'b01);
        send_w(32'h55555555, 4'hF, 1);
        // Verify no WB transaction starts
        check_err_state_active();
        // Now clear error and verify transaction proceeds
        check_err_response(3);
        
        // Test 4: err_state_clear - verify new transaction works after error cleared
        test_num = 4;
        complete_normal_wb(4);
        
        // Test 5: Additional normal transaction to verify error state fully cleared
        test_num = 5;
        send_aw(5, 32'h500, 0, 2'b010, 2'b01);
        send_w(32'hCAFEBABE, 4'hF, 1);
        complete_normal_wb(5);
        
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;
    // Parameters matching DUT defaults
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
            i_axi_awvalid = 0;
            i_axi_wvalid = 0;
            i_axi_bready = 0;
            i_wb_ack = 0;
            i_wb_stall = 0;
            i_wb_err = 0;
            i_axi_awid = 0;
            i_axi_awaddr = 0;
            i_axi_awlen = 0;
            i_axi_awsize = 0;
            i_axi_awburst = 0;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_wdata = 0;
            i_axi_wstrb = 0;
            i_axi_wlast = 0;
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
        input wb_err_expected;
        integer timeout_count;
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
            
            // Wait for awready with timeout
            timeout_count = 0;
            while (!o_axi_awready) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for awready"); end
                end
            end
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            
            // Send data
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = 1;
            i_axi_wvalid = 1;
            
            // Wait for wready with timeout
            timeout_count = 0;
            while (!o_axi_wready) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wready"); end
                end
            end
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            
            // Wait for Wishbone transaction to start
            timeout_count = 0;
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for Wishbone transaction"); end
                end
            end
            
            // Complete Wishbone transaction
            @(negedge i_axi_clk);
            i_wb_ack = 1;
            i_wb_err = wb_err_expected;
            @(posedge i_axi_clk);
            @(negedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
            
            // Wait for Wishbone cycle to complete
            timeout_count = 0;
            while (o_wb_cyc) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for Wishbone cycle completion"); end
                end
            end
            
            // Wait for bvalid to be asserted
            timeout_count = 0;
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid"); end
                end
            end
        end
    endtask
    
    // Task to check response
    task check_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        input [1:0] expected_resp;
        input check_valid;
        begin
            if (check_valid) begin
                if (!o_axi_bvalid) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted when expected"); end
                end
                if (o_axi_bid !== expected_id) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch: expected %0d, got %0d", expected_id, o_axi_bid); end
                end
                if (o_axi_bresp !== expected_resp) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp mismatch: expected %0d, got %0d", expected_resp, o_axi_bresp); end
                end
            end else begin
                if (o_axi_bvalid) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid asserted when not expected"); end
                end
            end
        end
    endtask
    
    // Task to accept response
    task accept_response;
        begin
            @(negedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(negedge i_axi_clk);
            i_axi_bready = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: b_handshake - basic handshake with bready
    task test_b_handshake;
        begin
            $display("Starting test: b_handshake");
            reset_dut();
            
            // Send transaction with ID 0
            send_axi_write(0, 32'h0000_1000, 0, 2, 2'b01, 32'hDEAD_BEEF, 4'hF, 0);
            
            // Check response
            check_response(0, 2'b00, 1);
            
            // Accept response
            accept_response();
            
            // Check bvalid deasserted
            check_response(0, 2'b00, 0);
        end
    endtask
    
    // Test 2: b_valid_pending - response stays valid until bready
    task test_b_valid_pending;
        begin
            $display("Starting test: b_valid_pending");
            reset_dut();
            
            // Send transaction
            send_axi_write(0, 32'h0000_2000, 0, 2, 2'b01, 32'h1234_5678, 4'hF, 0);
            
            // Check response valid
            check_response(0, 2'b00, 1);
            
            // Don't accept, check still valid after multiple cycles
            repeat (3) @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Now accept
            accept_response();
            
            // Check deasserted
            check_response(0, 2'b00, 0);
        end
    endtask
    
    // Test 3: b_success - successful transaction
    task test_b_success;
        begin
            $display("Starting test: b_success");
            reset_dut();
            
            // Send successful transaction
            send_axi_write(0, 32'h0000_3000, 0, 2, 2'b01, 32'hABCD_EF01, 4'hF, 0);
            
            // Check success response
            check_response(0, 2'b00, 1);
            
            // Accept
            accept_response();
        end
    endtask
    
    // Test 4: b_error - error response
    task test_b_error;
        begin
            $display("Starting test: b_error");
            reset_dut();
            
            // Send transaction with Wishbone error
            send_axi_write(0, 32'h0000_4000, 0, 2, 2'b01, 32'hCAFE_BABE, 4'hF, 1);
            
            // Check error response
            check_response(0, 2'b10, 1);
            
            // Accept
            accept_response();
        end
    endtask
    
    // Test 5: b_id_nonzero - non-zero transaction ID
    task test_b_id_nonzero;
        begin
            $display("Starting test: b_id_nonzero");
            reset_dut();
            
            // Send transaction with non-zero ID
            send_axi_write(5, 32'h0000_5000, 0, 2, 2'b01, 32'h1111_2222, 4'hF, 0);
            
            // Check response with correct ID
            check_response(5, 2'b00, 1);
            
            // Accept
            accept_response();
        end
    endtask
    
    // Test 6: b_backpressure - multiple transactions with backpressure
    task test_b_backpressure;
        begin
            $display("Starting test: b_backpressure");
            reset_dut();
            
            // Send first transaction
            send_axi_write(0, 32'h0000_6000, 0, 2, 2'b01, 32'h3333_4444, 4'hF, 0);
            
            // Check first response
            check_response(0, 2'b00, 1);
            
            // Don't accept first response, send second transaction
            send_axi_write(1, 32'h0000_7000, 0, 2, 2'b01, 32'h5555_6666, 4'hF, 0);
            
            // Check first response still valid
            check_response(0, 2'b00, 1);
            
            // Accept first response
            accept_response();
            
            // Check second response
            check_response(1, 2'b00, 1);
            
            // Accept second response
            accept_response();
            
            // Check no more responses
            check_response(0, 2'b00, 0);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();
        
        // All tests passed
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO;
    localparam TIMEOUT_CYCLES = 10000;
    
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
    
    integer cycle_count;
    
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
    
    // Cycle counter for timeout detection
    always @(posedge i_axi_clk) begin
        if (!i_axi_reset_n)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end
    
    // Task to reset DUT
    task reset_dut;
        begin
            i_axi_reset_n = 0;
            i_axi_awvalid = 0;
            i_axi_wvalid = 0;
            i_axi_bready = 0;
            i_wb_ack = 0;
            i_wb_stall = 0;
            i_wb_err = 0;
            i_axi_awid = 0;
            i_axi_awaddr = 0;
            i_axi_awlen = 0;
            i_axi_awsize = 0;
            i_axi_awburst = 0;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_wdata = 0;
            i_axi_wstrb = 0;
            i_axi_wlast = 0;
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
            cycle_count = 0;
        end
    endtask
    
    // Task to check timeout
    task check_timeout;
        input [255:0] test_name;
        begin
            if (cycle_count > TIMEOUT_CYCLES)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout in %0s", test_name); end
        end
    endtask
    
    // Task to send AXI write address with timeout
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
            @(posedge i_axi_clk);
            while (!o_axi_awready) begin
                check_timeout("send_aw");
                @(posedge i_axi_clk);
            end
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data with timeout
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            while (!o_axi_wready) begin
                check_timeout("send_w");
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction and respond
    task wb_respond;
        input wb_err_in;
        begin
            // Wait for Wishbone cycle
            while (!(o_wb_cyc && o_wb_stb)) begin
                check_timeout("wb_respond");
                @(posedge i_axi_clk);
            end
            // Respond with ack or error
            @(negedge i_axi_clk);
            i_wb_ack = ~wb_err_in;
            i_wb_err = wb_err_in;
            @(posedge i_axi_clk);
            @(negedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
        end
    endtask
    
    // Task to wait for AXI response
    task wait_for_response;
        begin
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) begin
                check_timeout("wait_for_response");
                @(posedge i_axi_clk);
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Task to complete a single transaction
    task complete_transaction;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        begin
            send_w(wdata, wstrb, 1'b1);
            wb_respond(0);
            wait_for_response();
        end
    endtask
    
    // Test 1: aw_ready_when_space - AW ready when FIFO has space
    task test_aw_ready_when_space;
        begin
            $display("Testing aw_ready_when_space...");
            reset_dut();
            
            // Check AW ready after reset
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be asserted when FIFO has space"); end
            
            // Send one AW transaction
            send_aw(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01);
            
            // Check AW ready still asserted after one entry
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should remain asserted with space available"); end
            
            // Complete the transaction
            complete_transaction(32'hDEADBEEF, 4'hF);
        end
    endtask
    
    // Test 2: w_ready_when_space - W ready when FIFO has space
    task test_w_ready_when_space;
        begin
            $display("Testing w_ready_when_space...");
            reset_dut();
            
            // Check W ready after reset
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be asserted when FIFO has space"); end
            
            // Send AW and W transactions
            send_aw(3'b010, 28'h0002000, 8'd0, 3'b010, 2'b01);
            send_w(32'hCAFEBABE, 4'hF, 1'b1);
            
            // Check W ready still asserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should remain asserted with space available"); end
            
            // Complete transaction
            wb_respond(0);
            wait_for_response();
        end
    endtask
    
    // Test 3: aw_fifo_full - AW ready deasserted when FIFO full
    task test_aw_fifo_full;
        reg [C_AXI_ADDR_WIDTH-1:0] addr;
        integer i;
        integer aw_count;
        reg fifo_full;
        begin
            $display("Testing aw_fifo_full...");
            reset_dut();
            
            // Fill AW FIFO until awready deasserts
            aw_count = 0;
            i_axi_awvalid = 0;
            fifo_full = 0;
            i = 0;
            
            // Send AW transactions until awready deasserts
            while (!fifo_full && i < FIFO_DEPTH * 2) begin
                @(negedge i_axi_clk);
                if (!o_axi_awready) begin
                    // FIFO is full
                    fifo_full = 1;
                end else begin
                    // Send AW
                    addr = 28'h0003000 + (i * 32'h4);
                    i_axi_awid = 3'b011;
                    i_axi_awaddr = addr;
                    i_axi_awlen = 8'd0;
                    i_axi_awsize = 3'b010;
                    i_axi_awburst = 2'b01;
                    i_axi_awlock = 0;
                    i_axi_awcache = 0;
                    i_axi_awprot = 0;
                    i_axi_awqos = 0;
                    i_axi_awvalid = 1;
                    @(posedge i_axi_clk);
                    if (o_axi_awready) begin
                        aw_count = aw_count + 1;
                        i_axi_awvalid = 0;
                    end
                    i = i + 1;
                end
            end
            i_axi_awvalid = 0;
            
            // Verify FIFO is full
            @(negedge i_axi_clk);
            if (o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be deasserted when FIFO is full"); end
            
            // Try to send another AW - should not be accepted
            i_axi_awid = 3'b100;
            i_axi_awaddr = 28'h0004000;
            i_axi_awlen = 8'd0;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW should not be accepted when FIFO is full"); end
            i_axi_awvalid = 0;
            
            // Drain one transaction to make space
            complete_transaction(32'h11111111, 4'hF);
            
            // AW ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be reasserted after space becomes available"); end
            
            // Clean up remaining transactions
            for (i = 0; i < aw_count - 1; i = i + 1) begin
                complete_transaction(32'h22222222, 4'hF);
            end
        end
    endtask
    
    // Test 4: w_fifo_full - W ready deasserted when FIFO full
    task test_w_fifo_full;
        reg [C_AXI_ADDR_WIDTH-1:0] addr;
        integer i;
        integer w_count;
        reg fifo_full;
        begin
            $display("Testing w_fifo_full...");
            reset_dut();
            
            // Fill W FIFO until wready deasserts
            w_count = 0;
            i_axi_wvalid = 0;
            fifo_full = 0;
            i = 0;
            
            // Send AW and W transactions until wready deasserts
            while (!fifo_full && i < FIFO_DEPTH * 2) begin
                @(negedge i_axi_clk);
                if (!o_axi_wready) begin
                    // FIFO is full
                    fifo_full = 1;
                end else begin
                    // Send AW and W
                    addr = 28'h0005000 + (i * 32'h4);
                    i_axi_awid = 3'b101;
                    i_axi_awaddr = addr;
                    i_axi_awlen = 8'd0;
                    i_axi_awsize = 3'b010;
                    i_axi_awburst = 2'b01;
                    i_axi_awlock = 0;
                    i_axi_awcache = 0;
                    i_axi_awprot = 0;
                    i_axi_awqos = 0;
                    i_axi_awvalid = 1;
                    i_axi_wdata = 32'h33333333 + i;
                    i_axi_wstrb = 4'hF;
                    i_axi_wlast = 1'b1;
                    i_axi_wvalid = 1;
                    @(posedge i_axi_clk);
                    if (o_axi_awready && o_axi_wready) begin
                        w_count = w_count + 1;
                        i_axi_awvalid = 0;
                        i_axi_wvalid = 0;
                    end
                    i = i + 1;
                end
            end
            i_axi_awvalid = 0;
            i_axi_wvalid = 0;
            
            // Verify FIFO is full
            @(negedge i_axi_clk);
            if (o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be deasserted when FIFO is full"); end
            
            // Try to send another W - should not be accepted
            i_axi_wdata = 32'h44444444;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1'b1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W should not be accepted when FIFO is full"); end
            i_axi_wvalid = 0;
            
            // Drain one transaction to make space
            wb_respond(0);
            wait_for_response();
            
            // W ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be reasserted after space becomes available"); end
            
            // Clean up remaining transactions
            for (i = 0; i < w_count - 1; i = i + 1) begin
                wb_respond(0);
                wait_for_response();
            end
        end
    endtask
    
    // Main test flow
    initial begin
        test_aw_ready_when_space();
        test_w_ready_when_space();
        test_aw_fifo_full();
        test_w_fifo_full();
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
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
