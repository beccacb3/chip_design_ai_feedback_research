`timescale 1ns/1ps

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake data mismatch: expected DEADBEEF, got %h", wb_data); end
            end
            if (wb_sel !== 4'hF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake strobe mismatch: expected F, got %h", wb_sel); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero data mismatch: expected 12345678, got %h", wb_data); end
            end
            if (wb_sel !== 4'hA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero strobe mismatch: expected A, got %h", wb_sel); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero data mismatch: expected 00000000, got %h", wb_data); end
            end
            if (wb_sel !== 4'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero strobe mismatch: expected 0, got %h", wb_sel); end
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d data mismatch: expected %h, got %h", i, 32'hA0000000+i, wb_data); end
                end
                if (wb_sel !== 4'hF) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full beat %0d strobe mismatch: expected F, got %h", i, wb_sel); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure data mismatch: expected CAFEBABE, got %h", wb_data); end
            end
            if (wb_sel !== 4'hF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure strobe mismatch: expected F, got %h", wb_sel); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Testbench timeout"); end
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
            
            repeat (2) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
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
            
            // Wait for handshake
            @(posedge i_axi_clk);
            while (!o_axi_awready) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
            @(posedge i_axi_clk);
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
            
            // Wait for handshake
            @(posedge i_axi_clk);
            while (!o_axi_wready) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to check Wishbone transaction
    task check_wb_transaction;
        input [AW-1:0] expected_addr;
        input [C_AXI_DATA_WIDTH-1:0] expected_data;
        input [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
        begin
            // Wait for Wishbone transaction
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            
            // Check address
            if (o_wb_addr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone address mismatch: expected %h, got %h", 
                       expected_addr, o_wb_addr); end
            end
            
            // Check data
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone data mismatch: expected %h, got %h", 
                       expected_data, o_wb_data); end
            end
            
            // Check byte selects
            if (o_wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wishbone byte select mismatch: expected %h, got %h", 
                       expected_sel, o_wb_sel); end
            end
            
            // Acknowledge transaction
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: filling_active - Verify filling continues for multiple beats
    task test_filling_active;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_active");
            reset_dut();
            
            // Send burst of 4 beats, INCR burst
            base_addr = 28'h0000100;
            send_aw(6'h01, base_addr, 8'd3, 3'b010, 2'b01); // 4 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 4; i = i + 1) begin
                data = 32'hA0000000 | i;
                send_w(data, 4'hF, (i == 3) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 4; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hA0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_active passed");
        end
    endtask
    
    // Test 2: filling_last_beat - Verify filling stops after last beat
    task test_filling_last_beat;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_last_beat");
            reset_dut();
            
            // Send burst of 2 beats
            base_addr = 28'h0000200;
            send_aw(6'h02, base_addr, 8'd1, 3'b010, 2'b01); // 2 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 2; i = i + 1) begin
                data = 32'hB0000000 | i;
                send_w(data, 4'hF, (i == 1) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 2; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hB0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Verify no more Wishbone transactions occur
            @(posedge i_axi_clk);
            if (o_wb_cyc || o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected Wishbone transaction after last beat"); end
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_last_beat passed");
        end
    endtask
    
    // Test 3: filling_not_full - Verify filling continues when FIFO not full
    task test_filling_not_full;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_not_full");
            reset_dut();
            
            // Send burst of 8 beats (less than FIFO depth)
            base_addr = 28'h0000300;
            send_aw(6'h03, base_addr, 8'd7, 3'b010, 2'b01); // 8 beats, 4-byte, INCR
            
            // Send all data beats without waiting for Wishbone
            for (i = 0; i < 8; i = i + 1) begin
                data = 32'hC0000000 | i;
                send_w(data, 4'hF, (i == 7) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions
            for (i = 0; i < 8; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hC0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_not_full passed");
        end
    endtask
    
    // Test 4: filling_increment - Verify address increment for INCR bursts
    task test_filling_increment;
        reg [C_AXI_ADDR_WIDTH-1:0] base_addr;
        reg [AW-1:0] expected_addr;
        reg [C_AXI_DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("Test: filling_increment");
            reset_dut();
            
            // Send burst of 3 beats with INCR burst type
            base_addr = 28'h0000400;
            send_aw(6'h04, base_addr, 8'd2, 3'b010, 2'b01); // 3 beats, 4-byte, INCR
            
            // Send data beats
            for (i = 0; i < 3; i = i + 1) begin
                data = 32'hD0000000 | i;
                send_w(data, 4'hF, (i == 2) ? 1'b1 : 1'b0);
            end
            
            // Check Wishbone transactions with incrementing addresses
            for (i = 0; i < 3; i = i + 1) begin
                expected_addr = (base_addr + (i * 4)) & 26'h3FFFFFF;
                data = 32'hD0000000 | i;
                check_wb_transaction(expected_addr, data, 4'hF);
            end
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code %h", o_axi_bresp); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  filling_increment passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        // Run all tests
        test_filling_active();
        test_count = test_count + 1;
        
        test_filling_last_beat();
        test_count = test_count + 1;
        
        test_filling_not_full();
        test_count = test_count + 1;
        
        test_filling_increment();
        test_count = test_count + 1;
        
        // All tests passed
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
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [AW-1:0] expected_addr;
    reg [C_AXI_DATA_WIDTH/8-1:0] expected_sel;
    integer test_count;
    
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
            
            repeat (2) @(posedge i_axi_clk);
            i_axi_reset_n = 1;
            repeat (2) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send AXI write address
    task send_axi_addr;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        begin
            @(posedge i_axi_clk);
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
            
            // Wait for handshake
            while (!o_axi_awready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data
    task send_axi_data;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            
            // Wait for handshake
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction
    task wait_for_wb_transaction;
        begin
            // Wait for cyc and stb to be asserted
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Sample after settling
            @(negedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_start_condition - Verify transaction starts when both FIFOs have entries
    task test_wb_start_condition;
        begin
            $display("  Testing wb_start_condition...");
            reset_dut();
            
            // Send address and data to fill both FIFOs
            expected_addr = 26'h0000001;  // Non-zero address
            expected_data = 32'hDEADBEEF; // Non-zero data
            expected_sel = 4'hF;          // All byte lanes
            
            send_axi_addr(3'h1, 28'h0000001, 8'h0, 3'b010, 2'b01);
            send_axi_data(expected_data, expected_sel, 1'b1);
            
            // Wait for Wishbone transaction to start
            wait_for_wb_transaction();
            
            // Check cyc and stb are asserted
            if (!o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not asserted when FIFOs have entries"); end
            end
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not asserted when FIFOs have entries"); end
            end
            
            // Complete the transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  wb_start_condition passed");
        end
    endtask
    
    // Test 2: wb_cyc_asserted - Verify cyc remains asserted during transaction
    task test_wb_cyc_asserted;
        begin
            $display("  Testing wb_cyc_asserted...");
            reset_dut();
            
            // Send address and data
            expected_addr = 26'h0000002;
            expected_data = 32'h12345678;
            expected_sel = 4'hF;
            
            send_axi_addr(3'h2, 28'h0000002, 8'h0, 3'b010, 2'b01);
            send_axi_data(expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify cyc is high
            if (o_wb_cyc !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not high during active transaction"); end
            end
            
            // Complete transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  wb_cyc_asserted passed");
        end
    endtask
    
    // Test 3: wb_stb_asserted - Verify stb is asserted with valid data
    task test_wb_stb_asserted;
        begin
            $display("  Testing wb_stb_asserted...");
            reset_dut();
            
            // Send address and data
            expected_addr = 26'h0000003;
            expected_data = 32'hABCDEF01;
            expected_sel = 4'hF;
            
            send_axi_addr(3'h3, 28'h0000003, 8'h0, 3'b010, 2'b01);
            send_axi_data(expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify stb is high
            if (o_wb_stb !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not high during active transaction"); end
            end
            
            // Complete transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  wb_stb_asserted passed");
        end
    endtask
    
    // Test 4: wb_addr_nonzero - Verify address is correctly presented
    task test_wb_addr_nonzero;
        begin
            $display("  Testing wb_addr_nonzero...");
            reset_dut();
            
            // Send address and data with non-zero address
            expected_addr = 26'h0000ABC0;
            expected_data = 32'hCAFEBABE;
            expected_sel = 4'hF;
            
            send_axi_addr(3'h4, 28'h0000ABC0, 8'h0, 3'b010, 2'b01);
            send_axi_data(expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify address
            if (o_wb_addr !== expected_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] address mismatch. Expected %h, got %h", 
                       expected_addr, o_wb_addr); end
            end
            
            // Complete transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  wb_addr_nonzero passed");
        end
    endtask
    
    // Test 5: wb_data_nonzero - Verify data is correctly presented
    task test_wb_data_nonzero;
        begin
            $display("  Testing wb_data_nonzero...");
            reset_dut();
            
            // Send address and data with non-zero data
            expected_addr = 26'h0000005;
            expected_data = 32'h0F0F0F0F;
            expected_sel = 4'hF;
            
            send_axi_addr(3'h5, 28'h0000005, 8'h0, 3'b010, 2'b01);
            send_axi_data(expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify data
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] data mismatch. Expected %h, got %h", 
                       expected_data, o_wb_data); end
            end
            
            // Verify byte selects
            if (o_wb_sel !== expected_sel) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] byte select mismatch. Expected %h, got %h", 
                       expected_sel, o_wb_sel); end
            end
            
            // Complete transaction
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  wb_data_nonzero passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        $display("Starting REQ_WB_TRANSACTION_START tests...");
        
        // Run all tests
        test_wb_start_condition();
        test_count++;
        
        test_wb_cyc_asserted();
        test_count++;
        
        test_wb_stb_asserted();
        test_count++;
        
        test_wb_addr_nonzero();
        test_count++;
        
        test_wb_data_nonzero();
        test_count++;
        
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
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
    
    // Internal tracking
    integer test_count;
    integer error_count;
    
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
            
            repeat (2) @(posedge i_axi_clk);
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
            i_axi_wlast = (awlen == 0);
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
    
    // Task to wait for Wishbone transaction end
    task wait_wb_end;
        begin
            while (o_wb_cyc) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_ack_received - Verify ack advances torso pointer
    task test_wb_ack_received;
        begin
            $display("  Test wb_ack_received");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd1, 28'h0001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify stb is asserted
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received: stb not asserted"); end
            end
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            // Verify cycle deasserted
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received: cycle not deasserted after ack"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp != 2'b00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received: unexpected response"); end
            end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_ack_received");
        end
    endtask
    
    // Test 2: wb_stall_active - Verify strobe held during stall
    task test_wb_stall_active;
        begin
            $display("  Test wb_stall_active");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd2, 28'h0002000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            
            // Check stb held for multiple cycles
            repeat (3) begin
                @(posedge i_axi_clk);
                if (!o_wb_stb) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active: stb deasserted during stall"); end
                end
            end
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active: cycle not deasserted"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_stall_active");
        end
    endtask
    
    // Test 3: wb_no_stall - Verify normal operation without stall
    task test_wb_no_stall;
        begin
            $display("  Test wb_no_stall");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd3, 28'h0003000, 8'd0, 3'b010, 2'b01, 32'hA5A5A5A5, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify no stall
            if (i_wb_stall) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall: unexpected stall"); end
            end
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall: cycle not deasserted"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_no_stall");
        end
    endtask
    
    // Test 4: wb_neck_advance - Verify neck advances when no stall and data available
    task test_wb_neck_advance;
        begin
            $display("  Test wb_neck_advance");
            
            reset_dut();
            
            // Send 2-beat burst
            send_axi_write(3'd4, 28'h0004000, 8'd1, 3'b010, 2'b01, 32'h11111111, 4'hF);
            
            // Wait for first Wishbone transaction
            wait_wb_start();
            
            // Apply ack for first beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check that stb remains asserted for second beat
            @(posedge i_axi_clk);
            if (!o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance: stb not asserted for second beat"); end
            end
            
            // Apply ack for second beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance: cycle not deasserted"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_neck_advance");
        end
    endtask
    
    // Test 5: wb_cycle_end - Verify cycle deasserted when neck catches torso
    task test_wb_cycle_end;
        begin
            $display("  Test wb_cycle_end");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd5, 28'h0005000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            // Verify cycle and strobe deasserted
            if (o_wb_cyc || o_wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end: cycle/strobe not deasserted"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_cycle_end");
        end
    endtask
    
    // Test 6: wb_ack_after_strobe - Verify ack after strobe deassertion
    task test_wb_ack_after_strobe;
        begin
            $display("  Test wb_ack_after_strobe");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'd6, 28'h0006000, 8'd0, 3'b010, 2'b01, 32'h87654321, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall first
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            @(posedge i_axi_clk);
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for cycle to end
            wait_wb_end();
            
            if (o_wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe: cycle not deasserted"); end
            end
            
            // Check response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_ack_after_strobe");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        $display("Starting REQ_WB_TRANSACTION_PROGRESS tests");
        
        test_wb_ack_received();
        test_count++;
        
        test_wb_stall_active();
        test_count++;
        
        test_wb_no_stall();
        test_count++;
        
        test_wb_neck_advance();
        test_count++;
        
        test_wb_cycle_end();
        test_count++;
        
        test_wb_ack_after_strobe();
        test_count++;
        
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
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
    
    // Task: wait for WB transaction and assert error
    task wb_err_during_stb;
        begin
            // Wait for WB cycle and strobe
            @(posedge i_axi_clk);
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Assert error
            i_wb_err = 1;
            @(posedge i_axi_clk);
            // Check that cyc and stb are deasserted
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_stb not deasserted after error"); end
            i_wb_err = 0;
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
            @(posedge i_axi_clk);
            // Check that cyc is deasserted
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] o_wb_cyc not deasserted after error during cycle"); end
            i_wb_err = 0;
        end
    endtask
    
    // Task: check error state active (no new WB transaction)
    task check_err_state_active;
        begin
            // Wait a few clocks
            repeat (3) @(posedge i_axi_clk);
            // Check that no new WB transaction starts
            if (o_wb_cyc !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New WB transaction started while in error state"); end
            if (o_wb_stb !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] WB strobe asserted while in error state"); end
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
            if (o_axi_bid !== expected_id) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch"); end
            if (o_axi_bresp !== 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected SLVERR response"); end
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            // Wait for bvalid to deassert
            @(posedge i_axi_clk);
            while (o_axi_bvalid) @(posedge i_axi_clk);
            // Check that error state is cleared (new transaction can start)
            // Send a new transaction and verify it starts
            send_aw(1, 32'h100, 0, 2'b010, 2'b01);
            send_w(32'hDEADBEEF, 4'hF, 1);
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
            if (o_axi_bresp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response after error state cleared"); end
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
        
        // Test 4: err_state_clear - already covered in check_err_response
        // Additional check: after error cleared, new transaction works
        test_num = 4;
        send_aw(5, 32'h500, 0, 2'b010, 2'b01);
        send_w(32'hCAFEBABE, 4'hF, 1);
        // Wait for WB transaction
        @(posedge i_axi_clk);
        while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        i_wb_ack = 0;
        // Wait for response
        @(posedge i_axi_clk);
        while (!o_axi_bvalid) @(posedge i_axi_clk);
        if (o_axi_bresp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Expected OKAY response for normal transaction"); end
        if (o_axi_bid !== 5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch for normal transaction"); end
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 0;
        
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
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
            i_axi_wlast = 1;
            i_axi_wvalid = 1;
            
            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
            
            // Complete Wishbone transaction
            @(posedge i_axi_clk);
            if (o_wb_cyc && o_wb_stb) begin
                i_wb_ack = 1;
                i_wb_err = wb_err_expected;
                @(posedge i_axi_clk);
                i_wb_ack = 0;
                i_wb_err = 0;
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid not asserted when expected"); end
                end
                if (o_axi_bid !== expected_id) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bid mismatch: expected %0d, got %0d", expected_id, o_axi_bid); end
                end
                if (o_axi_bresp !== expected_resp) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bresp mismatch: expected %0d, got %0d", expected_resp, o_axi_bresp); end
                end
            end else begin
                if (o_axi_bvalid) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid asserted when not expected"); end
                end
            end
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
            @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check bvalid deasserted
            @(posedge i_axi_clk);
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
            @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Don't accept, check still valid after multiple cycles
            repeat (3) @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Now accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check deasserted
            @(posedge i_axi_clk);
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
            @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
            @(posedge i_axi_clk);
            check_response(0, 2'b10, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
            @(posedge i_axi_clk);
            check_response(5, 2'b00, 1);
            
            // Accept
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
            @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Don't accept first response, send second transaction
            send_axi_write(1, 32'h0000_7000, 0, 2, 2'b01, 32'h5555_6666, 4'hF, 0);
            
            // Check first response still valid
            @(posedge i_axi_clk);
            check_response(0, 2'b00, 1);
            
            // Accept first response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check second response
            @(posedge i_axi_clk);
            check_response(1, 2'b00, 1);
            
            // Accept second response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Check no more responses
            @(posedge i_axi_clk);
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;
    // Parameters matching DUT
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO;
    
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
    
    // Task to wait for Wishbone transaction and respond
    task wb_respond;
        input wb_err_in;
        begin
            // Wait for Wishbone cycle
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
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
    
    // Test 1: aw_ready_when_space - AW ready when FIFO has space
    task test_aw_ready_when_space;
        begin
            $display("Testing aw_ready_when_space...");
            reset_dut();
            
            // Check AW ready after reset
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be asserted when FIFO has space"); end
            
            // Send one AW transaction
            send_aw(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01);
            
            // Check AW ready still asserted after one entry
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should remain asserted with space available"); end
            
            // Complete the transaction
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            wb_respond(0);
            
            // Wait for response
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be asserted when FIFO has space"); end
            
            // Send AW and W transactions
            send_aw(3'b010, 28'h0002000, 8'd0, 3'b010, 2'b01);
            send_w(32'hCAFEBABE, 4'hF, 1'b1);
            
            // Check W ready still asserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should remain asserted with space available"); end
            
            // Complete transaction
            wb_respond(0);
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 3: aw_fifo_full - AW ready deasserted when FIFO full
    task test_aw_fifo_full;
        reg [C_AXI_ADDR_WIDTH-1:0] addr;
        integer i;
        begin
            $display("Testing aw_fifo_full...");
            reset_dut();
            
            // Fill AW FIFO with single-beat transactions
            // Each transaction uses one AW entry
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                addr = 28'h0003000 + (i * 32'h4);
                send_aw(3'b011, addr, 8'd0, 3'b010, 2'b01);
            end
            
            // Now AW FIFO should be full
            @(negedge i_axi_clk);
            if (o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be deasserted when FIFO is full"); end
            
            // Try to send another AW - should not be accepted
            i_axi_awid = 3'b100;
            i_axi_awaddr = 28'h0004000;
            i_axi_awlen = 8'd0;
            i_axi_awsize = 3'b010;
            i_axi_awburst = 2'b01;
            i_axi_awvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW should not be accepted when FIFO is full"); end
            i_axi_awvalid = 0;
            
            // Drain one transaction to make space
            send_w(32'h11111111, 4'hF, 1'b1);
            wb_respond(0);
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // AW ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_awready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] AW ready should be reasserted after space becomes available"); end
            
            // Clean up remaining transactions
            for (i = 0; i < FIFO_DEPTH-1; i = i + 1) begin
                send_w(32'h22222222, 4'hF, 1'b1);
                wb_respond(0);
                @(posedge i_axi_clk);
                while (!o_axi_bvalid) @(posedge i_axi_clk);
                i_axi_bready = 1;
                @(posedge i_axi_clk);
                i_axi_bready = 0;
            end
        end
    endtask
    
    // Test 4: w_fifo_full - W ready deasserted when FIFO full
    task test_w_fifo_full;
        reg [C_AXI_ADDR_WIDTH-1:0] addr;
        integer i;
        begin
            $display("Testing w_fifo_full...");
            reset_dut();
            
            // Fill W FIFO with single-beat transactions
            // Each transaction uses one W entry
            for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
                addr = 28'h0005000 + (i * 32'h4);
                send_aw(3'b101, addr, 8'd0, 3'b010, 2'b01);
                send_w(32'h33333333 + i, 4'hF, 1'b1);
            end
            
            // Now W FIFO should be full
            @(negedge i_axi_clk);
            if (o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be deasserted when FIFO is full"); end
            
            // Try to send another W - should not be accepted
            i_axi_wdata = 32'h44444444;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1'b1;
            i_axi_wvalid = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W should not be accepted when FIFO is full"); end
            i_axi_wvalid = 0;
            
            // Drain one transaction to make space
            wb_respond(0);
            @(posedge i_axi_clk);
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // W ready should be reasserted
            @(negedge i_axi_clk);
            if (!o_axi_wready)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] W ready should be reasserted after space becomes available"); end
            
            // Clean up remaining transactions
            for (i = 0; i < FIFO_DEPTH-1; i = i + 1) begin
                wb_respond(0);
                @(posedge i_axi_clk);
                while (!o_axi_bvalid) @(posedge i_axi_clk);
                i_axi_bready = 1;
                @(posedge i_axi_clk);
                i_axi_bready = 0;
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_AXI_W_CHANNEL u_REQ_AXI_W_CHANNEL();
    tb_REQ_FIFO_FILLING u_REQ_FIFO_FILLING();
    tb_REQ_WB_TRANSACTION_START u_REQ_WB_TRANSACTION_START();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_FIFO_FILLING.__req_done && u_REQ_WB_TRANSACTION_START.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
