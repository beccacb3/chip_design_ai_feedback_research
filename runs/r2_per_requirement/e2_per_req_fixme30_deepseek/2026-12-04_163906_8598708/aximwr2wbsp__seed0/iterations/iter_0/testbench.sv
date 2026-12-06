`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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
    
    // Formal verification signals (if defined)
    logic [LGFIFO-1:0] f_fifo_ahead;
    logic [LGFIFO-1:0] f_fifo_dhead;
    logic [LGFIFO-1:0] f_fifo_neck;
    logic [LGFIFO-1:0] f_fifo_torso;
    logic [LGFIFO-1:0] f_fifo_tail;
    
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
`ifdef FORMAL
        ,
        .f_fifo_ahead(f_fifo_ahead),
        .f_fifo_dhead(f_fifo_dhead),
        .f_fifo_neck(f_fifo_neck),
        .f_fifo_torso(f_fifo_torso),
        .f_fifo_tail(f_fifo_tail)
`endif
    );
    
    // Clock generation
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk;
    end
    
    // Task to initialize all inputs
    task initialize_inputs();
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
    endtask
    
    // Task to check reset state
    task check_reset_state();
        // Check output control signals
        if (o_axi_awready !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not cleared after reset"); end
        if (o_axi_wready !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not cleared after reset"); end
        if (o_axi_bvalid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not cleared after reset"); end
        if (o_axi_bid !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bid not cleared after reset"); end
        if (o_axi_bresp !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not cleared after reset"); end
        if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not cleared after reset"); end
        if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not cleared after reset"); end
        if (o_wb_addr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_addr not cleared after reset"); end
        if (o_wb_data !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_data not cleared after reset"); end
        if (o_wb_sel !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_sel not cleared after reset"); end
        
`ifdef FORMAL
        // Check FIFO pointers if formal signals are available
        if (f_fifo_ahead !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] f_fifo_ahead not cleared after reset"); end
        if (f_fifo_dhead !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] f_fifo_dhead not cleared after reset"); end
        if (f_fifo_neck !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] f_fifo_neck not cleared after reset"); end
        if (f_fifo_torso !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] f_fifo_torso not cleared after reset"); end
        if (f_fifo_tail !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] f_fifo_tail not cleared after reset"); end
