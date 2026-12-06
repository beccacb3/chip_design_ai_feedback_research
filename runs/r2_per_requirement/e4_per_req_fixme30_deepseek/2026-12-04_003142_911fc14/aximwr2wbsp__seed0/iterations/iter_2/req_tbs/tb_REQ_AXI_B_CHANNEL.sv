module tb_REQ_AXI_B_CHANNEL;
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
            repeat (3) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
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
            
            // Apply Wishbone acknowledgment with proper timing
            @(negedge i_axi_clk);
            i_wb_ack = 1;
            i_wb_err = wb_err;
            
            // Hold ack until stb deasserts or timeout
            fork
                begin
                    // Wait for stb to deassert
                    wait(!o_wb_stb);
                end
                begin
                    // Timeout protection
                    repeat (10) @(posedge i_axi_clk);
                end
            join_any
            disable fork;
            
            @(negedge i_axi_clk);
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
            // Wait for bvalid with timeout
            fork
                begin
                    wait(o_axi_bvalid == exp_bvalid);
                end
                begin
                    repeat (100) @(posedge i_axi_clk);
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid");
                end
            join_any
            disable fork;
            
            @(posedge i_axi_clk);
            
            if (o_axi_bvalid !== exp_bvalid)
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid mismatch: expected %0d, got %0d", exp_bvalid, o_axi_bvalid);
            
            if (exp_bvalid) begin
                if (o_axi_bid !== exp_bid)
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch: expected %0d, got %0d", exp_bid, o_axi_bid);
                if (o_axi_bresp !== exp_bresp)
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp mismatch: expected %0d, got %0d", exp_bresp, o_axi_bresp);
            end
        end
    endtask
    
    // Task: Accept B response
    task accept_b_response;
        begin
            @(negedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            @(negedge i_axi_clk);
            i_axi_bready = 0;
            @(posedge i_axi_clk);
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
            accept_b_response();
            
            // Check bvalid deasserted
            @(posedge i_axi_clk);
            if (o_axi_bvalid !== 0)
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should be deasserted after bready");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should remain high while bready is low");
            
            // Now accept
            accept_b_response();
            @(posedge i_axi_clk);
            if (o_axi_bvalid !== 0)
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid should deassert after bready");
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
            accept_b_response();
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
            accept_b_response();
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
            accept_b_response();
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] First response should still be valid");
            if (o_axi_bid !== 0)
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] First response ID should be 0");
            
            // Accept first response
            accept_b_response();
            
            // Check second response
            check_b_response(1, 2'b00, 1);
            
            // Accept second response
            accept_b_response();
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Test timeout");
    end
    
endmodule
