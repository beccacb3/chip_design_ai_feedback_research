`timescale 1ns/1ps

module tb_REQ_AXI_W_CHANNEL;
    // DUT parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    
    // Testbench signals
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
    integer test_count;
    integer errors;
    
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
        end
    endtask
    
    // Test 1: w_handshake - basic write data handshake
    task test_w_handshake;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_handshake");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h01, 28'h0000000, 8'h00, 3'b010, 2'b01);
            
            // Send data
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'hDEADBEEF) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake data mismatch: expected DEADBEEF, got %h", wb_data);
            end
            if (wb_sel !== 4'hF) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake strobe mismatch: expected F, got %h", wb_sel);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("PASS: w_handshake");
        end
    endtask
    
    // Test 2: w_data_nonzero - non-zero data transfer
    task test_w_data_nonzero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_data_nonzero");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h02, 28'h0000100, 8'h00, 3'b010, 2'b01);
            
            // Send non-zero data
            send_w(32'h12345678, 4'hA, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'h12345678) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero data mismatch: expected 12345678, got %h", wb_data);
            end
            if (wb_sel !== 4'hA) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero strobe mismatch: expected A, got %h", wb_sel);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("PASS: w_data_nonzero");
        end
    endtask
    
    // Test 3: w_data_zero - zero data transfer
    task test_w_data_zero;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_data_zero");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h03, 28'h0000200, 8'h00, 3'b010, 2'b01);
            
            // Send zero data
            send_w(32'h00000000, 4'h0, 1'b1);
            
            // Check Wishbone transaction
            wait_wb_write(wb_data, wb_sel);
            
            if (wb_data !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero data mismatch: expected 00000000, got %h", wb_data);
            end
            if (wb_sel !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero strobe mismatch: expected 0, got %h", wb_sel);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("PASS: w_data_zero");
        end
    endtask
    
    // Test 4: w_fifo_not_full - multiple beats without overflow
    task test_w_fifo_not_full;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        integer i;
        begin
            $display("Test: w_fifo_not_full");
            reset_dut();
            
            // Send address for 4-beat burst
            send_aw(6'h04, 28'h0000300, 8'h03, 3'b010, 2'b01);
            
            // Send 4 beats of data
            for (i = 0; i < 4; i = i + 1) begin
                send_w(32'hA0000000 + i, 4'hF, (i == 3) ? 1'b1 : 1'b0);
            end
            
            // Check all 4 Wishbone transactions
            for (i = 0; i < 4; i = i + 1) begin
                wait_wb_write(wb_data, wb_sel);
                if (wb_data !== (32'hA0000000 + i)) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d data mismatch: expected %h, got %h", i, 32'hA0000000+i, wb_data);
                end
                if (wb_sel !== 4'hF) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d strobe mismatch: expected F, got %h", i, wb_sel);
                end
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("PASS: w_fifo_not_full");
        end
    endtask
    
    // Test 5: w_backpressure - data with Wishbone stall
    task test_w_backpressure;
        reg [C_AXI_DATA_WIDTH-1:0] wb_data;
        reg [C_AXI_DATA_WIDTH/8-1:0] wb_sel;
        begin
            $display("Test: w_backpressure");
            reset_dut();
            
            // Send address for single beat
            send_aw(6'h05, 28'h0000400, 8'h00, 3'b010, 2'b01);
            
            // Send data
            send_w(32'hCAFEBABE, 4'hF, 1'b1);
            
            // Wait for Wishbone transaction with stall
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            
            // Assert stall
            i_wb_stall = 1;
            @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_wb_stall = 0;
            
            // Complete transaction
            wb_data = o_wb_data;
            wb_sel = o_wb_sel;
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            if (wb_data !== 32'hCAFEBABE) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure data mismatch: expected CAFEBABE, got %h", wb_data);
            end
            if (wb_sel !== 4'hF) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure strobe mismatch: expected F, got %h", wb_sel);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("PASS: w_backpressure");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        // Run all tests
        test_w_handshake();
        test_count = test_count + 1;
        
        test_w_data_nonzero();
        test_count = test_count + 1;
        
        test_w_data_zero();
        test_count = test_count + 1;
        
        test_w_fifo_not_full();
        test_count = test_count + 1;
        
        test_w_backpressure();
        test_count = test_count + 1;
        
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