`endif
    endtask
    
    // Test scenario: reset_asserted
    task test_reset_asserted();
        // Assert reset
        i_axi_reset_n = 0;
        
        // Wait for reset to take effect
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Check reset state
        check_reset_state();
    endtask
    
    // Test scenario: reset_release
    task test_reset_release();
        // Release reset
        i_axi_reset_n = 1;
        
        // Wait for reset release to take effect
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Check that outputs remain in reset state after release
        check_reset_state();
    endtask
    
    // Test scenario: reset with concurrent operations
    task test_reset_with_concurrent_ops();
        // Set up some activity before reset
        i_axi_reset_n = 1;
        i_axi_awvalid = 1;
        i_axi_awid = 5;
        i_axi_awaddr = 32'h0000_1000;
        i_axi_awlen = 8'h03;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        
        // Wait for some activity
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Assert reset while operations are in progress
        i_axi_reset_n = 0;
        i_axi_awvalid = 0;
        
        // Wait for reset to take effect
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Check reset state
        check_reset_state();
        
        // Release reset
        i_axi_reset_n = 1;
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Check reset state after release
        check_reset_state();
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        initialize_inputs();
        
        // Wait for initial clock
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        
        // Test scenario: reset_asserted
        test_reset_asserted();
        
        // Test scenario: reset_release
        test_reset_release();
        
        // Test scenario: reset with concurrent operations
        test_reset_with_concurrent_ops();
        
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
    integer test_count;
    integer aw_handshake_count;
    reg [C_AXI_ID_WIDTH-1:0] expected_bid;
    reg [1:0] expected_bresp;
    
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
    
    // Task: Wait for awready
    task wait_awready;
        begin
            wait(o_axi_awready);
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Send AXI write address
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
            // Wait for handshake
            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge i_axi_clk);
            end
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Complete Wishbone transaction
    task wb_complete;
        input reg wb_err_in;
        begin
            i_wb_ack = 1;
            i_wb_err = wb_err_in;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task: Check AXI response
    task check_response;
        input [C_AXI_ID_WIDTH-1:0] exp_bid;
        input [1:0] exp_bresp;
        begin
            // Wait for bvalid
            wait(o_axi_bvalid);
            if (o_axi_bid !== exp_bid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Response ID mismatch. Expected %0d, got %0d", exp_bid, o_axi_bid); end
            end
            if (o_axi_bresp !== exp_bresp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Response code mismatch. Expected %0d, got %0d", exp_bresp, o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: aw_handshake - Basic handshake
    task test_aw_handshake;
        begin
            $display("Test: aw_handshake");
            reset_dut();
            
            // Send address with non-zero burst
            send_aw(3, 32'h00001000, 8'd1, 3'b010, 2'b01);
            
            // Verify awready was asserted during handshake
            if (aw_handshake_count == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] awready not asserted during handshake"); end
            end
            
            // Complete the transaction
            // Send write data
            i_axi_wdata = 32'hDEADBEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            while (!(o_axi_wready && i_axi_wvalid)) begin
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(3, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: aw_burst_len_zero - Zero burst length
    task test_aw_burst_len_zero;
        begin
            $display("Test: aw_burst_len_zero");
            reset_dut();
            
            // Send address with zero burst length
            send_aw(5, 32'h00002000, 8'd0, 3'b010, 2'b01);
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(5, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: aw_burst_len_nonzero - Non-zero burst length
    task test_aw_burst_len_nonzero;
        begin
            $display("Test: aw_burst_len_nonzero");
            reset_dut();
            
            // Send address with non-zero burst length
            send_aw(7, 32'h00003000, 8'd3, 3'b010, 2'b01);
            
            // Send write data for burst
            for (int i = 0; i < 4; i++) begin
                i_axi_wdata = 32'h11111111 + i;
                i_axi_wstrb = 4'hF;
                i_axi_wlast = (i == 3) ? 1 : 0;
                i_axi_wvalid = 1;
                @(posedge i_axi_clk);
                while (!(o_axi_wready && i_axi_wvalid)) begin
                    @(posedge i_axi_clk);
                end
                i_axi_wvalid = 0;
                @(posedge i_axi_clk);
            end
            
            // Complete Wishbone transactions
            for (int i = 0; i < 4; i++) begin
                wb_complete(0);
            end
            
            // Check response
            check_response(7, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: aw_fifo_not_full - FIFO not full condition
    task test_aw_fifo_not_full;
        begin
            $display("Test: aw_fifo_not_full");
            reset_dut();
            
            // Send multiple addresses to fill FIFO
            for (int i = 0; i < 8; i++) begin
                send_aw(i, 32'h00004000 + (i*4), 8'd0, 3'b010, 2'b01);
            end
            
            // Complete all transactions
            for (int i = 0; i < 8; i++) begin
                wb_complete(0);
                check_response(i, 2'b00);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: aw_backpressure - Backpressure handling
    task test_aw_backpressure;
        begin
            $display("Test: aw_backpressure");
            reset_dut();
            
            // Assert backpressure on Wishbone
            i_wb_stall = 1;
            
            // Send address
            send_aw(9, 32'h00005000, 8'd1, 3'b010, 2'b01);
            
            // Send write data
            i_axi_wdata = 32'hCAFEBABE;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            while (!(o_axi_wready && i_axi_wvalid)) begin
                @(posedge i_axi_clk);
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            
            // Release backpressure
            i_wb_stall = 0;
            
            // Complete Wishbone transaction
            wb_complete(0);
            
            // Check response
            check_response(9, 2'b00);
            
            test_count = test_count + 1;
        end
    endtask
    
    // Monitor awready assertion
    always @(posedge i_axi_clk) begin
        if (o_axi_awready && i_axi_awvalid) begin
            aw_handshake_count = aw_handshake_count + 1;
        end
    end
    
    // Main test sequence
    initial begin
        test_count = 0;
        aw_handshake_count = 0;
        
        // Run tests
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_AW_CHANNEL] Simulation timeout"); end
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
    
    // Task to send AXI write address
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
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data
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
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction and acknowledge
    task wb_ack_transaction;
        begin
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
        end
    endtask
    
    // Test 1: filling_active - Verify address and data capture during burst
    task test_filling_active;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [7:0] burst_len;
        integer i;
        begin
            $display("Testing filling_active...");
            reset_dut();
            
            base_addr = 28'h00001000;
            burst_len = 8'd3; // 4 beats total
            
            // Send address
            send_aw(6'h01, base_addr, burst_len, 3'b010, 2'b01); // INCR burst, 4 bytes
            
            // Send data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hA0A0A0A0 + i, 4'hF, (i == burst_len));
                // Check that address FIFO is being filled
                if (i < burst_len) begin
                    // After each beat except last, filling should still be active
                    // We can verify by checking that awready/wready are still working
                    if (!o_axi_awready && !o_axi_wready) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_active - FIFO full before burst complete"); end
                    end
                end
            end
            
            // Complete Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                wb_ack_transaction();
            end
            
            // Check response
            @(posedge i_axi_clk);
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_active - No response generated"); end
            end
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_active - Unexpected response code"); end
            end
            if (o_axi_bid != 6'h01) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_active - Wrong response ID"); end
            end
        end
    endtask
    
    // Test 2: filling_last_beat - Verify filling flag cleared after last beat
    task test_filling_last_beat;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [7:0] burst_len;
        integer i;
        begin
            $display("Testing filling_last_beat...");
            reset_dut();
            
            base_addr = 28'h00002000;
            burst_len = 8'd1; // 2 beats total
            
            // Send address
            send_aw(6'h02, base_addr, burst_len, 3'b010, 2'b01);
            
            // Send first data beat (not last)
            send_w(32'h11111111, 4'hF, 0);
            
            // Send last data beat
            send_w(32'h22222222, 4'hF, 1);
            
            // After last beat, verify no more data is accepted for this burst
            // Try to send another beat - should not be accepted immediately
            i_axi_wdata = 32'h33333333;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 0;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            // The DUT should not accept this data as it's not part of the burst
            // (wready might be high if FIFO has space, but it should be for a new burst)
            i_axi_wvalid = 0;
            
            // Complete Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                wb_ack_transaction();
            end
            
            // Check response
            @(posedge i_axi_clk);
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_last_beat - No response generated"); end
            end
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_last_beat - Unexpected response code"); end
            end
        end
    endtask
    
    // Test 3: filling_not_full - Verify FIFO can accept multiple beats
    task test_filling_not_full;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [7:0] burst_len;
        integer i;
        begin
            $display("Testing filling_not_full...");
            reset_dut();
            
            base_addr = 28'h00003000;
            burst_len = 8'd7; // 8 beats total - tests FIFO depth
            
            // Send address
            send_aw(6'h03, base_addr, burst_len, 3'b010, 2'b01);
            
            // Send all data beats without waiting for Wishbone
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hB0B0B0B0 + i, 4'hF, (i == burst_len));
            end
            
            // Complete all Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                wb_ack_transaction();
            end
            
            // Check response
            @(posedge i_axi_clk);
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_not_full - No response generated"); end
            end
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_not_full - Unexpected response code"); end
            end
        end
    endtask
    
    // Test 4: filling_increment - Verify address increment for INCR bursts
    task test_filling_increment;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [7:0] burst_len;
        integer i;
        reg [C_AXI_ADDR_WIDTH-1:0] expected_addr;
        begin
            $display("Testing filling_increment...");
            reset_dut();
            
            base_addr = 28'h00004000;
            burst_len = 8'd2; // 3 beats total
            
            // Send address with INCR burst
            send_aw(6'h04, base_addr, burst_len, 3'b010, 2'b01);
            
            // Send data beats
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hC0C0C0C0 + i, 4'hF, (i == burst_len));
            end
            
            // Check Wishbone addresses increment by 4 (32-bit data)
            expected_addr = base_addr;
            for (i = 0; i <= burst_len; i = i + 1) begin
                @(posedge i_axi_clk);
                while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
                if (o_wb_addr !== expected_addr[AW-1:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment - Address mismatch at beat %0d: expected %h, got %h", 
                           i, expected_addr[AW-1:0], o_wb_addr); end
                end
                i_wb_ack = 1;
                @(posedge i_axi_clk);
                i_wb_ack = 0;
                expected_addr = expected_addr + 4;
            end
            
            // Check response
            @(posedge i_axi_clk);
            if (!o_axi_bvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment - No response generated"); end
            end
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment - Unexpected response code"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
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
        i_axi_bready = 1; // Always ready for responses
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;
        
        // Run tests
        test_filling_active();
        test_filling_last_beat();
        test_filling_not_full();
        test_filling_increment();
        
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
    integer test_count;
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [AW-1:0] expected_addr;
    reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
    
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
            #20;
            i_axi_reset_n = 1;
            #20;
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
            i_axi_wlast = (awlen == 0) ? 1 : 0;
            i_axi_wvalid = 1;
            
            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            i_axi_wdata = 0;
            i_axi_wstrb = 0;
            i_axi_wlast = 0;
        end
    endtask
    
    // Task to check Wishbone transaction start
    task check_wb_start;
        input [AW-1:0] exp_addr;
        input [C_AXI_DATA_WIDTH-1:0] exp_data;
        input [C_AXI_DATA_WIDTH/8-1:0] exp_sel;
        begin
            // Wait for Wishbone transaction to start
            #20;
            if (o_wb_cyc !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc_asserted - cyc not asserted"); end
            if (o_wb_stb !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb_asserted - stb not asserted"); end
            if (o_wb_addr !== exp_addr)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero - addr mismatch: expected %h, got %h", exp_addr, o_wb_addr); end
            if (o_wb_data !== exp_data)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero - data mismatch: expected %h, got %h", exp_data, o_wb_data); end
            if (o_wb_sel !== exp_sel)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected %h, got %h", exp_sel, o_wb_sel); end
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Basic write transaction with nonzero address and data
        test_count = test_count + 1;
        expected_addr = 26'h0000001;
        expected_data = 32'hDEADBEEF;
        expected_sel = 4'hF;
        
        send_axi_write(6'h01, 28'h0000001, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 2: Write with different address and data
        test_count = test_count + 1;
        expected_addr = 26'h0000100;
        expected_data = 32'h12345678;
        expected_sel = 4'h3;
        
        send_axi_write(6'h02, 28'h0000100, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 3: Write with byte selects
        test_count = test_count + 1;
        expected_addr = 26'h0000200;
        expected_data = 32'hA5A5A5A5;
        expected_sel = 4'h5;
        
        send_axi_write(6'h03, 28'h0000200, 8'h00, 3'b010, 2'b01, expected_data, expected_sel);
        check_wb_start(expected_addr, expected_data, expected_sel);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 4: Verify no Wishbone transaction when only address is sent
        test_count = test_count + 1;
        @(posedge i_axi_clk);
        i_axi_awid = 6'h04;
        i_axi_awaddr = 28'h0000300;
        i_axi_awlen = 8'h00;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        while (!o_axi_awready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        // Check that no Wishbone transaction starts
        #20;
        if (o_wb_cyc !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without data"); end
        if (o_wb_stb !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without data"); end
        
        // Now send data to complete the transaction
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;
        
        while (!o_axi_wready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        
        // Check Wishbone transaction starts
        check_wb_start(26'h0000300, 32'hCAFEBABE, 4'hF);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Test 5: Verify no Wishbone transaction when only data is sent
        test_count = test_count + 1;
        @(posedge i_axi_clk);
        i_axi_wdata = 32'h11112222;
        i_axi_wstrb = 4'hF;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;
        
        while (!o_axi_wready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_wvalid = 0;
        
        // Check that no Wishbone transaction starts
        #20;
        if (o_wb_cyc !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - cyc asserted without address"); end
        if (o_wb_stb !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_start_condition - stb asserted without address"); end
        
        // Send address to complete the transaction
        @(posedge i_axi_clk);
        i_axi_awid = 6'h05;
        i_axi_awaddr = 28'h0000400;
        i_axi_awlen = 8'h00;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        while (!o_axi_awready) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_awvalid = 0;
        
        // Check Wishbone transaction starts
        check_wb_start(26'h0000400, 32'h11112222, 4'hF);
        
        // Complete the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for response
        i_axi_bready = 1;
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

  // Parameters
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

  // Internal tracking
  integer wb_transfers_completed;
  integer wb_stall_count;
  integer wb_no_stall_count;
  integer wb_cycle_end_count;
  integer wb_ack_after_strobe_count;
  reg [AW-1:0] expected_addr;
  reg [C_AXI_DATA_WIDTH-1:0] expected_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
  reg [C_AXI_ID_WIDTH-1:0] expected_bid;
  reg [1:0] expected_bresp;
  reg expected_bvalid;
  reg [7:0] burst_len;
  reg [2:0] burst_size;
  reg [1:0] burst_type;
  reg [AW-1:0] base_addr;
  reg [C_AXI_DATA_WIDTH-1:0] test_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] test_strb;
  integer i;
  integer beat_count;
  reg [AW-1:0] current_addr;
  reg [C_AXI_DATA_WIDTH-1:0] current_data;
  reg [C_AXI_DATA_WIDTH/8-1:0] current_sel;
  reg wb_cycle_active;
  reg wb_strobe_active;
  reg [LGFIFO-1:0] expected_neck;
  reg [LGFIFO-1:0] expected_torso;
  reg [LGFIFO-1:0] expected_ahead;
  reg [LGFIFO-1:0] expected_dhead;
  reg [LGFIFO-1:0] expected_tail;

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
      wb_transfers_completed = 0;
      wb_stall_count = 0;
      wb_no_stall_count = 0;
      wb_cycle_end_count = 0;
      wb_ack_after_strobe_count = 0;
      expected_bid = 0;
      expected_bresp = 0;
      expected_bvalid = 0;
      wb_cycle_active = 0;
      wb_strobe_active = 0;
      expected_neck = 0;
      expected_torso = 0;
      expected_ahead = 0;
      expected_dhead = 0;
      expected_tail = 0;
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
      i_axi_wdata = wdata;
      i_axi_wstrb = wstrb;
      i_axi_wlast = 1;
      i_axi_wvalid = 1;
      
      // Wait for wready
      wait(o_axi_wready);
      @(posedge i_axi_clk);
      i_axi_wvalid = 0;
      i_axi_wlast = 0;
      
      // Set expected values
      expected_bid = awid;
      expected_bresp = 2'b00;
      expected_bvalid = 1;
      base_addr = awaddr;
      burst_len = awlen;
      burst_size = awsize;
      burst_type = awburst;
      test_data = wdata;
      test_strb = wstrb;
      beat_count = 0;
    end
  endtask

  // Task: Wait for Wishbone transaction start
  task wait_for_wb_start;
    begin
      wait(o_wb_cyc && o_wb_stb);
      wb_cycle_active = 1;
      wb_strobe_active = 1;
      // Check address and data
      if (o_wb_addr !== base_addr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone address mismatch: expected %h, got %h", base_addr, o_wb_addr); end
      end
      if (o_wb_data !== test_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone data mismatch: expected %h, got %h", test_data, o_wb_data); end
      end
      if (o_wb_sel !== test_strb) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Wishbone strobe mismatch: expected %h, got %h", test_strb, o_wb_sel); end
      end
    end
  endtask

  // Task: Check Wishbone transaction with ack
  task check_wb_ack;
    begin
      // Assert ack
      i_wb_ack = 1;
      i_wb_stall = 0;
      @(posedge i_axi_clk);
      i_wb_ack = 0;
      wb_transfers_completed = wb_transfers_completed + 1;
      wb_ack_after_strobe_count = wb_ack_after_strobe_count + 1;
      // Check that strobe is deasserted after ack
      if (o_wb_stb !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not deasserted after ack"); end
      end
    end
  endtask

  // Task: Check Wishbone transaction with stall
  task check_wb_stall;
    begin
      // Assert stall
      i_wb_stall = 1;
      i_wb_ack = 0;
      @(posedge i_axi_clk);
      wb_stall_count = wb_stall_count + 1;
      // Check that strobe is held
      if (o_wb_stb !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not held during stall"); end
      end
      // Check that cycle is still active
      if (o_wb_cyc !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Cycle deasserted during stall"); end
      end
      // Deassert stall
      i_wb_stall = 0;
      @(posedge i_axi_clk);
    end
  endtask

  // Task: Check Wishbone transaction with no stall
  task check_wb_no_stall;
    begin
      i_wb_stall = 0;
      i_wb_ack = 0;
      @(posedge i_axi_clk);
      wb_no_stall_count = wb_no_stall_count + 1;
      // Check that strobe is still asserted
      if (o_wb_stb !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe deasserted without ack"); end
      end
    end
  endtask

  // Task: Check cycle end
  task check_wb_cycle_end;
    begin
      // Wait for cycle to deassert
      wait(!o_wb_cyc);
      wb_cycle_end_count = wb_cycle_end_count + 1;
      wb_cycle_active = 0;
      wb_strobe_active = 0;
      // Check strobe is also deasserted
      if (o_wb_stb !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Strobe not deasserted with cycle"); end
      end
    end
  endtask

  // Task: Check AXI response
  task check_axi_response;
    begin
      // Wait for response
      wait(o_axi_bvalid);
      if (o_axi_bid !== expected_bid) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response ID mismatch: expected %h, got %h", expected_bid, o_axi_bid); end
      end
      if (o_axi_bresp !== expected_bresp) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] AXI response code mismatch: expected %h, got %h", expected_bresp, o_axi_bresp); end
      end
      // Accept response
      i_axi_bready = 1;
      @(posedge i_axi_clk);
      i_axi_bready = 0;
      expected_bvalid = 0;
    end
  endtask

  // Test 1: wb_ack_received - Single beat transaction with ack
  task test_wb_ack_received;
    begin
      $display("Starting test: wb_ack_received");
      reset_dut();
      
      // Send single beat write
      send_axi_write(3, 32'h00001000, 0, 2'b10, 2'b00, 32'hDEADBEEF, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check ack behavior
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify counts
      if (wb_transfers_completed !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 transfer completed, got %0d", wb_transfers_completed); end
      end
      if (wb_ack_after_strobe_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 ack after strobe, got %0d", wb_ack_after_strobe_count); end
      end
      if (wb_cycle_end_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 cycle end, got %0d", wb_cycle_end_count); end
      end
    end
  endtask

  // Test 2: wb_stall_active - Transaction with stall
  task test_wb_stall_active;
    begin
      $display("Starting test: wb_stall_active");
      reset_dut();
      
      // Send single beat write
      send_axi_write(5, 32'h00002000, 0, 2'b10, 2'b00, 32'h12345678, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check stall behavior
      check_wb_stall();
      
      // Now complete with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify stall count
      if (wb_stall_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 stall, got %0d", wb_stall_count); end
      end
    end
  endtask

  // Test 3: wb_no_stall - Transaction without stall
  task test_wb_no_stall;
    begin
      $display("Starting test: wb_no_stall");
      reset_dut();
      
      // Send single beat write
      send_axi_write(7, 32'h00003000, 0, 2'b10, 2'b00, 32'hABCDEF01, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Check no stall behavior
      check_wb_no_stall();
      
      // Complete with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify no stall count
      if (wb_no_stall_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 no-stall, got %0d", wb_no_stall_count); end
      end
    end
  endtask

  // Test 4: wb_neck_advance - Multiple beats with neck advancement
  task test_wb_neck_advance;
    begin
      $display("Starting test: wb_neck_advance");
      reset_dut();
      
      // Send 2-beat burst
      send_axi_write(9, 32'h00004000, 1, 2'b10, 2'b00, 32'h11111111, 4'hF);
      
      // Wait for first Wishbone transaction
      wait_for_wb_start();
      
      // Complete first beat with ack
      check_wb_ack();
      
      // Check that cycle remains active for second beat
      if (o_wb_cyc !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Cycle deasserted before burst complete"); end
      end
      
      // Wait for second beat
      wait(o_wb_stb);
      wb_strobe_active = 1;
      
      // Check address increment for second beat
      if (o_wb_addr !== (base_addr + 4)) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Second beat address mismatch: expected %h, got %h", base_addr + 4, o_wb_addr); end
      end
      
      // Complete second beat with ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify transfer count
      if (wb_transfers_completed !== 2) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 2 transfers completed, got %0d", wb_transfers_completed); end
      end
    end
  endtask

  // Test 5: wb_cycle_end - Cycle deassertion after burst complete
  task test_wb_cycle_end;
    begin
      $display("Starting test: wb_cycle_end");
      reset_dut();
      
      // Send 3-beat burst
      send_axi_write(11, 32'h00005000, 2, 2'b10, 2'b00, 32'h22222222, 4'hF);
      
      // Process all beats
      for (i = 0; i < 3; i = i + 1) begin
        // Wait for Wishbone transaction
        wait(o_wb_cyc && o_wb_stb);
        wb_strobe_active = 1;
        
        // Check address
        current_addr = base_addr + (i * 4);
        if (o_wb_addr !== current_addr) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Beat %0d address mismatch: expected %h, got %h", i, current_addr, o_wb_addr); end
        end
        
        // Complete with ack
        check_wb_ack();
      end
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify cycle end count
      if (wb_cycle_end_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 cycle end, got %0d", wb_cycle_end_count); end
      end
    end
  endtask

  // Test 6: wb_ack_after_strobe - Ack after strobe with stall in between
  task test_wb_ack_after_strobe;
    begin
      $display("Starting test: wb_ack_after_strobe");
      reset_dut();
      
      // Send single beat write
      send_axi_write(13, 32'h00006000, 0, 2'b10, 2'b00, 32'h33333333, 4'hF);
      
      // Wait for Wishbone transaction
      wait_for_wb_start();
      
      // Apply stall first
      check_wb_stall();
      
      // Then ack
      check_wb_ack();
      
      // Check cycle end
      check_wb_cycle_end();
      
      // Check AXI response
      check_axi_response();
      
      // Verify ack after strobe count
      if (wb_ack_after_strobe_count !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Expected 1 ack after strobe, got %0d", wb_ack_after_strobe_count); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize
    i_axi_clk = 0;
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
    test_wb_ack_received();
    test_wb_stall_active();
    test_wb_no_stall();
    test_wb_neck_advance();
    test_wb_cycle_end();
    test_wb_ack_after_strobe();
    
    // All tests passed
    $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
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
            i_axi_wlast = (awlen == 0) ? 1 : 0;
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
    
    // Task to wait for AXI response
    task wait_axi_response;
        begin
            while (!o_axi_bvalid) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_err_during_stb - Error during strobe
    initial begin
        reset_dut();
        
        // Send single write transaction
        send_axi_write(3, 32'h00001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error during strobe
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Check that Wishbone cycle and strobe are deasserted
        @(posedge i_axi_clk);
        if (o_wb_cyc !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error during strobe"); end
        if (o_wb_stb !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_stb not deasserted after error during strobe"); end
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response
        if (o_axi_bresp !== 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %02b", o_axi_bresp); end
        if (o_axi_bid !== 3)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=3, got %0d", o_axi_bid); end
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] wb_err_during_stb");
    end
    
    // Test 2: wb_err_during_cycle - Error during cycle but not strobe
    initial begin
        // Wait for test 1 to complete
        #100;
        reset_dut();
        
        // Send single write transaction
        send_axi_write(5, 32'h00002000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Wait for strobe to deassert (if it does)
        while (o_wb_stb) @(posedge i_axi_clk);
        
        // Assert error while cycle is still active
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Check that cycle is deasserted
        @(posedge i_axi_clk);
        if (o_wb_cyc !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc not deasserted after error during cycle"); end
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response
        if (o_axi_bresp !== 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected error response (2'b10), got %02b", o_axi_bresp); end
        if (o_axi_bid !== 5)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=5, got %0d", o_axi_bid); end
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle");
    end
    
    // Test 3: err_state_active - No new transaction while in error state
    initial begin
        // Wait for test 2 to complete
        #200;
        reset_dut();
        
        // Send first transaction that will error
        send_axi_write(7, 32'h00003000, 8'd0, 3'b010, 2'b01, 32'hA5A5A5A5, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Wait for error state to be active (cycle deasserted)
        while (o_wb_cyc) @(posedge i_axi_clk);
        
        // Try to send another transaction while in error state
        @(posedge i_axi_clk);
        i_axi_awid = 8;
        i_axi_awaddr = 32'h00004000;
        i_axi_awlen = 8'd0;
        i_axi_awsize = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 1;
        
        // Check that awready is not asserted while in error state
        @(posedge i_axi_clk);
        if (o_axi_awready !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] awready asserted while in error state"); end
        
        // Deassert awvalid
        i_axi_awvalid = 0;
        
        // Wait for AXI response for first transaction
        wait_axi_response();
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] err_state_active");
    end
    
    // Test 4: err_state_clear - Error state cleared after response propagated
    initial begin
        // Wait for test 3 to complete
        #300;
        reset_dut();
        
        // Send first transaction that will error
        send_axi_write(9, 32'h00005000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Assert error
        @(posedge i_axi_clk);
        i_wb_err = 1;
        @(posedge i_axi_clk);
        i_wb_err = 0;
        
        // Wait for AXI response
        wait_axi_response();
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        // Wait a few cycles for error state to clear
        repeat (5) @(posedge i_axi_clk);
        
        // Now send a successful transaction
        send_axi_write(10, 32'h00006000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
        
        // Wait for Wishbone transaction to start
        wait_wb_start();
        
        // Complete with ack
        @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        
        // Wait for AXI response
        wait_axi_response();
        
        // Check response is OKAY
        if (o_axi_bresp !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response after error state cleared, got %02b", o_axi_bresp); end
        if (o_axi_bid !== 10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected bid=10, got %0d", o_axi_bid); end
        
        // Accept response
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING] err_state_clear");
    end
    
    // Final check
    initial begin
        #500;
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;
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
            i_wb_stall = 0;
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
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask

    // Test 1: aw_ready_when_space - awready should be high when FIFO has space
    initial begin
        reset_dut();
        
        // Check awready is high after reset (FIFO empty)
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when address FIFO has space"); end
        end
        
        // Send one address to fill some space
        send_aw(3'b001, 28'h000100, 8'd0, 3'b010, 2'b01);
        
        // Check awready still high (FIFO not full)
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when address FIFO has space"); end
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space");
    end

    // Test 2: w_ready_when_space - wready should be high when data FIFO has space
    initial begin
        reset_dut();
        
        // Check wready is high after reset (FIFO empty)
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when data FIFO has space"); end
        end
        
        // Send one data beat
        send_w(32'hDEADBEEF, 4'hF, 1'b1);
        
        // Check wready still high (FIFO not full)
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space"); end
        end
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_ready_when_space");
    end

    // Test 3: aw_fifo_full - awready should be low when address FIFO is full
    initial begin
        reset_dut();
        
        // Fill address FIFO with 16 entries (FIFO depth)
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full"); end
        end
        
        // Complete one Wishbone transaction to free space
        wb_complete();
        
        // Now awready should be high again
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not reasserted after FIFO space freed"); end
        end
        
        i_axi_awvalid = 0;
        @(posedge i_axi_clk);
        
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_fifo_full");
    end

    // Test 4: w_fifo_full - wready should be low when data FIFO is full
    initial begin
        reset_dut();
        
        // Fill data FIFO with 16 entries (FIFO depth)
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full"); end
        end
        
        // Complete one Wishbone transaction to free space
        wb_complete();
        
        // Now wready should be high again
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not reasserted after FIFO space freed"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted when address FIFO has space"); end
            end
            send_aw(3'b001, 28'h000100, 8'd0, 3'b010, 2'b01);
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted when address FIFO has space"); end
            end
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] aw_ready_when_space");
        end
        
        // Test 2: w_ready_when_space
        begin
            reset_dut();
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted when data FIFO has space"); end
            end
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready asserted when address FIFO is full"); end
            end
            wb_complete();
            @(posedge i_axi_clk);
            if (!o_axi_awready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not reasserted after FIFO space freed"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready asserted when data FIFO is full"); end
            end
            wb_complete();
            @(posedge i_axi_clk);
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not reasserted after FIFO space freed"); end
            end
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
            $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE] w_fifo_full");
        end
        
        // All tests passed
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_AW_CHANNEL u_REQ_AXI_AW_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_AW_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
