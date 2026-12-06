module tb_REQ_RESET;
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
    
    // Task to check reset state (only signals specified in REQ_RESET)
    task check_reset_state();
        // Check Wishbone control signals (must be cleared)
        if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not cleared after reset");
        if (o_wb_stb !== 0) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not cleared after reset");
        
        // Check AXI response signals (must be cleared)
        if (o_axi_bvalid !== 0) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not cleared after reset");
        if (o_axi_bid !== 0) $fatal(1, "FAIL: [REQ_RESET] o_axi_bid not cleared after reset");
        if (o_axi_bresp !== 0) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not cleared after reset");
        
`ifdef FORMAL
        // Check FIFO pointers if formal signals are available
        if (f_fifo_ahead !== 0) $fatal(1, "FAIL: [REQ_RESET] f_fifo_ahead not cleared after reset");
        if (f_fifo_dhead !== 0) $fatal(1, "FAIL: [REQ_RESET] f_fifo_dhead not cleared after reset");
        if (f_fifo_neck !== 0) $fatal(1, "FAIL: [REQ_RESET] f_fifo_neck not cleared after reset");
        if (f_fifo_torso !== 0) $fatal(1, "FAIL: [REQ_RESET] f_fifo_torso not cleared after reset");
        if (f_fifo_tail !== 0) $fatal(1, "FAIL: [REQ_RESET] f_fifo_tail not cleared after reset");
`endif
    endtask
    
    // Task to check DUT is ready for new transactions after reset release
    task check_ready_after_reset();
        // After reset release, DUT should be ready to accept new transactions
        // (awready and wready may be asserted in idle state)
        // We don't check these values as they are not specified reset values
        // but we verify the DUT can accept a new transaction
        if (o_axi_awready !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not asserted after reset release");
        if (o_axi_wready !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not asserted after reset release");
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
        
        // Check DUT is ready for new transactions
        check_ready_after_reset();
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
        
        // Check DUT is ready for new transactions
        check_ready_after_reset();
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end
    
endmodule
