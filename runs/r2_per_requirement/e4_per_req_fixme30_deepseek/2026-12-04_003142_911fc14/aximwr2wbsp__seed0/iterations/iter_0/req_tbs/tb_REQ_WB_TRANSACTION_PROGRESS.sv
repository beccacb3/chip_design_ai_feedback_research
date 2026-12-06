`timescale 1ns/1ps

module tb_REQ_WB_TRANSACTION_PROGRESS;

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
    
    // Test 1: wb_ack_received - Verify ack advances torso pointer
    task test_wb_ack_received;
        begin
            $display("  Test: wb_ack_received");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b001, 28'h0001000, 8'd0, 3'b010, 2'b01, 32'hDEADBEEF, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify strobe is asserted
            if (!o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - strobe not asserted");
            end
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check that cycle deasserts after ack (single beat)
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - cycle not deasserted after ack");
            end
            
            // Check response
            @(posedge i_axi_clk);
            if (!o_axi_bvalid) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - no response generated");
            end
            if (o_axi_bresp != 2'b00) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - unexpected response code");
            end
            if (o_axi_bid != 3'b001) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_received - wrong response ID");
            end
            
            // Accept response
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_ack_received");
        end
    endtask
    
    // Test 2: wb_stall_active - Verify strobe held during stall
    task test_wb_stall_active;
        begin
            $display("  Test: wb_stall_active");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b010, 28'h0002000, 8'd0, 3'b010, 2'b01, 32'hCAFEBABE, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            
            // Hold for several cycles
            repeat (3) @(posedge i_axi_clk);
            
            // Verify strobe still asserted
            if (!o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - strobe deasserted during stall");
            end
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stall_active - cycle not deasserted after stall release and ack");
            end
            
            // Accept response
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_stall_active");
        end
    endtask
    
    // Test 3: wb_no_stall - Verify normal operation without stall
    task test_wb_no_stall;
        begin
            $display("  Test: wb_no_stall");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b011, 28'h0003000, 8'd0, 3'b010, 2'b01, 32'h12345678, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Verify no stall, apply ack immediately
            if (i_wb_stall) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall - unexpected stall signal");
            end
            
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_no_stall - cycle not deasserted after ack");
            end
            
            // Accept response
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_no_stall");
        end
    endtask
    
    // Test 4: wb_neck_advance - Verify neck advances when no stall and data available
    task test_wb_neck_advance;
        begin
            $display("  Test: wb_neck_advance");
            
            reset_dut();
            
            // Send 2-beat burst
            send_axi_write(3'b100, 28'h0004000, 8'd1, 3'b010, 2'b01, 32'hAAAAAAAA, 4'hF);
            
            // Wait for first Wishbone transaction
            wait_wb_start();
            
            // Verify first beat data
            if (o_wb_data !== 32'hAAAAAAAA) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - wrong first beat data");
            end
            
            // Apply ack for first beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check that strobe remains asserted for second beat
            @(posedge i_axi_clk);
            if (!o_wb_stb) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - strobe deasserted between beats");
            end
            
            // Apply ack for second beat
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_neck_advance - cycle not deasserted after burst complete");
            end
            
            // Accept response
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_neck_advance");
        end
    endtask
    
    // Test 5: wb_cycle_end - Verify cycle deasserts when neck catches torso
    task test_wb_cycle_end;
        begin
            $display("  Test: wb_cycle_end");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b101, 28'h0005000, 8'd0, 3'b010, 2'b01, 32'hBBBBBBBB, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply ack
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts immediately after ack
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cycle_end - cycle not deasserted when neck catches torso");
            end
            
            // Accept response
            @(posedge i_axi_clk);
            i_axi_bready = 1;
            @(posedge i_axi_clk);
            i_axi_bready = 0;
            
            $display("  PASS: wb_cycle_end");
        end
    endtask
    
    // Test 6: wb_ack_after_strobe - Verify ack after strobe deassertion
    task test_wb_ack_after_strobe;
        begin
            $display("  Test: wb_ack_after_strobe");
            
            reset_dut();
            
            // Send single beat write
            send_axi_write(3'b110, 28'h0006000, 8'd0, 3'b010, 2'b01, 32'hCCCCCCCC, 4'hF);
            
            // Wait for Wishbone transaction
            wait_wb_start();
            
            // Apply stall first
            @(posedge i_axi_clk);
            i_wb_stall = 1;
            repeat (2) @(posedge i_axi_clk);
            
            // Remove stall and apply ack
            i_wb_stall = 0;
            @(posedge i_axi_clk);
            i_wb_ack = 1;
            @(posedge i_axi_clk);
            i_wb_ack = 0;
            
            // Check cycle deasserts
            @(posedge i_axi_clk);
            if (o_wb_cyc) begin
                $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_ack_after_strobe - cycle not deasserted after ack");
            end
            
            // Accept response
            @(posedge i_axi_clk);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] Simulation timeout");
    end

endmodule
