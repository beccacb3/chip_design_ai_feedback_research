module tb_REQ_AXI_B_CHANNEL;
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
            repeat (2) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write transaction
    task send_axi_write(
        input [C_AXI_ID_WIDTH-1:0] awid,
        input [C_AXI_ADDR_WIDTH-1:0] awaddr,
        input [7:0] awlen,
        input [C_AXI_DATA_WIDTH-1:0] wdata,
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb,
        input wb_err
    );
        begin
            // Send address
            i_axi_awid = awid;
            i_axi_awaddr = awaddr;
            i_axi_awlen = awlen;
            i_axi_awsize = 2; // 4 bytes
            i_axi_awburst = 2'b01; // INCR
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_awvalid = 1;
            
            // Wait for awready
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            
            // Send data
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = 1;
            i_axi_wvalid = 1;
            
            // Wait for wready
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            
            // Wait for Wishbone transaction to start
            @(posedge i_axi_clk);
            while (!o_wb_cyc || !o_wb_stb) @(posedge i_axi_clk);
            
            // Set Wishbone error if needed
            i_wb_err = wb_err;
            
            // Acknowledge Wishbone transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
            
            // Wait for bvalid
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: b_handshake - basic handshake with bready
    task test_b_handshake;
        begin
            $display("Testing b_handshake...");
            reset_dut();
            
            // Send transaction
            send_axi_write(3, 32'h1000, 0, 32'hDEADBEEF, 4'hF, 0);
            
            // Check bvalid and bid
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted after transaction");
            if (o_axi_bid !== 3) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch, expected 3 got %0d", o_axi_bid);
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp should be OKAY");
            
            // Assert bready and check handshake
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            if (o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should deassert after handshake");
            i_axi_bready = 0;
            
            $display("b_handshake passed");
        end
    endtask
    
    // Test 2: b_valid_pending - bvalid stays asserted until bready
    task test_b_valid_pending;
        begin
            $display("Testing b_valid_pending...");
            reset_dut();
            
            // Send transaction
            send_axi_write(1, 32'h2000, 0, 32'h12345678, 4'hF, 0);
            
            // Check bvalid stays asserted without bready
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted");
            repeat (3) @(posedge i_axi_clk);
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid deasserted without bready");
            
            // Now accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            if (o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should deassert after bready");
            i_axi_bready = 0;
            
            $display("b_valid_pending passed");
        end
    endtask
    
    // Test 3: b_success - successful transaction
    task test_b_success;
        begin
            $display("Testing b_success...");
            reset_dut();
            
            // Send successful transaction
            send_axi_write(5, 32'h3000, 0, 32'hA5A5A5A5, 4'hF, 0);
            
            // Check response
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp should be OKAY for success");
            if (o_axi_bid !== 5) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch");
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("b_success passed");
        end
    endtask
    
    // Test 4: b_error - error transaction
    task test_b_error;
        begin
            $display("Testing b_error...");
            reset_dut();
            
            // Send transaction with Wishbone error
            send_axi_write(2, 32'h4000, 0, 32'h87654321, 4'hF, 1);
            
            // Check error response
            if (o_axi_bresp !== 2'b10) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp should be SLVERR for error");
            if (o_axi_bid !== 2) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch");
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("b_error passed");
        end
    endtask
    
    // Test 5: b_id_nonzero - non-zero transaction ID
    task test_b_id_nonzero;
        begin
            $display("Testing b_id_nonzero...");
            reset_dut();
            
            // Send transaction with non-zero ID
            send_axi_write(63, 32'h5000, 0, 32'hF0F0F0F0, 4'hF, 0);
            
            // Check ID
            if (o_axi_bid !== 63) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch, expected 63 got %0d", o_axi_bid);
            
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("b_id_nonzero passed");
        end
    endtask
    
    // Test 6: b_backpressure - multiple transactions with backpressure
    task test_b_backpressure;
        begin
            $display("Testing b_backpressure...");
            reset_dut();
            
            // Send first transaction
            send_axi_write(1, 32'h6000, 0, 32'h11111111, 4'hF, 0);
            
            // Don't accept first response yet
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted for first transaction");
            
            // Send second transaction
            send_axi_write(2, 32'h7000, 0, 32'h22222222, 4'hF, 0);
            
            // Check that bvalid is still asserted (first response pending)
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should remain asserted");
            
            // Accept first response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check second response
            if (!o_axi_bvalid) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted for second transaction");
            if (o_axi_bid !== 2) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch for second transaction");
            
            // Accept second response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("b_backpressure passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();
        
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Testbench timeout");
    end
    
endmodule
