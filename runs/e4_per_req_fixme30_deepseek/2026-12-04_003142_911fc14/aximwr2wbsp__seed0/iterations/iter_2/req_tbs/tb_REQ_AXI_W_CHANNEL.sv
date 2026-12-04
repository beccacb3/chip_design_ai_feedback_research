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
            // Wait for handshake at clock edge
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            // Handshake complete - deassert after this edge
            i_axi_awvalid = 0;
            @(negedge i_axi_clk);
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
            // Wait for handshake at clock edge
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            // Handshake complete - deassert after this edge
            i_axi_wvalid = 0;
            @(negedge i_axi_clk);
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
            @(negedge i_axi_clk);
        end
    endtask
    
    // Task to wait for AXI response
    task wait_axi_response;
        begin
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 0;
            @(negedge i_axi_clk);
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
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake: data mismatch, expected DEADBEEF, got %h", wb_data);
            if (wb_sel !== 4'hF)
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake: strobe mismatch, expected F, got %h", wb_sel);
            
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
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: beat %0d data mismatch, expected %h, got %h", i, 32'hA0000000+i, wb_data);
                if (wb_sel !== 4'hF)
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: beat %0d strobe mismatch", i);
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
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: beat %0d data mismatch, expected 0, got %h", i, wb_data);
                if (wb_sel !== 4'h0)
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: beat %0d strobe mismatch, expected 0, got %h", i, wb_sel);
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
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: beat %0d data mismatch, expected %h, got %h", i, 32'h10000000+i, wb_data);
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
                @(negedge i_axi_clk);
            end
            
            // Check that wready was deasserted at some point
            if (!wready_seen_low)
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready never deasserted during FIFO overflow");
            
            // Check all 20 Wishbone writes
            for (i = 0; i < 20; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'h20000000 + i))
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: beat %0d data mismatch, expected %h, got %h", i, 32'h20000000+i, wb_data);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Testbench timeout");
    end
    
endmodule
