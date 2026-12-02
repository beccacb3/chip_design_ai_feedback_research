module tb_aximwr2wbsp;
    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;
    localparam FIFO_DEPTH = 1 << LGFIFO;
    
    // DUT signals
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
    
    // Test control
    integer test_count = 0;
    
    // Task: Reset DUT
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
            @(posedge i_axi_clk);
            #1;
            i_axi_reset_n = 1;
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Wait for clock edge
    task wait_clk();
        begin
            @(posedge i_axi_clk);
            #1;
        end
    endtask
    
    // Task: Wait for Wishbone cycle with timeout
    task wait_wb_cycle(output logic found);
        integer timeout;
        begin
            found = 0;
            timeout = 0;
            while (!o_wb_cyc && timeout < 20) begin
                wait_clk();
                timeout = timeout + 1;
            end
            if (o_wb_cyc) found = 1;
        end
    endtask
    
    // Task: Send AXI write address
    task send_aw(input [C_AXI_ID_WIDTH-1:0] id, 
                 input [C_AXI_ADDR_WIDTH-1:0] addr,
                 input [7:0] len,
                 input [1:0] burst);
        begin
            i_axi_awid = id;
            i_axi_awaddr = addr;
            i_axi_awlen = len;
            i_axi_awburst = burst;
            i_axi_awsize = 2; // 4 bytes
            i_axi_awlock = 0;
            i_axi_awcache = 0;
            i_axi_awprot = 0;
            i_axi_awqos = 0;
            i_axi_awvalid = 1;
            wait_clk();
            while (!o_axi_awready) begin
                wait_clk();
            end
            i_axi_awvalid = 0;
            wait_clk();
        end
    endtask
    
    // Task: Send AXI write data
    task send_w(input [C_AXI_DATA_WIDTH-1:0] data,
                input [C_AXI_DATA_WIDTH/8-1:0] strb,
                input last);
        begin
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = last;
            i_axi_wvalid = 1;
            wait_clk();
            while (!o_axi_wready) begin
                wait_clk();
            end
            i_axi_wvalid = 0;
            wait_clk();
        end
    endtask
    
    // Task: Complete Wishbone transaction
    task wb_complete(input logic ack, input logic stall, input logic err);
        begin
            i_wb_ack = ack;
            i_wb_stall = stall;
            i_wb_err = err;
            wait_clk();
            i_wb_ack = 0;
            i_wb_stall = 0;
            i_wb_err = 0;
        end
    endtask
    
    // Task: Check reset state
    task check_reset_state();
        begin
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_RESET] FAIL: cyc not cleared after reset");
            if (o_wb_stb !== 0) $fatal(1, "[REQ_RESET] FAIL: stb not cleared after reset");
            if (o_axi_bvalid !== 0) $fatal(1, "[REQ_RESET] FAIL: bvalid not cleared after reset");
            if (o_axi_awready !== 1) $fatal(1, "[REQ_RESET] FAIL: awready not asserted after reset (FIFO empty)");
            if (o_axi_wready !== 1) $fatal(1, "[REQ_RESET] FAIL: wready not asserted after reset (FIFO empty)");
        end
    endtask
    
    // Test 1: Reset behavior
    task test_reset();
        begin
            $display("Test: Reset behavior");
            reset_dut();
            check_reset_state();
            test_count++;
        end
    endtask
    
    // Test 2: AXI AW channel basic handshake
    task test_aw_handshake();
        begin
            $display("Test: AW channel handshake");
            reset_dut();
            send_aw(3, 32'h1000, 8'd1, 2'b01); // INCR burst, len=1
            if (o_axi_awready !== 1) $fatal(1, "[REQ_AXI_AW_CHANNEL] FAIL: awready should be 1 after handshake (FIFO not full)");
            test_count++;
        end
    endtask
    
    // Test 3: AXI W channel basic handshake
    task test_w_handshake();
        begin
            $display("Test: W channel handshake");
            reset_dut();
            send_aw(1, 32'h2000, 8'd1, 2'b01);
            send_w(32'hDEADBEEF, 4'hF, 1);
            if (o_axi_wready !== 1) $fatal(1, "[REQ_AXI_W_CHANNEL] FAIL: wready should be 1 after handshake (FIFO not full)");
            test_count++;
        end
    endtask
    
    // Test 4: Burst length zero
    task test_burst_len_zero();
        begin
            $display("Test: Burst length zero");
            reset_dut();
            send_aw(2, 32'h3000, 8'd0, 2'b01);
            send_w(32'h12345678, 4'hF, 1);
            test_count++;
        end
    endtask
    
    // Test 5: Burst length non-zero
    task test_burst_len_nonzero();
        begin
            $display("Test: Burst length non-zero");
            reset_dut();
            send_aw(4, 32'h4000, 8'd2, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 1);
            test_count++;
        end
    endtask
    
    // Test 6: Wishbone transaction start
    task test_wb_start();
        logic wb_found;
        begin
            $display("Test: Wishbone transaction start");
            reset_dut();
            send_aw(5, 32'h5000, 8'd1, 2'b01);
            send_w(32'h33333333, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: stb not asserted");
            if (o_wb_addr !== 26'h5000) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: addr mismatch");
            if (o_wb_data !== 32'h33333333) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: data mismatch");
            if (o_wb_sel !== 4'hF) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: sel mismatch");
            test_count++;
        end
    endtask
    
    // Test 7: Wishbone transaction with ack
    task test_wb_ack();
        logic wb_found;
        begin
            $display("Test: Wishbone transaction with ack");
            reset_dut();
            send_aw(6, 32'h6000, 8'd1, 2'b01);
            send_w(32'h44444444, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(1, 0, 0); // ack
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: cyc not deasserted after ack");
            if (o_wb_stb !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb not deasserted after ack");
            test_count++;
        end
    endtask
    
    // Test 8: Wishbone stall
    task test_wb_stall();
        logic wb_found;
        begin
            $display("Test: Wishbone stall");
            reset_dut();
            send_aw(7, 32'h7000, 8'd1, 2'b01);
            send_w(32'h55555555, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(0, 1, 0); // stall
            if (o_wb_stb !== 1) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: stb not held during stall");
            wb_complete(1, 0, 0); // ack
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: cyc not deasserted after stall then ack");
            test_count++;
        end
    endtask
    
    // Test 9: Wishbone error handling
    task test_wb_error();
        logic wb_found;
        begin
            $display("Test: Wishbone error");
            reset_dut();
            send_aw(8, 32'h8000, 8'd1, 2'b01);
            send_w(32'h66666666, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(0, 0, 1); // error
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: cyc not deasserted after error");
            if (o_wb_stb !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: stb not deasserted after error");
            // Check error response
            wait_clk();
            if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted after error");
            if (o_axi_bresp !== 2'b10) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not error");
            if (o_axi_bid !== 8) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bid mismatch");
            test_count++;
        end
    endtask
    
    // Test 10: AXI B channel handshake
    task test_b_handshake();
        logic wb_found;
        begin
            $display("Test: B channel handshake");
            reset_dut();
            send_aw(9, 32'h9000, 8'd1, 2'b01);
            send_w(32'h77777777, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(1, 0, 0); // ack
            wait_clk();
            if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
            if (o_axi_bresp !== 2'b00) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not OKAY");
            if (o_axi_bid !== 9) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bid mismatch");
            i_axi_bready = 1;
            wait_clk();
            i_axi_bready = 0;
            if (o_axi_bvalid !== 0) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not deasserted after bready");
            test_count++;
        end
    endtask
    
    // Test 11: FIFO backpressure
    task test_fifo_backpressure();
        begin
            $display("Test: FIFO backpressure");
            reset_dut();
            // Fill FIFO with multiple transactions
            for (int i = 0; i < FIFO_DEPTH; i++) begin
                send_aw(i, 32'hA000 + (i*4), 8'd1, 2'b01);
                send_w(32'h88888888 + i, 4'hF, 1);
            end
            // Check that awready and wready are deasserted when full
            if (o_axi_awready !== 0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready not deasserted when full");
            if (o_axi_wready !== 0) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready not deasserted when full");
            test_count++;
        end
    endtask
    
    // Test 12: Multiple transactions with increment
    task test_multiple_incr();
        logic wb_found;
        begin
            $display("Test: Multiple transactions with increment");
            reset_dut();
            // Send burst of 3
            send_aw(10, 32'hB000, 8'd2, 2'b01);
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 0);
            send_w(32'h33333333, 4'hF, 1);
            // Complete all WB transactions
            for (int i = 0; i < 3; i++) begin
                wait_wb_cycle(wb_found);
                if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
                wb_complete(1, 0, 0);
            end
            // Check responses
            for (int i = 0; i < 3; i++) begin
                wait_clk();
                if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
                if (o_axi_bresp !== 2'b00) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bresp not OKAY");
                i_axi_bready = 1;
                wait_clk();
                i_axi_bready = 0;
            end
            test_count++;
        end
    endtask
    
    // Test 13: Error state prevents new transactions
    task test_error_state();
        logic wb_found;
        begin
            $display("Test: Error state prevents new transactions");
            reset_dut();
            send_aw(11, 32'hC000, 8'd1, 2'b01);
            send_w(32'h99999999, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(0, 0, 1); // error
            wait_clk();
            // Try to start new transaction
            send_aw(12, 32'hD000, 8'd1, 2'b01);
            send_w(32'hAAAAAAAA, 4'hF, 1);
            wait_clk();
            wait_clk();
            // Should not start new WB transaction while error state is active
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_ERROR_HANDLING] FAIL: new transaction started during error state");
            test_count++;
        end
    endtask
    
    // Test 14: Address increment for burst
    task test_addr_increment();
        logic wb_found;
        begin
            $display("Test: Address increment for burst");
            reset_dut();
            send_aw(13, 32'hE000, 8'd2, 2'b01); // INCR burst of 3
            send_w(32'h11111111, 4'hF, 0);
            send_w(32'h22222222, 4'hF, 0);
            send_w(32'h33333333, 4'hF, 1);
            // Check first WB transaction
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_addr !== 26'hE000) $fatal(1, "[REQ_FIFO_FILLING] FAIL: first address incorrect");
            wb_complete(1, 0, 0);
            // Check second WB transaction
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_addr !== 26'hE004) $fatal(1, "[REQ_FIFO_FILLING] FAIL: second address incorrect");
            wb_complete(1, 0, 0);
            // Check third WB transaction
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_addr !== 26'hE008) $fatal(1, "[REQ_FIFO_FILLING] FAIL: third address incorrect");
            wb_complete(1, 0, 0);
            test_count++;
        end
    endtask
    
    // Test 15: Non-zero ID propagation
    task test_id_nonzero();
        logic wb_found;
        begin
            $display("Test: Non-zero ID propagation");
            reset_dut();
            send_aw(63, 32'hF000, 8'd1, 2'b01); // Max ID
            send_w(32'hBBBBBBBB, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(1, 0, 0);
            wait_clk();
            if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
            if (o_axi_bid !== 63) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bid mismatch for max ID");
            test_count++;
        end
    endtask
    
    // Test 16: Data and strobe propagation
    task test_data_strobe();
        logic wb_found;
        begin
            $display("Test: Data and strobe propagation");
            reset_dut();
            send_aw(14, 32'h10000, 8'd1, 2'b01);
            send_w(32'hCAFEBABE, 4'hA, 1); // Only upper bytes
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            if (o_wb_data !== 32'hCAFEBABE) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: data mismatch");
            if (o_wb_sel !== 4'hA) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: sel mismatch");
            test_count++;
        end
    endtask
    
    // Test 17: Back-to-back transactions
    task test_back_to_back();
        logic wb_found;
        begin
            $display("Test: Back-to-back transactions");
            reset_dut();
            // Send two transactions back-to-back
            send_aw(15, 32'h11000, 8'd1, 2'b01);
            send_w(32'h11111111, 4'hF, 1);
            send_aw(16, 32'h12000, 8'd1, 2'b01);
            send_w(32'h22222222, 4'hF, 1);
            // Complete both
            for (int i = 0; i < 2; i++) begin
                wait_wb_cycle(wb_found);
                if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
                wb_complete(1, 0, 0);
            end
            // Check both responses
            for (int i = 0; i < 2; i++) begin
                wait_clk();
                if (o_axi_bvalid !== 1) $fatal(1, "[REQ_AXI_B_CHANNEL] FAIL: bvalid not asserted");
                i_axi_bready = 1;
                wait_clk();
                i_axi_bready = 0;
            end
            test_count++;
        end
    endtask
    
    // Test 18: FIFO not full allows acceptance
    task test_fifo_not_full();
        begin
            $display("Test: FIFO not full allows acceptance");
            reset_dut();
            // Send one transaction, FIFO should not be full
            send_aw(17, 32'h13000, 8'd1, 2'b01);
            if (o_axi_awready !== 1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: awready should be 1 after accepting (FIFO not full)");
            send_w(32'h33333333, 4'hF, 1);
            if (o_axi_wready !== 1) $fatal(1, "[REQ_FIFO_FULL_BACKPRESSURE] FAIL: wready should be 1 after accepting (FIFO not full)");
            test_count++;
        end
    endtask
    
    // Test 19: Reset during operation
    task test_reset_during_operation();
        logic wb_found;
        begin
            $display("Test: Reset during operation");
            reset_dut();
            send_aw(18, 32'h14000, 8'd1, 2'b01);
            send_w(32'h44444444, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            // Assert reset
            i_axi_reset_n = 0;
            wait_clk();
            #1;
            check_reset_state();
            i_axi_reset_n = 1;
            wait_clk();
            test_count++;
        end
    endtask
    
    // Test 20: Wishbone cycle end condition
    task test_wb_cycle_end();
        logic wb_found;
        begin
            $display("Test: Wishbone cycle end");
            reset_dut();
            send_aw(19, 32'h15000, 8'd1, 2'b01);
            send_w(32'h55555555, 4'hF, 1);
            wait_wb_cycle(wb_found);
            if (!wb_found) $fatal(1, "[REQ_WB_TRANSACTION_START] FAIL: cyc not asserted");
            wb_complete(1, 0, 0);
            wait_clk();
            if (o_wb_cyc !== 0) $fatal(1, "[REQ_WB_TRANSACTION_PROGRESS] FAIL: cyc not deasserted");
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $dumpfile("tb_aximwr2wbsp.vcd");
        $dumpvars(0, tb_aximwr2wbsp);
        
        // Run all tests
        test_reset();
        test_aw_handshake();
        test_w_handshake();
        test_burst_len_zero();
        test_burst_len_nonzero();
        test_wb_start();
        test_wb_ack();
        test_wb_stall();
        test_wb_error();
        test_b_handshake();
        test_fifo_backpressure();
        test_multiple_incr();
        test_error_state();
        test_addr_increment();
        test_id_nonzero();
        test_data_strobe();
        test_back_to_back();
        test_fifo_not_full();
        test_reset_during_operation();
        test_wb_cycle_end();
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end
    
endmodule
