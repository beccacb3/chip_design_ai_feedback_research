`timescale 1ns/1ps

module tb_aximwr2wbsp;

// Parameters matching DUT defaults
localparam C_AXI_ID_WIDTH = 6;
localparam C_AXI_DATA_WIDTH = 32;
localparam C_AXI_ADDR_WIDTH = 28;
localparam AW = 26;
localparam LGFIFO = 4;

// Testbench signals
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

// Test control
int test_count;

// Task to initialize all inputs
task init_inputs();
    begin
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
    end
endtask

// Task to reset DUT properly
task reset_dut();
    begin
        init_inputs();
        i_axi_reset_n = 0;
        repeat(5) @(posedge i_axi_clk);
        #1;
        i_axi_reset_n = 1;
        repeat(3) @(posedge i_axi_clk);
        #1;
    end
endtask

// Task to send AXI write address with proper handshake
task send_aw(input [C_AXI_ID_WIDTH-1:0] id,
             input [C_AXI_ADDR_WIDTH-1:0] addr,
             input [7:0] len,
             input [2:0] size,
             input [1:0] burst);
    begin
        // Set address signals
        i_axi_awid = id;
        i_axi_awaddr = addr;
        i_axi_awlen = len;
        i_axi_awsize = size;
        i_axi_awburst = burst;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        
        // Assert valid and wait for handshake
        i_axi_awvalid = 1;
        fork
            begin
                @(posedge i_axi_clk);
                while (!o_axi_awready) @(posedge i_axi_clk);
            end
            begin
                repeat(100) @(posedge i_axi_clk);
                $fatal(1, "FAIL: Timeout waiting for awready");
            end
        join_any
        disable fork;
        
        // Wait for next clock edge to ensure handshake completes
        @(posedge i_axi_clk);
        #1;
        i_axi_awvalid = 0;
        @(posedge i_axi_clk);
        #1;
    end
endtask

// Task to send AXI write data with proper handshake
task send_wdata(input [C_AXI_DATA_WIDTH-1:0] data,
                input [C_AXI_DATA_WIDTH/8-1:0] strb,
                input last);
    begin
        // Set data signals
        i_axi_wdata = data;
        i_axi_wstrb = strb;
        i_axi_wlast = last;
        
        // Assert valid and wait for handshake
        i_axi_wvalid = 1;
        fork
            begin
                @(posedge i_axi_clk);
                while (!o_axi_wready) @(posedge i_axi_clk);
            end
            begin
                repeat(100) @(posedge i_axi_clk);
                $fatal(1, "FAIL: Timeout waiting for wready");
            end
        join_any
        disable fork;
        
        // Wait for next clock edge to ensure handshake completes
        @(posedge i_axi_clk);
        #1;
        i_axi_wvalid = 0;
        @(posedge i_axi_clk);
        #1;
    end
endtask

// Task to wait for Wishbone write and respond
task wb_write_respond(input logic err);
    begin
        // Wait for wb_cyc and wb_stb
        fork
            begin
                @(posedge i_axi_clk);
                while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            end
            begin
                repeat(100) @(posedge i_axi_clk);
                $fatal(1, "FAIL: Timeout waiting for Wishbone transaction");
            end
        join_any
        disable fork;
        
        // Respond after sampling
        #1;
        if (err) begin
            i_wb_err = 1;
            i_wb_ack = 0;
        end else begin
            i_wb_err = 0;
            i_wb_ack = 1;
        end
        @(posedge i_axi_clk);
        #1;
        i_wb_ack = 0;
        i_wb_err = 0;
    end
endtask

// Task to wait for AXI response
task wait_bresp(input [C_AXI_ID_WIDTH-1:0] expected_id,
                input [1:0] expected_resp);
    begin
        logic [C_AXI_ID_WIDTH-1:0] got_id;
        logic [1:0] got_resp;
        
        // Wait for bvalid
        fork
            begin
                @(posedge i_axi_clk);
                while (!o_axi_bvalid) @(posedge i_axi_clk);
            end
            begin
                repeat(100) @(posedge i_axi_clk);
                $fatal(1, "FAIL: Timeout waiting for bvalid");
            end
        join_any
        disable fork;
        
        // Sample response
        #1;
        got_id = o_axi_bid;
        got_resp = o_axi_bresp;
        
        if (got_id !== expected_id) begin
            $fatal(1, "FAIL: Response ID mismatch. Expected %0d, got %0d", expected_id, got_id);
        end
        if (got_resp !== expected_resp) begin
            $fatal(1, "FAIL: Response code mismatch. Expected %0d, got %0d", expected_resp, got_resp);
        end
        
        // Acknowledge response
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        #1;
        i_axi_bready = 0;
    end
endtask

// Test 1: Reset behavior
task test_reset();
    begin
        $display("Test 1: Reset behavior");
        init_inputs();
        i_axi_reset_n = 0;
        repeat(5) @(posedge i_axi_clk);
        #1;
        
        // Check outputs during reset
        if (o_axi_bvalid !== 0) begin
            $fatal(1, "FAIL: bvalid should be low during reset");
        end
        if (o_wb_cyc !== 0) begin
            $fatal(1, "FAIL: wb_cyc should be low during reset");
        end
        if (o_wb_stb !== 0) begin
            $fatal(1, "FAIL: wb_stb should be low during reset");
        end
        
        // Release reset and wait for synchronization
        i_axi_reset_n = 1;
        repeat(3) @(posedge i_axi_clk);
        #1;
        
        // Check outputs after reset release
        if (o_axi_bvalid !== 0) begin
            $fatal(1, "FAIL: bvalid should be low after reset");
        end
        if (o_wb_cyc !== 0) begin
            $fatal(1, "FAIL: wb_cyc should be low after reset");
        end
        if (o_wb_stb !== 0) begin
            $fatal(1, "FAIL: wb_stb should be low after reset");
        end
        
        test_count++;
    end
endtask

// Test 2: Single write transaction
task test_single_write();
    begin
        $display("Test 2: Single write transaction");
        reset_dut();
        
        // Send address and data
        send_aw(3, 32'h0000_1000, 0, 2'b10, 2'b01); // 4-byte burst, INCR
        send_wdata(32'hDEAD_BEEF, 4'hF, 1);
        
        // Respond to Wishbone
        wb_write_respond(0);
        
        // Check response
        wait_bresp(3, 2'b00);
        
        // Verify Wishbone signals
        if (o_wb_addr !== 26'h0000_1000) begin
            $fatal(1, "FAIL: Wishbone address mismatch. Expected 0x1000, got 0x%h", o_wb_addr);
        end
        if (o_wb_data !== 32'hDEAD_BEEF) begin
            $fatal(1, "FAIL: Wishbone data mismatch. Expected 0xDEADBEEF, got 0x%h", o_wb_data);
        end
        if (o_wb_sel !== 4'hF) begin
            $fatal(1, "FAIL: Wishbone select mismatch. Expected 0xF, got 0x%h", o_wb_sel);
        end
        
        test_count++;
    end
endtask

// Test 3: Burst write transaction
task test_burst_write();
    begin
        $display("Test 3: Burst write transaction (4 beats)");
        reset_dut();
        
        // Send address for 4-beat burst
        send_aw(5, 32'h0000_2000, 3, 2'b10, 2'b01); // 4 beats, 4-byte, INCR
        
        // Send 4 data beats
        send_wdata(32'h1111_1111, 4'hF, 0);
        send_wdata(32'h2222_2222, 4'hF, 0);
        send_wdata(32'h3333_3333, 4'hF, 0);
        send_wdata(32'h4444_4444, 4'hF, 1);
        
        // Respond to 4 Wishbone transactions
        repeat(4) begin
            wb_write_respond(0);
        end
        
        // Check response
        wait_bresp(5, 2'b00);
        
        test_count++;
    end
endtask

// Test 4: Error response
task test_error_response();
    begin
        $display("Test 4: Error response");
        reset_dut();
        
        // Send address and data
        send_aw(7, 32'h0000_3000, 0, 2'b10, 2'b01);
        send_wdata(32'hCAFE_F00D, 4'hF, 1);
        
        // Respond with error
        wb_write_respond(1);
        
        // Check error response
        wait_bresp(7, 2'b10); // SLVERR
        
        test_count++;
    end
endtask

// Test 5: Multiple transactions with different IDs
task test_multiple_ids();
    begin
        $display("Test 5: Multiple transactions with different IDs");
        reset_dut();
        
        // Transaction 1
        send_aw(1, 32'h0000_4000, 0, 2'b10, 2'b01);
        send_wdata(32'hAAAA_AAAA, 4'hF, 1);
        wb_write_respond(0);
        wait_bresp(1, 2'b00);
        
        // Transaction 2
        send_aw(2, 32'h0000_5000, 0, 2'b10, 2'b01);
        send_wdata(32'hBBBB_BBBB, 4'hF, 1);
        wb_write_respond(0);
        wait_bresp(2, 2'b00);
        
        // Transaction 3
        send_aw(3, 32'h0000_6000, 0, 2'b10, 2'b01);
        send_wdata(32'hCCCC_CCCC, 4'hF, 1);
        wb_write_respond(0);
        wait_bresp(3, 2'b00);
        
        test_count++;
    end
endtask

// Test 6: Partial byte strobes
task test_partial_strobes();
    begin
        $display("Test 6: Partial byte strobes");
        reset_dut();
        
        // Send address and data with partial strobes
        send_aw(4, 32'h0000_7000, 0, 2'b10, 2'b01);
        send_wdata(32'h0000_00FF, 4'h1, 1);
        
        // Respond to Wishbone
        wb_write_respond(0);
        
        // Check response
        wait_bresp(4, 2'b00);
        
        // Verify Wishbone select
        if (o_wb_sel !== 4'h1) begin
            $fatal(1, "FAIL: Wishbone select mismatch. Expected 0x1, got 0x%h", o_wb_sel);
        end
        
        test_count++;
    end
endtask

// Test 7: Back-to-back transactions
task test_back_to_back();
    begin
        $display("Test 7: Back-to-back transactions");
        reset_dut();
        
        // Send two transactions back-to-back
        send_aw(8, 32'h0000_8000, 0, 2'b10, 2'b01);
        send_wdata(32'h1234_5678, 4'hF, 1);
        send_aw(9, 32'h0000_9000, 0, 2'b10, 2'b01);
        send_wdata(32'h9ABC_DEF0, 4'hF, 1);
        
        // Respond to both Wishbone transactions
        wb_write_respond(0);
        wb_write_respond(0);
        
        // Check both responses
        wait_bresp(8, 2'b00);
        wait_bresp(9, 2'b00);
        
        test_count++;
    end
endtask

// Test 8: Wishbone stall
task test_wb_stall();
    begin
        $display("Test 8: Wishbone stall");
        reset_dut();
        
        // Send address and data
        send_aw(10, 32'h0000_A000, 0, 2'b10, 2'b01);
        send_wdata(32'hDEAD_BEEF, 4'hF, 1);
        
        // Wait for Wishbone transaction
        fork
            begin
                @(posedge i_axi_clk);
                while (!(o_wb_cyc && o_wb_stb)) @(posedge i_axi_clk);
            end
            begin
                repeat(100) @(posedge i_axi_clk);
                $fatal(1, "FAIL: Timeout waiting for Wishbone transaction");
            end
        join_any
        disable fork;
        
        // Assert stall for a few cycles
        #1;
        i_wb_stall = 1;
        repeat(3) @(posedge i_axi_clk);
        i_wb_stall = 0;
        
        // Complete transaction
        @(posedge i_axi_clk);
        #1;
        i_wb_ack = 1;
        @(posedge i_axi_clk);
        #1;
        i_wb_ack = 0;
        
        // Check response
        wait_bresp(10, 2'b00);
        
        test_count++;
    end
endtask

// Test 9: Fixed burst type
task test_fixed_burst();
    begin
        $display("Test 9: Fixed burst type");
        reset_dut();
        
        // Send address with FIXED burst
        send_aw(11, 32'h0000_B000, 2, 2'b10, 2'b00); // 3 beats, FIXED
        
        // Send 3 data beats
        send_wdata(32'h1111_1111, 4'hF, 0);
        send_wdata(32'h2222_2222, 4'hF, 0);
        send_wdata(32'h3333_3333, 4'hF, 1);
        
        // Respond to 3 Wishbone transactions
        repeat(3) begin
            wb_write_respond(0);
        end
        
        // Check response
        wait_bresp(11, 2'b00);
        
        test_count++;
    end
endtask

// Test 10: Wrap burst type
task test_wrap_burst();
    begin
        $display("Test 10: Wrap burst type");
        reset_dut();
        
        // Send address with WRAP burst (4 beats, 4-byte)
        send_aw(12, 32'h0000_C000, 3, 2'b10, 2'b10);
        
        // Send 4 data beats
        send_wdata(32'h1111_1111, 4'hF, 0);
        send_wdata(32'h2222_2222, 4'hF, 0);
        send_wdata(32'h3333_3333, 4'hF, 0);
        send_wdata(32'h4444_4444, 4'hF, 1);
        
        // Respond to 4 Wishbone transactions
        repeat(4) begin
            wb_write_respond(0);
        end
        
        // Check response
        wait_bresp(12, 2'b00);
        
        test_count++;
    end
endtask

// Main test sequence
initial begin
    test_count = 0;
    
    // Run all tests
    test_reset();
    test_single_write();
    test_burst_write();
    test_error_response();
    test_multiple_ids();
    test_partial_strobes();
    test_back_to_back();
    test_wb_stall();
    test_fixed_burst();
    test_wrap_burst();
    
    // Report results
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Global timeout");
end

endmodule
