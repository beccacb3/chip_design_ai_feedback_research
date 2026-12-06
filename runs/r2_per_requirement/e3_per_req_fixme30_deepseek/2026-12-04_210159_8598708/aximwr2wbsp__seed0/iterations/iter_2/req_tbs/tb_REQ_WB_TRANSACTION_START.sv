`timescale 1ns/1ps

module tb_REQ_WB_TRANSACTION_START;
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
    task send_axi_address;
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
            
            // Wait for address handshake
            while (!o_axi_awready) @(posedge i_axi_clk);
            
            // Deassert address valid after handshake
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
            
            // Wait for data handshake
            while (!o_axi_wready) @(posedge i_axi_clk);
            
            // Deassert data valid after handshake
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
    
    // Task to complete Wishbone transaction and get AXI response
    task complete_transaction;
        begin
            // Assert Wishbone acknowledge
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Wait for AXI response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            // Wait for response to complete
            repeat (2) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to send complete AXI transaction (address + data)
    task send_axi_transaction;
        input [C_AXI_ID_WIDTH-1:0] id;
        input [C_AXI_ADDR_WIDTH-1:0] addr;
        input [7:0] len;
        input [2:0] size;
        input [1:0] burst;
        input [C_AXI_DATA_WIDTH-1:0] data;
        input [C_AXI_DATA_WIDTH/8-1:0] strb;
        input last;
        begin
            // Send address first
            send_axi_address(id, addr, len, size, burst);
            
            // Send data
            send_axi_data(data, strb, last);
            
            // Wait additional cycles for DUT to process FIFO entries
            repeat (3) @(posedge i_axi_clk);
        end
    endtask
    
    // Test 1: wb_start_condition - Verify transaction starts when both FIFOs have entries
    task test_wb_start_condition;
        begin
            $display("  Testing wb_start_condition...");
            reset_dut();
            
            // Send address and data together
            expected_addr = 26'h0000001;  // Non-zero address
            expected_data = 32'hDEADBEEF; // Non-zero data
            expected_sel = 4'hF;          // All byte lanes
            
            send_axi_transaction(3'h1, 28'h0000001, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for Wishbone transaction to start
            wait_for_wb_transaction();
            
            // Check cyc and stb are asserted
            if (!o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not asserted when FIFOs have entries");
            end
            if (!o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not asserted when FIFOs have entries");
            end
            
            // Complete the transaction
            complete_transaction();
            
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
            
            send_axi_transaction(3'h2, 28'h0000002, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify cyc is high
            if (o_wb_cyc !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] cyc not high during active transaction");
            end
            
            // Complete transaction
            complete_transaction();
            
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
            
            send_axi_transaction(3'h3, 28'h0000003, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify stb is high
            if (o_wb_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] stb not high during active transaction");
            end
            
            // Complete transaction
            complete_transaction();
            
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
            
            send_axi_transaction(3'h4, 28'h0000ABC0, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify address
            if (o_wb_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] address mismatch. Expected %h, got %h", 
                       expected_addr, o_wb_addr);
            end
            
            // Complete transaction
            complete_transaction();
            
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
            
            send_axi_transaction(3'h5, 28'h0000005, 8'h0, 3'b010, 2'b01,
                                expected_data, expected_sel, 1'b1);
            
            // Wait for transaction
            wait_for_wb_transaction();
            
            // Verify data
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] data mismatch. Expected %h, got %h", 
                       expected_data, o_wb_data);
            end
            
            // Verify byte selects
            if (o_wb_sel !== expected_sel) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] byte select mismatch. Expected %h, got %h", 
                       expected_sel, o_wb_sel);
            end
            
            // Complete transaction
            complete_transaction();
            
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Test timeout");
    end
    
endmodule
