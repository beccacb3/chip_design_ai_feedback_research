`timescale 1ns/1ps

module tb_REQ_WB_READ_DATA;
    parameter BW = 8;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk, i_rst, i_ce;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack, o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    reg [BW-1:0] expected_value;
    reg expected_auto_reload;
    
    // Clock generation
    initial i_clk = 0;
    always #5 i_clk = ~i_clk;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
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
    
    // Task to perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform Wishbone read
    task wb_read(output [BW-1:0] read_data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check read data
    task check_read_data(input [BW-1:0] actual, input [BW-1:0] expected_val, input expected_ar);
        reg [BW-1:0] expected_data;
        begin
            expected_data = {expected_ar, expected_val[BW-2:0]};
            if (actual !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Read data mismatch. Expected %h, got %h", expected_data, actual);
            end
        end
    endtask
    
    // Task to run timer for specified number of clock cycles
    task run_timer(input integer cycles);
        integer i;
        begin
            i_ce = 1;
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge i_clk);
            end
            i_ce = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        expected_value = 0;
        expected_auto_reload = 0;
        
        // Reset
        #20;
        i_rst = 0;
        #20;
        
        // Test 1: read_zero_timer
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_timer");
        
        // Test 2: read_nonzero_timer
        wb_write(8'h55);
        expected_value = 8'h55;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_nonzero_timer");
        
        // Test 3: read_auto_reload_enabled
        wb_write(8'hA5);
        expected_value = 8'h25;
        expected_auto_reload = 1;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_enabled");
        
        // Test 4: read_auto_reload_disabled
        wb_write(8'h3C);
        expected_value = 8'h3C;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_auto_reload_disabled");
        
        // Test 5: read_decremented_timer
        wb_write(8'h05);
        expected_value = 8'h05;
        expected_auto_reload = 0;
        run_timer(2);
        expected_value = 8'h03;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_decremented_timer");
        
        // Test 6: read_after_reload
        wb_write(8'h85);
        expected_value = 8'h05;
        expected_auto_reload = 1;
        run_timer(6);
        expected_value = 8'h05;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload");
        
        // Test 7: read_zero_after_write
        wb_write(8'h00);
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_zero_after_write");
        
        // Test 8: read_max_value
        wb_write(8'h7F);
        expected_value = 8'h7F;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value");
        
        // Test 9: read_max_value_auto_reload
        wb_write(8'hFF);
        expected_value = 8'h7F;
        expected_auto_reload = 1;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_max_value_auto_reload");
        
        // Test 10: read_during_countdown
        wb_write(8'h0A);
        expected_value = 8'h0A;
        expected_auto_reload = 0;
        run_timer(3);
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown");
        
        // Test 11: read_during_countdown_auto_reload
        wb_write(8'h8A);
        expected_value = 8'h0A;
        expected_auto_reload = 1;
        run_timer(3);
        expected_value = 8'h07;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_during_countdown_auto_reload");
        
        // Test 12: read_at_zero_no_reload
        wb_write(8'h02);
        expected_value = 8'h02;
        expected_auto_reload = 0;
        run_timer(3);
        expected_value = 8'h00;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_at_zero_no_reload");
        
        // Test 13: read_after_reload_cycle
        wb_write(8'h82);
        expected_value = 8'h02;
        expected_auto_reload = 1;
        run_timer(5);
        // After 5 cycles with reload value 2:
        // Cycle 1: 2->1
        // Cycle 2: 1->0 (reload to 2)
        // Cycle 3: 2->1
        // Cycle 4: 1->0 (reload to 2)
        // Cycle 5: 2->1
        expected_value = 8'h01;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reload_cycle");
        
        // Test 14: read_after_reset
        i_rst = 1;
        #20;
        i_rst = 0;
        #20;
        expected_value = 8'h00;
        expected_auto_reload = 0;
        wb_read(expected_value);
        check_read_data(expected_value, expected_value, expected_auto_reload);
        $display("PASS: [REQ_WB_READ_DATA] read_after_reset");
        
        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end
    
endmodule
