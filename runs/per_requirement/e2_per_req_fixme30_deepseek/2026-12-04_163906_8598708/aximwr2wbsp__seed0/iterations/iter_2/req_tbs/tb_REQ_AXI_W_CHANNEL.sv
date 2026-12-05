module tb_REQ_AXI_W_CHANNEL;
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
    
    // Test control variables
    integer test_count = 0;
    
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
            i_axi_bready = 1;
            i_wb_ack = 0;
            i_wb_stall = 0;
            i_wb_err = 0;
            @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Send AXI write address with proper handshake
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
            
            // Wait for handshake
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            
            // Keep valid asserted for one more cycle to ensure capture
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task: Send AXI write data beat with proper handshake
    task send_w;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
        input wlast;
        begin
            i_axi_wdata = wdata;
            i_axi_wstrb = wstrb;
            i_axi_wlast = wlast;
            i_axi_wvalid = 1;
            
            // Wait for wready
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            
            // Keep valid asserted for one more cycle to ensure capture
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task: Complete Wishbone transaction
    task wb_complete;
        begin
            // Wait for Wishbone cycle to start
            @(posedge i_axi_clk);
            while (!o_wb_cyc || !o_wb_stb) @(posedge i_axi_clk);
            
            // Assert ack
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Task: Wait for write response
    task wait_for_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        begin
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            
            if (o_axi_bresp != 2'b00) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Unexpected response code: %0d", o_axi_bresp);
            end
            if (o_axi_bid != expected_id) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Unexpected response ID: expected %0d, got %0d", expected_id, o_axi_bid);
            end
            
            // Acknowledge response
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: w_handshake - basic write data handshake
    task test_w_handshake;
        begin
            $display("Test: w_handshake");
            reset_dut;
            
            // Check wready after reset
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] wready not asserted after reset");
            end
            
            // Send address
            send_aw(3'd1, 28'h0000000, 8'd0, 3'b010, 2'b01);
            
            // Send one beat of data
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            
            // Complete Wishbone transaction
            wb_complete;
            
            // Check response
            wait_for_response(3'd1);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: w_data_nonzero - verify nonzero data transfer
    task test_w_data_nonzero;
        begin
            $display("Test: w_data_nonzero");
            reset_dut;
            
            // Send address
            send_aw(3'd2, 28'h0000010, 8'd0, 3'b010, 2'b01);
            
            // Send nonzero data
            send_w(32'hA5A5A5A5, 4'hF, 1'b1);
            
            // Complete Wishbone transaction
            wb_complete;
            
            // Check data on Wishbone bus
            @(posedge i_axi_clk);
            if (o_wb_data !== 32'hA5A5A5A5) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch: expected A5A5A5A5, got %h", o_wb_data);
            end
            if (o_wb_sel !== 4'hF) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch: expected F, got %h", o_wb_sel);
            end
            
            // Check response
            wait_for_response(3'd2);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: w_data_zero - verify zero data transfer
    task test_w_data_zero;
        begin
            $display("Test: w_data_zero");
            reset_dut;
            
            // Send address
            send_aw(3'd3, 28'h0000020, 8'd0, 3'b010, 2'b01);
            
            // Send zero data
            send_w(32'h00000000, 4'h0, 1'b1);
            
            // Complete Wishbone transaction
            wb_complete;
            
            // Check data on Wishbone bus
            @(posedge i_axi_clk);
            if (o_wb_data !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone data mismatch: expected 00000000, got %h", o_wb_data);
            end
            if (o_wb_sel !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Wishbone strobe mismatch: expected 0, got %h", o_wb_sel);
            end
            
            // Check response
            wait_for_response(3'd3);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: w_fifo_not_full - verify FIFO can accept multiple beats
    task test_w_fifo_not_full;
        begin
            $display("Test: w_fifo_not_full");
            reset_dut;
            
            // Send address for burst of 4
            send_aw(3'd4, 28'h0000030, 8'd3, 3'b010, 2'b01);
            
            // Send 4 beats of data
            send_w(32'h11111111, 4'hF, 1'b0);
            send_w(32'h22222222, 4'hF, 1'b0);
            send_w(32'h33333333, 4'hF, 1'b0);
            send_w(32'h44444444, 4'hF, 1'b1);
            
            // Complete all Wishbone transactions
            repeat (4) begin
                wb_complete;
            end
            
            // Check response
            wait_for_response(3'd4);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: w_backpressure - verify wready deasserts when FIFO full
    task test_w_backpressure;
        integer beat_count;
        integer wready_deasserted;
        begin
            $display("Test: w_backpressure");
            reset_dut;
            beat_count = 0;
            wready_deasserted = 0;
            
            // Send address for burst of 16 (max burst)
            send_aw(3'd5, 28'h0000040, 8'd15, 3'b010, 2'b01);
            
            // Send data beats until wready deasserts
            while (beat_count < 16) begin
                @(posedge i_axi_clk);
                if (!o_axi_wready) begin
                    wready_deasserted = 1;
                    beat_count = 16; // exit loop
                end else begin
                    i_axi_wdata = beat_count;
                    i_axi_wstrb = 4'hF;
                    i_axi_wlast = (beat_count == 15);
                    i_axi_wvalid = 1;
                    @(posedge i_axi_clk);
                    i_axi_wvalid = 0;
                    beat_count = beat_count + 1;
                end
            end
            
            if (!wready_deasserted) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] wready never deasserted with backpressure");
            end
            
            // Complete Wishbone transactions to free FIFO
            repeat (beat_count) begin
                wb_complete;
            end
            
            // Verify wready reasserts
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] wready not reasserted after FIFO drain");
            end
            
            // Check response
            wait_for_response(3'd5);
            test_count = test_count + 1;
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
        i_axi_bready = 1;
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;
        
        // Run tests
        test_w_handshake;
        test_w_data_nonzero;
        test_w_data_zero;
        test_w_fifo_not_full;
        test_w_backpressure;
        
        // Report results
        $display("PASS: [REQ_AXI_W_CHANNEL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Testbench timeout");
    end
    
endmodule
