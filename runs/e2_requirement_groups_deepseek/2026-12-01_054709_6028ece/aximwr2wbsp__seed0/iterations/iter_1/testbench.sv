`timescale 1ns/1ps

module tb_aximwr2wbsp;

    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO;
    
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
    initial i_axi_clk = 0;
    always #5 i_axi_clk = ~i_axi_clk;
    
    // Timeout watchdog
    integer timeout_count;
    initial begin
        timeout_count = 0;
        forever begin
            @(posedge i_axi_clk);
            timeout_count = timeout_count + 1;
            if (timeout_count > 20000) begin
                $fatal(1, "FAIL: Testbench timeout");
            end
        end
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
    
    // Task to send AXI write address with timeout
    task send_aw;
        input [5:0] id;
        input [27:0] addr;
        input [7:0] len;
        input [1:0] burst;
        integer wait_count;
        begin
            @(posedge i_axi_clk);
            i_axi_awid = id;
            i_axi_awaddr = addr;
            i_axi_awlen = len;
            i_axi_awburst = burst;
            i_axi_awsize = 2;
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_awvalid = 1;
            
            wait_count = 0;
            while (!o_axi_awready) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: Timeout waiting for awready");
                end
            end
            @(posedge i_axi_clk);
            i_axi_awvalid = 0;
        end
    endtask
    
    // Task to send AXI write data with timeout
    task send_w;
        input [31:0] data;
        input [3:0] strb;
        input last;
        integer wait_count;
        begin
            @(posedge i_axi_clk);
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            
            wait_count = 0;
            while (!o_axi_wready) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL [REQ_AXI_W_CHANNEL]: Timeout waiting for wready");
                end
            end
            @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to wait for Wishbone transaction
    task wait_wb_transaction;
        integer wait_count;
        begin
            wait_count = 0;
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: Timeout waiting for Wishbone transaction");
                end
            end
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to complete Wishbone transaction
    task complete_wb;
        input error;
        begin
            @(posedge i_axi_clk);
            if (error) begin
                i_wb_err = 1;
            end else begin
                i_wb_ack = 1;
            end
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            i_wb_err = 0;
        end
    endtask
    
    // Task to wait for AXI response
    task wait_b_response;
        integer wait_count;
        begin
            wait_count = 0;
            while (!o_axi_bvalid) begin
                @(posedge i_axi_clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: Timeout waiting for AXI response");
                end
            end
            @(posedge i_axi_clk);
        end
    endtask
    
    // Task to accept AXI response
    task accept_b_response;
        begin
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
        end
    endtask
    
    // Test 1: Reset behavior [REQ_RESET]
    task test_reset;
        begin
            $display("Testing reset behavior [REQ_RESET]");
            reset_dut();
            
            // Check reset values
            if (o_wb_cyc !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_wb_cyc not cleared after reset");
            if (o_wb_stb !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_wb_stb not cleared after reset");
            if (o_axi_awready !== 1)
                $fatal(1, "FAIL [REQ_RESET]: o_axi_awready not asserted after reset");
            if (o_axi_wready !== 1)
                $fatal(1, "FAIL [REQ_RESET]: o_axi_wready not asserted after reset");
            if (o_axi_bvalid !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_axi_bvalid not cleared after reset");
            
            // Test reset during operation
            send_aw(6'h01, 28'h100, 8'd1, 2'b01);
            send_w(32'hDEADBEEF, 4'hF, 1'b1);
            wait_wb_transaction();
            
            // Assert reset during transaction
            i_axi_reset_n = 0;
            @(posedge i_axi_clk);
            #1;
            if (o_wb_cyc !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_wb_cyc not cleared during reset");
            if (o_wb_stb !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_wb_stb not cleared during reset");
            if (o_axi_bvalid !== 0)
                $fatal(1, "FAIL [REQ_RESET]: o_axi_bvalid not cleared during reset");
            
            reset_dut();
            $display("Reset test passed");
        end
    endtask
    
    // Test 2: AXI AW channel [REQ_AXI_AW_CHANNEL]
    task test_aw_channel;
        integer i;
        begin
            $display("Testing AXI AW channel [REQ_AXI_AW_CHANNEL]");
            reset_dut();
            
            // Test AW handshake with non-zero burst length
            send_aw(6'h02, 28'h200, 8'd2, 2'b01);
            
            // Test AW with zero burst length
            send_aw(6'h03, 28'h300, 8'd0, 2'b01);
            
            // Test AW backpressure (fill FIFO with FIFO_DEPTH-1 entries)
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                send_aw(6'h04, 28'h400 + i*4, 8'd0, 2'b01);
            end
            
            // Check backpressure
            @(posedge i_axi_clk);
            i_axi_awvalid = 1;
            i_axi_awid = 6'h05;
            i_axi_awaddr = 28'h500;
            i_axi_awlen = 8'd0;
            i_axi_awburst = 2'b01;
            @(posedge i_axi_clk);
            if (o_axi_awready !== 0)
                $fatal(1, "FAIL [REQ_AXI_AW_CHANNEL]: awready should be deasserted when FIFO full");
            i_axi_awvalid = 0;
            
            // Drain FIFO by completing transactions
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                wait_wb_transaction();
                complete_wb(0);
                wait_b_response();
                accept_b_response();
            end
            
            $display("AW channel test passed");
        end
    endtask
    
    // Test 3: AXI W channel [REQ_AXI_W_CHANNEL]
    task test_w_channel;
        integer i;
        begin
            $display("Testing AXI W channel [REQ_AXI_W_CHANNEL]");
            reset_dut();
            
            // Test W handshake with non-zero data
            send_aw(6'h01, 28'h100, 8'd1, 2'b01);
            send_w(32'h12345678, 4'hF, 1'b1);
            
            // Test W with zero data
            send_aw(6'h02, 28'h200, 8'd1, 2'b01);
            send_w(32'h00000000, 4'h0, 1'b1);
            
            // Test W backpressure (fill FIFO with FIFO_DEPTH-1 entries)
            send_aw(6'h03, 28'h300, 8'(FIFO_DEPTH-2), 2'b01);
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                send_w(32'hA0000000 + i, 4'hF, (i == FIFO_DEPTH-2));
            end
            
            // Check backpressure
            @(posedge i_axi_clk);
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hBEEF;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready !== 0)
                $fatal(1, "FAIL [REQ_AXI_W_CHANNEL]: wready should be deasserted when FIFO full");
            i_axi_wvalid = 0;
            
            // Drain FIFO
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                wait_wb_transaction();
                complete_wb(0);
                wait_b_response();
                accept_b_response();
            end
            
            $display("W channel test passed");
        end
    endtask
    
    // Test 4: FIFO filling [REQ_FIFO_FILLING]
    task test_fifo_filling;
        integer i;
        reg [27:0] expected_addr;
        reg [31:0] expected_data;
        begin
            $display("Testing FIFO filling [REQ_FIFO_FILLING]");
            reset_dut();
            
            // Test burst with multiple beats
            send_aw(6'h01, 28'h100, 8'd3, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 0);
            send_w(32'h33333333, 4'hF, 1);
            
            // Verify all beats captured
            for (i = 0; i < 3; i++) begin
                wait_wb_transaction();
                expected_addr = 28'h100 + i*4;
                expected_data = 32'h11111111 + i*32'h11111111;
                if (o_wb_addr !== expected_addr)
                    $fatal(1, "FAIL [REQ_FIFO_FILLING]: Incorrect address increment");
                if (o_wb_data !== expected_data)
                    $fatal(1, "FAIL [REQ_FIFO_FILLING]: Incorrect data");
                complete_wb(0);
            end
            
            wait_b_response();
            accept_b_response();
            
            $display("FIFO filling test passed");
        end
    endtask
    
    // Test 5: Wishbone transaction start [REQ_WB_TRANSACTION_START]
    task test_wb_start;
        begin
            $display("Testing Wishbone transaction start [REQ_WB_TRANSACTION_START]");
            reset_dut();
            
            // Send transaction
            send_aw(6'h01, 28'h100, 8'd1, 2'b01);
            send_w(32'hCAFEBABE, 4'hF, 1);
            
            // Wait for WB transaction
            wait_wb_transaction();
            
            // Check WB signals
            if (o_wb_cyc !== 1)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: o_wb_cyc not asserted");
            if (o_wb_stb !== 1)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: o_wb_stb not asserted");
            if (o_wb_addr !== 28'h100)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: Incorrect WB address");
            if (o_wb_data !== 32'hCAFEBABE)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: Incorrect WB data");
            if (o_wb_sel !== 4'hF)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_START]: Incorrect WB byte selects");
            
            complete_wb(0);
            wait_b_response();
            accept_b_response();
            
            $display("Wishbone start test passed");
        end
    endtask
    
    // Test 6: Wishbone transaction progress [REQ_WB_TRANSACTION_PROGRESS]
    task test_wb_progress;
        begin
            $display("Testing Wishbone transaction progress [REQ_WB_TRANSACTION_PROGRESS]");
            reset_dut();
            
            // Test stall behavior
            send_aw(6'h01, 28'h100, 8'd1, 2'b01);
            send_w(32'h11111111, 4'hF, 1);
            
            wait_wb_transaction();
            
            // Assert stall
            i_wb_stall = 1;
            @(posedge i_axi_clk);
            if (o_wb_stb !== 1)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: STB deasserted during stall");
            i_wb_stall = 0;
            
            // Complete transaction
            complete_wb(0);
            
            // Check cycle deassertion
            @(posedge i_axi_clk);
            if (o_wb_cyc !== 0)
                $fatal(1, "FAIL [REQ_WB_TRANSACTION_PROGRESS]: CYC not deasserted after transaction");
            
            wait_b_response();
            accept_b_response();
            
            $display("Wishbone progress test passed");
        end
    endtask
    
    // Test 7: Wishbone error handling [REQ_WB_ERROR_HANDLING]
    task test_wb_error;
        begin
            $display("Testing Wishbone error handling [REQ_WB_ERROR_HANDLING]");
            reset_dut();
            
            // Test error during transaction
            send_aw(6'h01, 28'h100, 8'd1, 2'b01);
            send_w(32'h11111111, 4'hF, 1);
            
            wait_wb_transaction();
            complete_wb(1);
            
            // Check error response
            wait_b_response();
            if (o_axi_bresp !== 2'b10)
                $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: Expected error response");
            if (o_axi_bid !== 6'h01)
                $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: Incorrect response ID");
            
            accept_b_response();
            
            // Verify no new transaction starts while in error state
            @(posedge i_axi_clk);
            if (o_wb_cyc !== 0)
                $fatal(1, "FAIL [REQ_WB_ERROR_HANDLING]: New transaction started in error state");
            
            $display("Wishbone error test passed");
        end
    endtask
    
    // Test 8: AXI B channel [REQ_AXI_B_CHANNEL]
    task test_b_channel;
        begin
            $display("Testing AXI B channel [REQ_AXI_B_CHANNEL]");
            reset_dut();
            
            // Test successful response
            send_aw(6'h02, 28'h200, 8'd1, 2'b01);
            send_w(32'h22222222, 4'hF, 1);
            wait_wb_transaction();
            complete_wb(0);
            
            wait_b_response();
            if (o_axi_bresp !== 2'b00)
                $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: Expected success response");
            if (o_axi_bid !== 6'h02)
                $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: Incorrect response ID");
            
            // Test backpressure on B channel
            i_axi_bready = 0;
            @(posedge i_axi_clk);
            if (o_axi_bvalid !== 1)
                $fatal(1, "FAIL [REQ_AXI_B_CHANNEL]: bvalid not held during backpressure");
            
            accept_b_response();
            
            $display("B channel test passed");
        end
    endtask
    
    // Test 9: FIFO full backpressure [REQ_FIFO_FULL_BACKPRESSURE]
    task test_fifo_backpressure;
        integer i;
        begin
            $display("Testing FIFO full backpressure [REQ_FIFO_FULL_BACKPRESSURE]");
            reset_dut();
            
            // Fill address FIFO with FIFO_DEPTH-1 entries
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                send_aw(6'h01, 28'h100 + i*4, 8'd0, 2'b01);
            end
            
            // Check awready deasserted
            @(posedge i_axi_clk);
            i_axi_awvalid = 1;
            i_axi_awid = 6'h02;
            i_axi_awaddr = 28'h200;
            i_axi_awlen = 8'd0;
            i_axi_awburst = 2'b01;
            @(posedge i_axi_clk);
            if (o_axi_awready !== 0)
                $fatal(1, "FAIL [REQ_FIFO_FULL_BACKPRESSURE]: awready not deasserted when FIFO full");
            i_axi_awvalid = 0;
            
            // Drain address FIFO
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                wait_wb_transaction();
                complete_wb(0);
                wait_b_response();
                accept_b_response();
            end
            
            // Fill data FIFO with FIFO_DEPTH-1 entries
            send_aw(6'h03, 28'h300, 8'(FIFO_DEPTH-2), 2'b01);
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                send_w(32'h30000000 + i, 4'hF, (i == FIFO_DEPTH-2));
            end
            
            // Check wready deasserted
            @(posedge i_axi_clk);
            i_axi_wvalid = 1;
            i_axi_wdata = 32'hDEAD;
            i_axi_wstrb = 4'hF;
            i_axi_wlast = 1;
            @(posedge i_axi_clk);
            if (o_axi_wready !== 0)
                $fatal(1, "FAIL [REQ_FIFO_FULL_BACKPRESSURE]: wready not deasserted when FIFO full");
            i_axi_wvalid = 0;
            
            // Drain data FIFO
            for (i = 0; i < FIFO_DEPTH-1; i++) begin
                wait_wb_transaction();
                complete_wb(0);
                wait_b_response();
                accept_b_response();
            end
            
            $display("FIFO backpressure test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting testbench...");
        
        test_reset();
        test_aw_channel();
        test_w_channel();
        test_fifo_filling();
        test_wb_start();
        test_wb_progress();
        test_wb_error();
        test_b_channel();
        test_fifo_backpressure();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
