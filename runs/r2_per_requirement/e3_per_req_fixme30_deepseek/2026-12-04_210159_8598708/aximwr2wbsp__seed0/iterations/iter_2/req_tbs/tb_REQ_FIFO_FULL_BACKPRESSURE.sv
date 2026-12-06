module tb_REQ_FIFO_FULL_BACKPRESSURE;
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Timeout in %0s", test_name);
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be asserted when FIFO has space");
            
            // Send one AW transaction
            send_aw(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01);
            
            // Check AW ready still asserted after one entry
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should remain asserted with space available");
            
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be asserted when FIFO has space");
            
            // Send AW and W transactions
            send_aw(3'b010, 28'h0002000, 8'd0, 3'b010, 2'b01);
            send_w(32'hCAFEBABE, 4'hF, 1'b1);
            
            // Check W ready still asserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should remain asserted with space available");
            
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be deasserted when FIFO is full");
            
            // Try to send another AW - should not be accepted
            i_axi_awid = 3'b100;
            i_axi_awaddr = 28'h0004000;
            i_axi_awlen = 8'd0;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_awready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW should not be accepted when FIFO is full");
            i_axi_awvalid = 0;
            
            // Drain one transaction to make space
            complete_transaction(32'h11111111, 4'hF);
            
            // AW ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be reasserted after space becomes available");
            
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
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be deasserted when FIFO is full");
            
            // Try to send another W - should not be accepted
            i_axi_wdata = 32'h44444444;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1'b1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W should not be accepted when FIFO is full");
            i_axi_wvalid = 0;
            
            // Drain one transaction to make space
            wb_respond(0);
            wait_for_response();
            
            // W ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be reasserted after space becomes available");
            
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout");
    end
    
endmodule
