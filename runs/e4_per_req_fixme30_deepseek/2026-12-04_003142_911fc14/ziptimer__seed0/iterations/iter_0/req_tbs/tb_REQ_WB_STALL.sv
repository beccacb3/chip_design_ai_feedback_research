`timescale 1ns/1ps

module tb_REQ_WB_STALL;
    parameter BW = 32;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Task to perform a Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during write operation");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during read operation");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check stall is deasserted
    task check_stall_deasserted(input string context);
        begin
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during %s", context);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Reset sequence
        i_rst = 1;
        #20;
        i_rst = 0;
        #10;
        
        // Check stall after reset
        check_stall_deasserted("reset state");
        
        // Test 1: Stall deasserted during idle state
        #10;
        check_stall_deasserted("idle state");
        
        // Test 2: Stall deasserted during write operations
        wb_write(32'h00000010);  // Write timer value
        check_stall_deasserted("after write 1");
        
        wb_write(32'h80000020);  // Write with auto-reload enable
        check_stall_deasserted("after write 2");
        
        // Test 3: Stall deasserted during read operations
        wb_read();
        check_stall_deasserted("after read 1");
        
        wb_read();
        check_stall_deasserted("after read 2");
        
        // Test 4: Stall deasserted during timer operation
        i_ce = 1;
        #20;
        check_stall_deasserted("timer running");
        
        // Test 5: Stall deasserted during back-to-back operations
        wb_write(32'h00000005);
        wb_read();
        wb_write(32'h8000000A);
        wb_read();
        check_stall_deasserted("back-to-back operations");
        
        // Test 6: Stall deasserted during interrupt generation
        // Set timer to small value and let it expire
        wb_write(32'h00000002);
        i_ce = 1;
        #30;  // Wait for timer to expire
        check_stall_deasserted("interrupt generation");
        
        // Test 7: Stall deasserted during continuous operation
        #50;
        check_stall_deasserted("continuous operation");
        
        // Test 8: Stall deasserted during write while timer is running
        wb_write(32'h00000001);
        check_stall_deasserted("write while running");
        
        // Test 9: Stall deasserted during read while timer is running
        wb_read();
        check_stall_deasserted("read while running");
        
        // Test 10: Stall deasserted during reset
        i_rst = 1;
        #10;
        check_stall_deasserted("during reset");
        i_rst = 0;
        
        // Final check
        #10;
        check_stall_deasserted("final state");
        
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end
    
    // Continuous monitoring of stall signal
    always @(posedge i_clk) begin
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted at time %0t", $time);
    end
    
endmodule
