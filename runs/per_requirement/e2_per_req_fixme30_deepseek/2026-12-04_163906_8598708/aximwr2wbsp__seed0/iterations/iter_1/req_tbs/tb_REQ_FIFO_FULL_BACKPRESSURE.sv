module tb_REQ_FIFO_FULL_BACKPRESSURE;
    // DUT parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO; // 16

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
    task reset_dut();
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
            i_wb_stall = 1; // Stall Wishbone to prevent draining
            i_wb_err = 0;
            repeat (2) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
        end
    endtask

    // Task to send AXI write address
    task send_aw(input [C_AXI_ID_WIDTH-1:0] id, input [C_AXI_ADDR_WIDTH-1:0] addr,
                 input [7:0] len, input [2:0] size, input [1:0] burst);
        begin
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
            @(posedge i_axi_clk);
            // Wait for handshake
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Task to send AXI write data
    task send_w(input [C_AXI_DATA_WIDTH-1:0] data, input [C_AXI_DATA_WIDTH/8-1:0] strb,
                input last);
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

    // Task to complete Wishbone transaction
    task wb_complete();
        begin
            // Wait for WB cycle
            while (!o_wb_cyc || !o_wb_stb) @(posedge i_axi_clk);
            // Provide ack
            i_wb_stall = 0;
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
            i_wb_stall = 1;
        end
    endtask

    // Test 1: aw_ready_when_space - awready should be high when FIFO has space
    initial begin
        reset_dut();
        
        // Check awready is high after reset (FIFO empty)
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when address FIFO has space");
        end
        
        // Send one address to fill some space
        send_aw(3'b001, 28'h000100, 8'd0, 3'b010, 2'b01);
        
        // Check awready still high (FIFO not full)
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when address FIFO has space");
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space");
    end

    // Test 2: w_ready_when_space - wready should be high when data FIFO has space
    initial begin
        reset_dut();
        
        // Check wready is high after reset (FIFO empty)
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when data FIFO has space");
        end
        
        // Send one data beat
        send_w(32'hDEADBEEF, 4'hF, 1'b1);
        
        // Check wready still high (FIFO not full)
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space");
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space");
    end

    // Test 3: aw_fifo_full - awready should be low when address FIFO is full
    initial begin
        reset_dut();
        
        // Fill address FIFO until awready deasserts
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_aw(3'b001, 28'h000100 + i*4, 8'd0, 3'b010, 2'b01);
        end
        
        // Now try to send another address - should not be accepted
        i_axi_awid = 3'b001;
        i_axi_awaddr = 28'h000200;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        @(posedge i_axi_clk);
        
        // Check awready is low (FIFO full)
        if (o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full");
        end
        
        // Complete one Wishbone transaction to free space
        wb_complete();
        
        // Now awready should be high again
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not reasserted after FIFO space freed");
        end
        
        i_axi_awvalid = 0;
        @(posedge i_axi_clk);
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full");
    end

    // Test 4: w_fifo_full - wready should be low when data FIFO is full
    initial begin
        reset_dut();
        
        // Fill data FIFO until wready deasserts
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            send_w(32'h11110000 + i, 4'hF, 1'b1);
        end
        
        // Now try to send another data - should not be accepted
        i_axi_wdata = 32'h22223333;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1'b1;
        i_axi_wvalid = 1;
        @(posedge i_axi_clk);
        
        // Check wready is low (FIFO full)
        if (o_axi_wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full");
        end
        
        // Complete one Wishbone transaction to free space
        wb_complete();
        
        // Now wready should be high again
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not reasserted after FIFO space freed");
        end
        
        i_axi_wvalid = 0;
        @(posedge i_axi_clk);
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full");
    end

    // Main test sequence
    initial begin
        // Run all tests sequentially
        wait (i_axi_reset_n === 1);
        
        // Test 1: aw_ready_when_space
        begin
            reset_dut();
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when address FIFO has space");
            end
            send_aw(3'b001, 28'h000100, 8'd0, 3'b010, 2'b01);
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when address FIFO has space");
            end
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space");
        end
        
        // Test 2: w_ready_when_space
        begin
            reset_dut();
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when data FIFO has space");
            end
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space");
            end
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space");
        end
        
        // Test 3: aw_fifo_full
        begin
            reset_dut();
            for (int i = 0; i < FIFO_DEPTH; i++) begin
                send_aw(3'b001, 28'h000100 + i*4, 8'd0, 3'b010, 2'b01);
            end
            i_axi_awid = 3'b001;
            i_axi_awaddr = 28'h000200;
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full");
            end
            wb_complete();
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not reasserted after FIFO space freed");
            end
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full");
        end
        
        // Test 4: w_fifo_full
        begin
            reset_dut();
            for (int i = 0; i < FIFO_DEPTH; i++) begin
                send_w(32'h11110000 + i, 4'hF, 1'b1);
            end
            i_axi_wdata = 32'h22223333;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1'b1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full");
            end
            wb_complete();
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not reasserted after FIFO space freed");
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full");
        end
        
        // All tests passed
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Testbench timeout");
    end

endmodule
