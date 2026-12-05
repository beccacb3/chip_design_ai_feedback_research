module tb_REQ_AXI_B_CHANNEL;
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
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for awready");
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
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wready");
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
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for Wishbone transaction");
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
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for Wishbone cycle completion");
                end
            end
            
            // Wait for bvalid to be asserted
            timeout_count = 0;
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid");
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
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted when expected");
                end
                if (o_axi_bid !== expected_id) begin
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch: expected %0d, got %0d", expected_id, o_axi_bid);
                end
                if (o_axi_bresp !== expected_resp) begin
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp mismatch: expected %0d, got %0d", expected_resp, o_axi_bresp);
                end
            end else begin
                if (o_axi_bvalid) begin
                    $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid asserted when not expected");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Testbench timeout");
    end
    
endmodule
