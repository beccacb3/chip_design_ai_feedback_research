`timescale 1ns/1ps

module tb_REQ_WB_ERROR_HANDLING;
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
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error");
            if (o_wb_stb !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_stb not deasserted after error");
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
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error during cycle");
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
            if (o_wb_cyc !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New WB transaction started while in error state");
            if (o_wb_stb !== 0) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] WB strobe asserted while in error state");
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
            if (o_axi_bid !== expected_id) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch");
            if (o_axi_bresp !== 2'b10) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected SLVERR response");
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
            if (o_axi_bresp !== 2'b00) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response");
            if (o_axi_bid !== expected_id) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout");
    end

endmodule
