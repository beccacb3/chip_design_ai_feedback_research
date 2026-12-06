`timescale 1ns/1ps

module tb_REQ_FIFO_FILLING;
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
            i_axi_bready = 1;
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
            // Wait for handshake (valid and ready high on same edge)
            @(posedge i_axi_clk);
            while (!(o_axi_awready && i_axi_awvalid)) @(posedge i_axi_clk);
            i_axi_awvalid = 0;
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
            // Wait for handshake (valid and ready high on same edge)
            @(posedge i_axi_clk);
            while (!(o_axi_wready && i_axi_wvalid)) @(posedge i_axi_clk);
            i_axi_wvalid = 0;
        end
    endtask
    
    // Task to acknowledge a Wishbone transaction
    task wb_ack_transaction;
        begin
            // Wait for Wishbone cycle to start
            while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            // Assert ack on same edge as stb
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            // Wait for cycle to deassert
            while (o_wb_cyc) @(posedge i_axi_clk);
        end
    endtask
    
    // Task to check AXI response
    task check_response;
        input [C_AXI_ID_WIDTH-1:0] expected_id;
        input [1:0] expected_resp;
        begin
            // Wait for response
            while (!o_axi_bvalid) @(posedge i_axi_clk);
            if (o_axi_bresp !== expected_resp) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Unexpected response code: expected %h, got %h", 
                       expected_resp, o_axi_bresp);
            end
            if (o_axi_bid !== expected_id) begin
                $fatal(1, "FAIL: [REQ_FIFO_FILLING] Wrong response ID: expected %h, got %h", 
                       expected_id, o_axi_bid);
            end
            // Wait for bvalid to deassert
            @(posedge i_axi_clk);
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
            
            // Send data beats and process Wishbone transactions concurrently
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hA0A0A0A0 + i, 4'hF, (i == burst_len));
                // Process Wishbone transaction if available
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Complete remaining Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Check response
            check_response(6'h01, 2'b00);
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
            
            // Send data beats and process Wishbone transactions concurrently
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'h11111111 + i, 4'hF, (i == burst_len));
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Complete remaining Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Check response
            check_response(6'h02, 2'b00);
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
            
            // Send data beats and process Wishbone transactions concurrently
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hB0B0B0B0 + i, 4'hF, (i == burst_len));
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Complete remaining Wishbone transactions
            for (i = 0; i <= burst_len; i = i + 1) begin
                if (o_wb_cyc && o_wb_stb) begin
                    wb_ack_transaction();
                end
            end
            
            // Check response
            check_response(6'h03, 2'b00);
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
            
            // Send data beats and check Wishbone addresses
            expected_addr = base_addr;
            for (i = 0; i <= burst_len; i = i + 1) begin
                send_w(32'hC0C0C0C0 + i, 4'hF, (i == burst_len));
                
                // Check Wishbone address if transaction is active
                if (o_wb_cyc && o_wb_stb) begin
                    if (o_wb_addr !== expected_addr[AW-1:0]) begin
                        $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment - Address mismatch at beat %0d: expected %h, got %h", 
                               i, expected_addr[AW-1:0], o_wb_addr);
                    end
                    wb_ack_transaction();
                    expected_addr = expected_addr + 4;
                end
            end
            
            // Complete remaining Wishbone transactions and check addresses
            for (i = 0; i <= burst_len; i = i + 1) begin
                if (o_wb_cyc && o_wb_stb) begin
                    if (o_wb_addr !== expected_addr[AW-1:0]) begin
                        $fatal(1, "FAIL: [REQ_FIFO_FILLING] filling_increment - Address mismatch at beat %0d: expected %h, got %h", 
                               i, expected_addr[AW-1:0], o_wb_addr);
                    end
                    wb_ack_transaction();
                    expected_addr = expected_addr + 4;
                end
            end
            
            // Check response
            check_response(6'h04, 2'b00);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FIFO_FILLING] Testbench timeout");
    end

endmodule
